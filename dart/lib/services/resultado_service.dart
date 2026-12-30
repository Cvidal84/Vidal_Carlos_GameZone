import 'package:gamezone/models/participacion.dart';
import 'package:gamezone/models/partida.dart';
import 'package:gamezone/repositories/participacion_repository.dart';
import 'package:gamezone/repositories/partida_repository.dart';
import 'package:gamezone/repositories/torneo_repository.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:gamezone/utils/validador.dart';

/// Lo que devuelve el reto cuando todo ha ido bien.
class ResultadoRegistrado {
  final int partidaId;
  final String nickname1;
  final String nickname2;
  final int puntos1;
  final int puntos2;
  final Resultado resultado;

  ResultadoRegistrado({
    required this.partidaId,
    required this.nickname1,
    required this.nickname2,
    required this.puntos1,
    required this.puntos2,
    required this.resultado,
  });
}

/// EL RETO: registrar resultados, puntos y clasificación automática.
///
/// Se validan las reglas en Dart ANTES de llamar a PostgreSQL (así el
/// usuario recibe un mensaje claro y no se hace una llamada inútil), pero
/// la base de datos las vuelve a comprobar dentro de la función: la
/// seguridad real está en Supabase.
class ResultadoService {
  final TorneoRepository _torneos;
  final ParticipacionRepository _participaciones;
  final PartidaRepository _partidas;

  ResultadoService({
    TorneoRepository? torneos,
    ParticipacionRepository? participaciones,
    PartidaRepository? partidas,
  }) : _torneos = torneos ?? TorneoRepository(),
       _participaciones = participaciones ?? ParticipacionRepository(),
       _partidas = partidas ?? PartidaRepository();

  /// Convierte la opción del menú en un Resultado:
  /// 1 = gana el jugador 1, 2 = empate, 3 = gana el jugador 2.
  static Resultado resultadoDesdeOpcion(String? opcion) {
    switch (opcion?.trim()) {
      case '1':
        return Resultado.gana1;
      case '2':
        return Resultado.empate;
      case '3':
        return Resultado.gana2;
      default:
        throw ValidacionException(
          'Resultado no válido: elige 1 (gana jugador 1), 2 (empate) o 3 (gana jugador 2)',
        );
    }
  }

  /// Registra una partida entre dos jugadores (por nickname) de un torneo.
  Future<ResultadoRegistrado> registrar({
    required int torneoId,
    required String? nickname1,
    required String? nickname2,
    required Resultado resultado,
  }) async {
    // 1. El torneo existe y está en curso (RN6)
    final torneo = await _torneos.buscarPorId(torneoId);
    if (torneo == null) {
      throw ValidacionException('No existe ningún torneo con id $torneoId');
    }
    if (torneo.estado != 'en curso') {
      throw ValidacionException(
        'Solo se pueden registrar resultados en torneos en curso (estado: ${torneo.estado})',
      );
    }

    // 2. Los dos nicknames están escritos y son distintos (RN6)
    final nick1 = Validador.textoObligatorio(nickname1, 'El jugador 1');
    final nick2 = Validador.textoObligatorio(nickname2, 'El jugador 2');
    if (nick1.toLowerCase() == nick2.toLowerCase()) {
      throw ValidacionException('Un jugador no puede jugar contra sí mismo');
    }

    // 3. Los dos están inscritos en ese torneo (RN6)
    final inscritos = await _participaciones.clasificacion(torneoId);
    final p1 = _buscar(inscritos, nick1);
    final p2 = _buscar(inscritos, nick2);

    // 4. Una sola llamada a la función de PostgreSQL (transacción)
    final r = await _partidas.registrarResultado(
      torneoId: torneoId,
      jugador1Id: p1.jugadorId,
      jugador2Id: p2.jugadorId,
      resultado: resultado,
    );

    return ResultadoRegistrado(
      partidaId: r['partida_id'] as int,
      nickname1: p1.nickname!,
      nickname2: p2.nickname!,
      puntos1: r['puntos_jugador1'] as int,
      puntos2: r['puntos_jugador2'] as int,
      resultado: resultado,
    );
  }

  /// Busca un nickname entre los inscritos (sin distinguir mayúsculas).
  Participacion _buscar(List<Participacion> inscritos, String nickname) {
    for (final p in inscritos) {
      if (p.nickname?.toLowerCase() == nickname.toLowerCase()) return p;
    }
    throw ValidacionException('Este nickname no está registrado en el torneo');
  }

  /// Partidas ya jugadas en un torneo.
  Future<List<Partida>> historial(int torneoId) =>
      _partidas.listarPorTorneo(torneoId);
}
