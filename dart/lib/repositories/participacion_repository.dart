import 'package:gamezone/models/participacion.dart';
import 'package:gamezone/utils/conexion.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:supabase/supabase.dart';

/// Acceso a la tabla `participaciones` (qué jugador juega en qué torneo).
/// Los puntos NO se tocan aquí: solo cambian con la función
/// registrar_resultado (RN7).
class ParticipacionRepository {
  final SupabaseClient _db = Conexion.cliente;

  /// Inscribe a un jugador en un torneo.
  /// La base de datos comprueba que el torneo esté abierto y con plazas
  /// (RN5, trigger) y que no esté ya inscrito (RN4, UNIQUE).
  Future<void> inscribir(int torneoId, int jugadorId) async {
    try {
      await _db.from('participaciones').insert({
        'torneo_id': torneoId,
        'jugador_id': jugadorId,
      });
    } on PostgrestException catch (e) {
      throw _traducir(e);
    }
  }

  /// Da de baja a un jugador de un torneo.
  Future<void> darDeBaja(int torneoId, int jugadorId) async {
    final filas = await _db
        .from('participaciones')
        .delete()
        .eq('torneo_id', torneoId)
        .eq('jugador_id', jugadorId)
        .select();
    if (filas.isEmpty) {
      throw ValidacionException('El jugador no está inscrito en ese torneo');
    }
  }

  /// Clasificación de un torneo (RN7): más puntos, luego más victorias,
  /// luego menos derrotas. Incluye el nickname de cada jugador.
  Future<List<Participacion>> clasificacion(int torneoId) async {
    final filas = await _db
        .from('participaciones')
        .select('*, jugadores(nickname)')
        .eq('torneo_id', torneoId)
        .order('puntos', ascending: false)
        .order('victorias', ascending: false)
        .order('derrotas', ascending: true);
    return filas.map(Participacion.fromMap).toList();
  }

  /// Torneos en los que juega un jugador (consulta de registros
  /// relacionados). Incluye el nombre del torneo.
  Future<List<Participacion>> listarPorJugador(int jugadorId) async {
    final filas = await _db
        .from('participaciones')
        .select('*, torneos(nombre)')
        .eq('jugador_id', jugadorId)
        .order('torneo_id', ascending: true);
    return filas.map(Participacion.fromMap).toList();
  }

  /// TODAS las participaciones, con el nickname del jugador y el nombre del
  /// torneo. Es la materia prima de las estadísticas: Dart descarga las
  /// filas y calcula él mismo (where, map, fold, sort).
  Future<List<Participacion>> listarTodas() async {
    final filas = await _db
        .from('participaciones')
        .select('*, jugadores(nickname), torneos(nombre)')
        .order('id', ascending: true);
    return filas.map(Participacion.fromMap).toList();
  }

  /// Traduce los errores de PostgreSQL a mensajes claros.
  /// P0001 = error lanzado por nuestro trigger (RN5), el mensaje ya viene
  /// escrito en schema.sql. 23505 = duplicado (RN4). 23503 = no existe.
  Exception _traducir(PostgrestException e) {
    if (e.code == 'P0001') return ValidacionException(e.message);
    if (e.code == '23505') {
      return ValidacionException('El jugador ya está inscrito en este torneo');
    }
    if (e.code == '23503') {
      return ValidacionException('El jugador o el torneo no existe');
    }
    return e;
  }
}
