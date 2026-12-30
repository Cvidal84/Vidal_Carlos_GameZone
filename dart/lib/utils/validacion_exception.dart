//para cuando algun dato no cumple las reglas

class ValidacionException implements Exception {
  final String mensaje;
  ValidacionException(this.mensaje);

  @override
  String toString() => mensaje;
}
