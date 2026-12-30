import 'package:gamezone/models/entidad.dart';

/// Los tres resultados posibles de una partida.
/// `name` da el texto exacto que espera la función registrar_resultado:
/// 'gana1', 'empate' o 'gana2'.
enum Resultado { gana1, empate, gana2 }

/// Una partida entre dos jugadores de un torneo.
/// Corresponde a la tabla `partidas`.
class Partida extends Entidad {
  @override
  final int? id;
  final int torneoId;
  final int jugador1Id;
  final int jugador2Id;

  /// null = empate.
  final int? ganadorId;
  final DateTime? fecha;

  Partida({
    this.id,
    required this.torneoId,
    required this.jugador1Id,
    required this.jugador2Id,
    this.ganadorId,
    this.fecha,
  });

  bool get esEmpate => ganadorId == null;

  @override
  String get tabla => 'partidas';

  /// Las partidas no se insertan con un INSERT directo (RLS lo impide): las
  /// crea la función registrar_resultado. Este Map solo describe la fila.
  @override
  Map<String, dynamic> toMap() => {
    'torneo_id': torneoId,
    'jugador1_id': jugador1Id,
    'jugador2_id': jugador2Id,
    'ganador_id': ganadorId,
  };

  factory Partida.fromMap(Map<String, dynamic> m) => Partida(
    id: m['id'] as int,
    torneoId: m['torneo_id'] as int,
    jugador1Id: m['jugador1_id'] as int,
    jugador2Id: m['jugador2_id'] as int,
    ganadorId: m['ganador_id'] as int?,
    fecha: DateTime.parse(m['fecha'] as String),
  );

  @override
  String resumen() => esEmpate
      ? 'Partida $id: $jugador1Id vs $jugador2Id - empate'
      : 'Partida $id: $jugador1Id vs $jugador2Id - gana $ganadorId';
}
