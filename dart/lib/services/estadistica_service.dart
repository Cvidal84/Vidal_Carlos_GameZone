import 'package:gamezone/models/entidad.dart';
import 'package:gamezone/models/jugador.dart';
import 'package:gamezone/models/participacion.dart';
import 'package:gamezone/models/torneo.dart';
import 'package:gamezone/repositories/jugador_repository.dart';
import 'package:gamezone/repositories/participacion_repository.dart';
import 'package:gamezone/repositories/partida_repository.dart';
import 'package:gamezone/repositories/torneo_repository.dart';
import 'package:gamezone/utils/validacion_exception.dart';

// ---------------------------------------------------------------------
// Clases pequeñas que guardan el resultado de cada cálculo.
// ---------------------------------------------------------------------

/// Estadística 1 · cuánta gente hay inscrita en un torneo.
class OcupacionTorneo {
  final Torneo torneo;
  final int inscritos;
  OcupacionTorneo(this.torneo, this.inscritos);

  /// `get` = propiedad calculada: no se guarda, se calcula al pedirla.
  int get plazasLibres => torneo.aforoMaximo - inscritos;
  double get porcentaje => 100 * inscritos / torneo.aforoMaximo;
}

/// Estadística 2 · victorias de un jugador sumando todos sus torneos.
class EstadisticaJugador {
  final String nickname;
  final int victorias;
  final int empates;
  final int derrotas;
  EstadisticaJugador(
    this.nickname,
    this.victorias,
    this.empates,
    this.derrotas,
  );

  int get partidas => victorias + empates + derrotas;
  double get porcentajeVictorias =>
      partidas == 0 ? 0 : 100 * victorias / partidas;
}

/// Estadística 3 · resumen de la clasificación de un torneo.
class ResumenClasificacion {
  final Torneo torneo;
  final List<Participacion> tabla; // ya ordenada (RN7)
  final double mediaPuntos;
  final int partidasJugadas;
  ResumenClasificacion(
    this.torneo,
    this.tabla,
    this.mediaPuntos,
    this.partidasJugadas,
  );

  Participacion? get lider => tabla.isEmpty ? null : tabla.first;
}

/// Consulta 5 · una fila del resultado combinado.
/// Es un "record" de Dart: un grupo de valores con nombre, sin crear clase.
typedef FilaCombinada = ({
  String nickname,
  String pais,
  int nivel,
  String torneo,
  int puntos,
});

/// Consultas avanzadas (Actividad 20) y estadísticas (Actividad 21).
///
/// Idea: el servicio pide los datos a Supabase y los PROCESA EN DART con
/// where() (filtrar), map() (transformar), fold() (acumular) y sort()
/// (ordenar). En consultas.sql el mismo cálculo lo hace PostgreSQL.
class EstadisticaService {
  final JugadorRepository _jugadores;
  final TorneoRepository _torneos;
  final ParticipacionRepository _participaciones;
  final PartidaRepository _partidas;

  EstadisticaService({
    JugadorRepository? jugadores,
    TorneoRepository? torneos,
    ParticipacionRepository? participaciones,
    PartidaRepository? partidas,
  }) : _jugadores = jugadores ?? JugadorRepository(),
       _torneos = torneos ?? TorneoRepository(),
       _participaciones = participaciones ?? ParticipacionRepository(),
       _partidas = partidas ?? PartidaRepository();

  // ===================================================================
  // CONSULTA 5 · combinar varios criterios
  // Jugadores de un país, con nivel mínimo, inscritos en torneos de un
  // estado, ordenados por puntos (de más a menos).
  // ===================================================================
  Future<List<FilaCombinada>> consultaCombinada({
    String? pais,
    int nivelMinimo = 1,
    String estadoTorneo = 'en curso',
  }) async {
    if (nivelMinimo < 1 || nivelMinimo > 100) {
      throw ValidacionException('El nivel mínimo debe estar entre 1 y 100');
    }
    final jugadores = await _jugadores.listar();
    final torneos = await _torneos.listar();
    final participaciones = await _participaciones.listarTodas();

    // Dos Map para encontrar un jugador o un torneo por su id al instante.
    final jugadorPorId = {for (final j in jugadores) j.id!: j};
    final torneoPorId = {for (final t in torneos) t.id!: t};

    final filas = participaciones
        // where: me quedo solo con las que cumplen TODOS los criterios
        .where((p) {
          final Jugador j = jugadorPorId[p.jugadorId]!;
          final Torneo t = torneoPorId[p.torneoId]!;
          final paisOk =
              pais == null || j.pais.toLowerCase() == pais.toLowerCase();
          return paisOk && j.nivel >= nivelMinimo && t.estado == estadoTorneo;
        })
        // map: convierto cada participación en una fila con los datos a mostrar
        .map<FilaCombinada>((p) {
          final j = jugadorPorId[p.jugadorId]!;
          final t = torneoPorId[p.torneoId]!;
          return (
            nickname: j.nickname,
            pais: j.pais,
            nivel: j.nivel,
            torneo: t.nombre,
            puntos: p.puntos,
          );
        })
        .toList();

    // sort: más puntos primero (b.compareTo(a) = orden descendente)
    filas.sort((a, b) => b.puntos.compareTo(a.puntos));
    return filas;
  }

  // ===================================================================
  // ESTADÍSTICA 1 · participaciones: ocupación de cada torneo
  // ===================================================================
  Future<List<OcupacionTorneo>> ocupacionPorTorneo() async {
    final torneos = await _torneos.listar();
    final participaciones = await _participaciones.listarTodas();

    return torneos
        .map(
          (t) => OcupacionTorneo(
            t,
            // where + length = "cuántas participaciones son de este torneo"
            participaciones.where((p) => p.torneoId == t.id).length,
          ),
        )
        .toList();
  }

  // ===================================================================
  // ESTADÍSTICA 2 · victorias por jugador (sumando todos sus torneos)
  // ===================================================================
  Future<List<EstadisticaJugador>> victoriasPorJugador() async {
    final participaciones = await _participaciones.listarTodas();

    // fold: recorro todas las participaciones acumulando en un Map
    // {jugadorId: [victorias, empates, derrotas]}.
    final acumulado = participaciones.fold<Map<int, List<int>>>({}, (mapa, p) {
      final v = mapa.putIfAbsent(p.jugadorId, () => [0, 0, 0]);
      v[0] += p.victorias;
      v[1] += p.empates;
      v[2] += p.derrotas;
      return mapa;
    });

    // Necesito el nickname de cada jugador: lo saco de las participaciones.
    final nickPorId = {
      for (final p in participaciones) p.jugadorId: p.nickname,
    };

    final lista = acumulado.entries
        .map(
          (e) => EstadisticaJugador(
            nickPorId[e.key] ?? 'jugador ${e.key}',
            e.value[0],
            e.value[1],
            e.value[2],
          ),
        )
        .where((s) => s.partidas > 0) // quito a quien no ha jugado
        .toList();

    // sort con dos criterios: más victorias; si empatan, mejor porcentaje
    lista.sort((a, b) {
      final porVictorias = b.victorias.compareTo(a.victorias);
      return porVictorias != 0
          ? porVictorias
          : b.porcentajeVictorias.compareTo(a.porcentajeVictorias);
    });
    return lista;
  }

  // ===================================================================
  // ESTADÍSTICA 3 · clasificación de un torneo (RN7) y resumen
  // ===================================================================
  Future<ResumenClasificacion> resumenClasificacion(int torneoId) async {
    final torneo = await _torneos.buscarPorId(torneoId);
    if (torneo == null) {
      throw ValidacionException('No existe ningún torneo con id $torneoId');
    }
    final todas = await _participaciones.listarTodas();
    final tabla = todas.where((p) => p.torneoId == torneoId).toList();

    // RN7: más puntos, luego más victorias, luego MENOS derrotas.
    tabla.sort((a, b) {
      final porPuntos = b.puntos.compareTo(a.puntos);
      if (porPuntos != 0) return porPuntos;
      final porVictorias = b.victorias.compareTo(a.victorias);
      if (porVictorias != 0) return porVictorias;
      return a.derrotas.compareTo(b.derrotas);
    });

    // fold: sumo los puntos de todos para sacar la media
    final totalPuntos = tabla.fold<int>(0, (suma, p) => suma + p.puntos);
    final media = tabla.isEmpty ? 0.0 : totalPuntos / tabla.length;

    // Cada partida la juegan 2 jugadores, así que aparece 2 veces al sumar
    // las partidas de cada uno: se divide entre 2.
    final partidas = tabla.fold<int>(0, (suma, p) => suma + p.partidas) ~/ 2;

    return ResumenClasificacion(torneo, tabla, media, partidas);
  }

  // ===================================================================
  // PAÍSES · Set
  // Un Set no admite elementos repetidos: al pasar los países de todos los
  // jugadores a un Set quedan solo los distintos (España sale 3 veces en
  // los jugadores, pero una sola vez en el Set).
  // ===================================================================
  Future<Set<String>> paisesRepresentados() async {
    final jugadores = await _jugadores.listar();
    return jugadores.map((j) => j.pais).toSet();
  }

  // ===================================================================
  // RESUMEN GENERAL · polimorfismo
  // Jugador, Torneo, Participacion y Partida son clases distintas, pero
  // todas HEREDAN de Entidad. Por eso caben en el mismo tipo de lista
  // (List<Entidad>) y se pueden recorrer con el mismo código: cada una
  // responde a resumen() a su manera.
  // ===================================================================
  Future<Map<String, List<Entidad>>> resumenGeneral() async {
    final jugadores = await _jugadores.listar();
    final torneos = await _torneos.listar();
    final participaciones = await _participaciones.listarTodas();
    final partidas = <Entidad>[];
    for (final t in torneos) {
      partidas.addAll(await _partidas.listarPorTorneo(t.id!));
    }
    return {
      'Jugadores': jugadores,
      'Torneos': torneos,
      'Participaciones': participaciones,
      'Partidas': partidas,
    };
  }
}
