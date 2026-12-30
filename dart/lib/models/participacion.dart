import 'package:gamezone/models/entidad.dart';

/// Un jugador dentro de un torneo, con sus puntos y su posición.
/// Corresponde a la tabla `participaciones`.
class Participacion extends Entidad {
  @override
  final int? id;
  final int torneoId;
  final int jugadorId;
  final int puntos;
  final int victorias;
  final int empates;
  final int derrotas;

  /// null mientras el torneo no tenga partidas.
  final int? posicion;

  /// Nickname del jugador. No es una columna de `participaciones`: llega
  /// cuando la consulta incluye la tabla relacionada
  /// (.select('*, jugadores(nickname)')). Si no, es null.
  final String? nickname;

  /// Igual que `nickname`, pero del torneo (.select('*, torneos(nombre)')).
  final String? torneoNombre;

  Participacion({
    this.id,
    required this.torneoId,
    required this.jugadorId,
    this.puntos = 0,
    this.victorias = 0,
    this.empates = 0,
    this.derrotas = 0,
    this.posicion,
    this.nickname,
    this.torneoNombre,
  });

  /// Partidas jugadas = victorias + empates + derrotas.
  int get partidas => victorias + empates + derrotas;

  factory Participacion.fromMap(Map<String, dynamic> m) {
    // Si la consulta trajo el jugador relacionado, viene como un Map anidado:
    // {..., 'jugadores': {'nickname': 'ShadowFox'}}
    final jugador = m['jugadores'] as Map<String, dynamic>?;
    final torneo = m['torneos'] as Map<String, dynamic>?;
    return Participacion(
      id: m['id'] as int,
      torneoId: m['torneo_id'] as int,
      jugadorId: m['jugador_id'] as int,
      puntos: m['puntos'] as int,
      victorias: m['victorias'] as int,
      empates: m['empates'] as int,
      derrotas: m['derrotas'] as int,
      posicion: m['posicion'] as int?,
      nickname: jugador?['nickname'] as String?,
      torneoNombre: torneo?['nombre'] as String?,
    );
  }

  @override
  String get tabla => 'participaciones';

  /// Solo se envía lo necesario para inscribir. Los puntos NO se envían:
  /// los calcula la función registrar_resultado (RN7).
  @override
  Map<String, dynamic> toMap() => {
    'torneo_id': torneoId,
    'jugador_id': jugadorId,
  };

  @override
  String resumen() =>
      '${posicion ?? '-'}. ${nickname ?? 'jugador $jugadorId'} - $puntos pts';
}
