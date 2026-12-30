import 'package:gamezone/models/entidad.dart';
import 'package:gamezone/utils/validacion_exception.dart';

/// Un jugador registrado. Corresponde a la tabla `jugadores`.
/// Hereda de [Entidad] (clase abstracta) y sobrescribe sus miembros.
class Jugador extends Entidad {
  // `final` = una vez creado el jugador, este dato ya no cambia.
  // `int?` = puede ser null: un jugador nuevo todavía no tiene id,
  @override
  final int? id;
  final DateTime? fechaRegistro;

  // Estos datos sí se pueden editar (RF4: actualizar un jugador).
  String nickname;
  String nombre;
  String email;
  String pais;

  // El nivel es privado por el guion bajo: solo se toca a través del setter
  // de más abajo, que comprueba la regla RN2 (entre 1 y 100).
  // `late` = "prometo darle valor antes de usarlo" (lo hace el constructor).
  late int _nivel;

  Jugador({
    this.id,
    this.fechaRegistro,
    required this.nickname,
    required this.nombre,
    required this.email,
    required this.pais,
    required int nivel,
  }) {
    // Asignar con `this.nivel` (y no `_nivel`) obliga a pasar por el
    // setter, así el nivel se valida también al crear el jugador.
    this.nivel = nivel;
  }

  /// Getter: permite leer `jugador.nivel` desde fuera.
  int get nivel => _nivel;

  /// Setter: se ejecuta cada vez que alguien hace `jugador.nivel = 70`.
  /// Si el valor rompe la regla, lanza una excepción y NO se guarda.
  set nivel(int valor) {
    if (valor < 1 || valor > 100) {
      throw ValidacionException('El nivel debe estar entre 1 y 100');
    }
    _nivel = valor;
  }

  /// De Supabase a Dart.
  /// Supabase devuelve cada fila como un Map: {'nickname': 'ShadowFox', ...}.
  /// `factory` es un constructor especial que construye un Jugador a partir
  /// de ese Map. Las claves coinciden con los nombres de columna de la tabla.
  factory Jugador.fromMap(Map<String, dynamic> m) => Jugador(
    id: m['id'] as int,
    fechaRegistro: DateTime.parse(m['fecha_registro'] as String),
    nickname: m['nickname'] as String,
    nombre: m['nombre'] as String,
    email: m['email'] as String,
    pais: m['pais'] as String,
    nivel: m['nivel'] as int,
  );

  @override
  String get tabla => 'jugadores';

  /// De Dart a Supabase.
  /// Devuelve el Map que se manda en un INSERT o un UPDATE.
  /// No incluye `id` ni `fecha_registro`: los rellena la base de datos sola.
  @override
  Map<String, dynamic> toMap() => {
    'nickname': nickname,
    'nombre': nombre,
    'email': email,
    'pais': pais,
    'nivel': nivel,
  };

  /// Cómo se escribe el jugador cuando haces print(jugador)
  /// (Entidad.toString() llama a este método).
  @override
  String resumen() => '$nickname ($pais) - nivel $nivel';
}
