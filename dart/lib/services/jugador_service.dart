import 'package:gamezone/models/jugador.dart';
import 'package:gamezone/repositories/jugador_repository.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:gamezone/utils/validador.dart';

/// Lógica de negocio de los jugadores.
///
/// El menú NO habla con el repositorio: le pasa aquí lo que el usuario
/// ha escrito (texto) y este servicio lo valida y lo convierte antes de
/// guardarlo. Así las reglas están en un único sitio.
class JugadorService {
  final JugadorRepository _repo;

  /// Se puede pasar un repositorio (útil para pruebas); si no, crea uno.
  JugadorService([JugadorRepository? repo])
    : _repo = repo ?? JugadorRepository();

  /// Columnas por las que se permite ordenar.
  static const columnasOrden = ['nickname', 'nivel', 'pais', 'fecha_registro'];

  /// Valida los campos y construye el Jugador (RN2 la comprueba el setter).
  Jugador _construir({
    int? id,
    required String? nickname,
    required String? nombre,
    required String? email,
    required String? pais,
    required String? nivel,
  }) {
    final nick = Validador.textoObligatorio(nickname, 'El nickname');
    if (nick.length < 3) {
      throw ValidacionException('El nickname debe tener al menos 3 caracteres');
    }
    return Jugador(
      id: id,
      nickname: nick,
      nombre: Validador.textoObligatorio(nombre, 'El nombre'),
      email: Validador.email(email),
      pais: Validador.textoObligatorio(pais, 'El país'),
      nivel: Validador.entero(nivel, 'El nivel', min: 1, max: 100),
    );
  }

  /// RF1 · Alta de un jugador.
  Future<Jugador> registrar({
    required String? nickname,
    required String? nombre,
    required String? email,
    required String? pais,
    required String? nivel,
  }) {
    final jugador = _construir(
      nickname: nickname,
      nombre: nombre,
      email: email,
      pais: pais,
      nivel: nivel,
    );
    return _repo.insertar(jugador);
  }

  /// RF4 · Edición. Si un campo llega vacío, se conserva el valor actual
  /// (en la consola basta con pulsar Enter para no cambiarlo).
  Future<Jugador> modificar(
    int id, {
    String? nickname,
    String? nombre,
    String? email,
    String? pais,
    String? nivel,
  }) async {
    final actual = await buscarPorId(id);
    String conservar(String? nuevo, String viejo) =>
        (nuevo == null || nuevo.trim().isEmpty) ? viejo : nuevo;

    final jugador = _construir(
      id: id,
      nickname: conservar(nickname, actual.nickname),
      nombre: conservar(nombre, actual.nombre),
      email: conservar(email, actual.email),
      pais: conservar(pais, actual.pais),
      nivel: conservar(nivel, actual.nivel.toString()),
    );
    return _repo.actualizar(jugador);
  }

  /// RF5 · Baja. La RN8 la impone la base de datos.
  Future<void> eliminar(int id) async {
    await buscarPorId(id); // lanza error si no existe
    await _repo.eliminar(id);
  }

  /// RF2 · Un jugador por id; error claro si no existe.
  Future<Jugador> buscarPorId(int id) async {
    final jugador = await _repo.buscarPorId(id);
    if (jugador == null) {
      throw ValidacionException('No existe ningún jugador con id $id');
    }
    return jugador;
  }

  /// RF3 · Búsqueda por parte del nickname.
  Future<List<Jugador>> buscar(String? texto) {
    final limpio = Validador.textoObligatorio(texto, 'El texto de búsqueda');
    return _repo.buscarPorNickname(limpio);
  }

  /// RF6/RF7 · Listado con filtro por país y orden.
  Future<List<Jugador>> listar({
    String? pais,
    String orden = 'nickname',
    bool ascendente = true,
  }) {
    if (!columnasOrden.contains(orden)) {
      throw ValidacionException('No se puede ordenar por "$orden"');
    }
    final filtro = (pais == null || pais.trim().isEmpty) ? null : pais.trim();
    return _repo.listar(pais: filtro, orden: orden, ascendente: ascendente);
  }
}
