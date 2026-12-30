import 'package:gamezone/models/participacion.dart';
import 'package:gamezone/models/torneo.dart';
import 'package:gamezone/repositories/jugador_repository.dart';
import 'package:gamezone/repositories/participacion_repository.dart';
import 'package:gamezone/repositories/torneo_repository.dart';
import 'package:gamezone/utils/validacion_exception.dart';

/// Lógica de negocio de las inscripciones y la clasificación.
class ParticipacionService {
  final ParticipacionRepository _participaciones;
  final TorneoRepository _torneos;
  final JugadorRepository _jugadores;

  ParticipacionService({
    ParticipacionRepository? participaciones,
    TorneoRepository? torneos,
    JugadorRepository? jugadores,
  }) : _participaciones = participaciones ?? ParticipacionRepository(),
       _torneos = torneos ?? TorneoRepository(),
       _jugadores = jugadores ?? JugadorRepository();

  /// Torneo por id; error claro si no existe.
  Future<Torneo> torneo(int torneoId) async {
    final t = await _torneos.buscarPorId(torneoId);
    if (t == null) {
      throw ValidacionException('No existe ningún torneo con id $torneoId');
    }
    return t;
  }

  Future<List<Torneo>> listarTorneos({String? estado}) =>
      _torneos.listar(estado: estado);

  /// Inscribe a un jugador en un torneo (RN4 y RN5 las impone la base de datos).
  Future<void> inscribir(int torneoId, int jugadorId) async {
    await torneo(torneoId);
    if (await _jugadores.buscarPorId(jugadorId) == null) {
      throw ValidacionException('No existe ningún jugador con id $jugadorId');
    }
    await _participaciones.inscribir(torneoId, jugadorId);
  }

  /// Da de baja a un jugador de un torneo. Solo si el torneo sigue abierto:
  /// una vez empezado, borrar una participación falsearía la clasificación.
  Future<void> darDeBaja(int torneoId, int jugadorId) async {
    final t = await torneo(torneoId);
    if (t.estado != 'abierto') {
      throw ValidacionException(
        'Solo se puede dar de baja en torneos abiertos (estado: ${t.estado})',
      );
    }
    await _participaciones.darDeBaja(torneoId, jugadorId);
  }

  /// Clasificación del torneo (RN7).
  Future<List<Participacion>> clasificacion(int torneoId) async {
    await torneo(torneoId);
    return _participaciones.clasificacion(torneoId);
  }

  /// Torneos en los que juega un jugador.
  Future<List<Participacion>> torneosDeJugador(int jugadorId) async {
    if (await _jugadores.buscarPorId(jugadorId) == null) {
      throw ValidacionException('No existe ningún jugador con id $jugadorId');
    }
    return _participaciones.listarPorJugador(jugadorId);
  }
}
