import 'package:gamezone/menu/menu_principal.dart';
import 'package:gamezone/utils/consola.dart';
import 'package:gamezone/utils/conexion.dart';

Future<void> main() async {
  try {
    await MenuPrincipal().ejecutar();
  } on FinDeEntrada {
    print('\nEntrada cerrada. Saliendo...');
  } finally {
    // Siempre se cierra la conexión, pase lo que pase.
    await Conexion.cerrar();
  }
}
