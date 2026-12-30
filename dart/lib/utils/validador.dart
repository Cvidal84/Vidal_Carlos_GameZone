import 'package:gamezone/utils/validacion_exception.dart';

/// Funciones sueltas para validar lo que escribe el usuario en la consola.
/// Todas reciben texto y devuelven el dato ya limpio y convertido,
/// o lanzan una [ValidacionException] con un mensaje claro.
///
/// `static` = se usan sin crear un objeto: Validador.email(texto).
class Validador {
  /// Texto no vacío (se quitan los espacios de los extremos).
  static String textoObligatorio(String? valor, String campo) {
    final limpio = valor?.trim() ?? '';
    if (limpio.isEmpty) {
      throw ValidacionException('$campo no puede estar vacío');
    }
    return limpio;
  }

  /// Email con forma válida: algo@dominio.ext
  static String email(String? valor) {
    final limpio = textoObligatorio(valor, 'El email');
    final formaValida = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!formaValida.hasMatch(limpio)) {
      throw ValidacionException('El email no tiene un formato válido');
    }
    return limpio;
  }

  /// Número entero, opcionalmente dentro de un rango [min, max].
  static int entero(String? valor, String campo, {int? min, int? max}) {
    final limpio = textoObligatorio(valor, campo);
    final numero = int.tryParse(limpio); // null si no es un número
    if (numero == null) {
      throw ValidacionException('$campo debe ser un número entero');
    }
    if (min != null && numero < min || max != null && numero > max) {
      throw ValidacionException(
        '$campo debe estar entre ${min ?? '-∞'} y ${max ?? '∞'}',
      );
    }
    return numero;
  }

  /// Fecha escrita como AAAA-MM-DD (por ejemplo 2026-12-31).
  static DateTime fecha(String? valor, String campo) {
    final limpio = textoObligatorio(valor, campo);
    final formaValida = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    final fecha = DateTime.tryParse(limpio);
    if (!formaValida.hasMatch(limpio) || fecha == null) {
      throw ValidacionException('$campo debe tener el formato AAAA-MM-DD');
    }
    // DateTime.tryParse acepta "2026-02-31" y lo convierte en marzo:
    // comprobamos que el día no se haya desplazado.
    if (fecha.day != int.parse(limpio.substring(8))) {
      throw ValidacionException('$campo no es una fecha real');
    }
    return fecha;
  }
}
