import 'package:gamezone/models/jugador.dart';
import 'package:gamezone/utils/conexion.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:supabase/supabase.dart';

class JugadorRepository {
  final SupabaseClient _db = Conexion.cliente;

  /// Lista jugadores. Se puede filtrar por país y elegir el orden.
  Future<List<Jugador>> listar({
    String? pais,
    String orden = 'nickname',
    bool ascendente = true,
  }) async {
    var consulta = _db.from('jugadores').select();
    if (pais != null) {
      consulta = consulta.eq('pais', pais);
    }
    final filas = await consulta.order(orden, ascending: ascendente);
    return filas.map(Jugador.fromMap).toList();
  }

  /// Devuelve el jugador con ese id, o null si no existe.
  Future<Jugador?> buscarPorId(int id) async {
    final fila = await _db
        .from('jugadores')
        .select()
        .eq('id', id)
        .maybeSingle();
    return fila == null ? null : Jugador.fromMap(fila);
  }

  /// Busca por parte del nickname, sin distinguir mayúsculas.
  Future<List<Jugador>> buscarPorNickname(String texto) async {
    final filas = await _db
        .from('jugadores')
        .select()
        .ilike('nickname', '%$texto%')
        .order('nickname', ascending: true);
    return filas.map(Jugador.fromMap).toList();
  }

  /// Guarda un jugador nuevo y lo devuelve ya con su id.
  Future<Jugador> insertar(Jugador jugador) async {
    try {
      final fila = await _db
          .from('jugadores')
          .insert(jugador.toMap())
          .select()
          .single();
      return Jugador.fromMap(fila);
    } on PostgrestException catch (e) {
      throw _traducir(e);
    }
  }

  /// Guarda los cambios de un jugador que ya existe.
  Future<Jugador> actualizar(Jugador jugador) async {
    final id = jugador.id;
    if (id == null) {
      throw ValidacionException(
        'El jugador no tiene id: no se puede actualizar',
      );
    }
    try {
      final fila = await _db
          .from('jugadores')
          .update(jugador.toMap())
          .eq('id', id)
          .select()
          .maybeSingle();
      if (fila == null) {
        throw ValidacionException('El jugador $id no existe');
      }
      return Jugador.fromMap(fila);
    } on PostgrestException catch (e) {
      throw _traducir(e);
    }
  }

  /// Borra un jugador. Si tiene participaciones, la base de datos lo impide (RN8).
  Future<void> eliminar(int id) async {
    try {
      final borrados = await _db
          .from('jugadores')
          .delete()
          .eq('id', id)
          .select();
      if (borrados.isEmpty) {
        throw ValidacionException('El jugador $id no existe');
      }
    } on PostgrestException catch (e) {
      throw _traducir(e);
    }
  }

  /// Convierte los errores de PostgreSQL en mensajes claros.
  /// 23505 = valor duplicado (RN1), 23503 = clave ajena (RN8).
  Exception _traducir(PostgrestException e) {
    if (e.code == '23505') {
      return ValidacionException(
        e.message.contains('email')
            ? 'Este email ya existe'
            : 'Este nickname ya existe',
      );
    }
    if (e.code == '23503') {
      return ValidacionException(
        'No se puede borrar: el jugador tiene participaciones',
      );
    }
    return e;
  }
}
