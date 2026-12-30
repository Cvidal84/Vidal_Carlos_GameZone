/// Clase base ABSTRACTA de todo lo que se guarda en una tabla de Supabase.
///
/// Una clase abstracta no se puede instanciar (no existe `Entidad()` a
/// secas): sirve de molde común. Jugador, Torneo, Participacion y Partida
/// HEREDAN de ella (`extends Entidad`) y están obligadas a implementar sus
/// miembros abstractos. Así todas se pueden tratar igual desde fuera
/// (polimorfismo): un `List<Entidad>` puede contener cualquiera de las cuatro
/// y cada objeto responde a `resumen()` a su manera (sobrescritura).
abstract class Entidad {
  /// Clave primaria. Es null mientras la fila todavía no está en la base de
  /// datos. Cada subclase lo guarda en su propio campo `final int? id`.
  int? get id;

  /// Nombre de la tabla de Supabase a la que corresponde la clase.
  String get tabla;

  /// De Dart a Supabase: el Map que se envía en un INSERT o un UPDATE.
  Map<String, dynamic> toMap();

  /// Texto corto para listados y mensajes. Cada clase lo escribe distinto.
  String resumen();

  /// Una entidad es nueva si aún no tiene id (todavía no se ha guardado).
  bool get esNueva => id == null;

  /// `print(entidad)` muestra el resumen, sea del tipo que sea.
  @override
  String toString() => resumen();
}
