import 'package:gamezone/models/partida.dart';
import 'package:gamezone/utils/conexion.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:supabase/supabase.dart';

/// Acceso a la tabla `partidas` y a la función registrar_resultado.
/// Las partidas NO se insertan directamente: solo se crean llamando a la
/// función de PostgreSQL, que lo hace todo en una única transacción.
class PartidaRepository {
  final SupabaseClient _db = Conexion.cliente;

  /// Llama a la función `registrar_resultado` de Supabase (RPC).
  /// En una sola transacción guarda la partida, actualiza los puntos de los
  /// dos jugadores y recalcula la clasificación. Si algo falla, no se guarda
  /// nada. Devuelve {partida_id, puntos_jugador1, puntos_jugador2}.
  Future<Map<String, dynamic>> registrarResultado({
    required int torneoId,
    required int jugador1Id,
    required int jugador2Id,
    required Resultado resultado,
  }) async {
    try {
      final respuesta = await _db.rpc(
        'registrar_resultado',
        params: {
          'p_torneo_id': torneoId,
          'p_jugador1_id': jugador1Id,
          'p_jugador2_id': jugador2Id,
          'p_resultado': resultado.name, // 'gana1', 'empate' o 'gana2'
        },
      );
      return Map<String, dynamic>.from(respuesta as Map);
    } on PostgrestException catch (e) {
      // P0001 = error lanzado con RAISE EXCEPTION dentro de la función:
      // el mensaje ya está escrito en español en schema.sql.
      if (e.code == 'P0001') throw ValidacionException(e.message);
      rethrow;
    }
  }

  /// Partidas de un torneo, las más recientes primero.
  Future<List<Partida>> listarPorTorneo(int torneoId) async {
    final filas = await _db
        .from('partidas')
        .select()
        .eq('torneo_id', torneoId)
        .order('fecha', ascending: false)
        .order('id', ascending: false);
    return filas.map(Partida.fromMap).toList();
  }
}
