import 'dart:io';

import 'package:gamezone/utils/validacion_exception.dart';
import 'package:supabase/supabase.dart';

/// Se lanza cuando la entrada se cierra (Ctrl+D o datos redirigidos):
/// permite salir del programa limpiamente en lugar de quedarse en bucle.
class FinDeEntrada implements Exception {}

/// Funciones para leer y escribir en la consola con un formato común.
class Consola {
  /// Escribe una pregunta y devuelve lo que el usuario teclea (sin espacios
  /// sobrantes en los extremos).
  static String leer(String pregunta) {
    stdout.write('$pregunta: ');
    final linea = stdin.readLineSync();
    if (linea == null) throw FinDeEntrada();
    return linea.trim();
  }

  static void titulo(String texto) => print('\n=== $texto ===');
  static void ok(String mensaje) => print('✓ $mensaje');
  static void error(String mensaje) => print('✗ $mensaje');
  static void pausa() => leer('\nPulsa Enter para continuar');

  /// Pregunta sí/no.
  static bool confirmar(String pregunta) {
    final r = leer('$pregunta (s/n)').toLowerCase();
    return r == 's' || r == 'si' || r == 'sí';
  }

  /// "1 victoria" / "2 victorias".
  static String plural(int n, String singular, String plural) =>
      '$n ${n == 1 ? singular : plural}';

  /// 2026-12-15 (sin hora).
  static String fecha(DateTime f) => f.toIso8601String().substring(0, 10);

  /// Dibuja una tabla con columnas alineadas.
  static void tabla(List<String> cabeceras, List<List<String>> filas) {
    if (filas.isEmpty) {
      print('(sin resultados)');
      return;
    }
    // Ancho de cada columna = el texto más largo de esa columna.
    final anchos = List.generate(cabeceras.length, (i) {
      final mayorFila = filas
          .map((f) => f[i].length)
          .fold<int>(0, (a, b) => a > b ? a : b);
      return mayorFila > cabeceras[i].length ? mayorFila : cabeceras[i].length;
    });
    String linea(List<String> celdas) => List.generate(
      celdas.length,
      (i) => celdas[i].padRight(anchos[i]),
    ).join('  ');
    print(linea(cabeceras));
    print(anchos.map((a) => '-' * a).join('  '));
    for (final f in filas) {
      print(linea(f));
    }
  }

  /// Ejecuta una acción del menú capturando los errores, para que un fallo
  /// muestre un mensaje claro y el programa siga funcionando.
  static Future<void> proteger(Future<void> Function() accion) async {
    try {
      await accion();
    } on FinDeEntrada {
      rethrow; // esta sí debe llegar hasta main
    } on ValidacionException catch (e) {
      error('$e');
    } on PostgrestException catch (e) {
      error('Error en la base de datos: ${e.message}');
    } catch (e) {
      final texto = e.toString();
      if (texto.contains('SocketException') ||
          texto.contains('TimeoutException') ||
          texto.contains('ClientException') ||
          texto.contains('Failed host lookup')) {
        error('Error de conexión. Inténtalo de nuevo.');
      } else {
        error('Error inesperado: $texto');
      }
    }
  }
}
