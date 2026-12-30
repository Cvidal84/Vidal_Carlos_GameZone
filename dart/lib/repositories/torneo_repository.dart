import 'package:gamezone/models/torneo.dart';
import 'package:gamezone/utils/conexion.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:supabase/supabase.dart';

/// Acceso a la tabla `torneos`.
/// La app no crea torneos: solo los consulta y les cambia el estado.
class TorneoRepository {
  final SupabaseClient _db = Conexion.cliente;

  /// Lista torneos, del que empieza antes al que empieza después.
  /// Si se indica `estado`, devuelve solo los de ese estado.
  Future<List<Torneo>> listar({String? estado}) async {
    var consulta = _db.from('torneos').select();
    if (estado != null) {
      consulta = consulta.eq('estado', estado);
    }
    final filas = await consulta.order('fecha_inicio', ascending: true);
    return filas.map(Torneo.fromMap).toList();
  }

  /// Devuelve el torneo con ese id, o null si no existe.
  Future<Torneo?> buscarPorId(int id) async {
    final fila = await _db.from('torneos').select().eq('id', id).maybeSingle();
    return fila == null ? null : Torneo.fromMap(fila);
  }

  /// Cambia el estado: 'abierto', 'en curso' o 'finalizado'.
  Future<void> cambiarEstado(int id, String estado) async {
    if (!['abierto', 'en curso', 'finalizado'].contains(estado)) {
      throw ValidacionException('Estado no válido: $estado');
    }
    // .select() al final devuelve las filas modificadas: si viene vacío,
    // es que no existía ningún torneo con ese id.
    final filas = await _db
        .from('torneos')
        .update({'estado': estado})
        .eq('id', id)
        .select();
    if (filas.isEmpty) {
      throw ValidacionException('El torneo $id no existe');
    }
  }
}
