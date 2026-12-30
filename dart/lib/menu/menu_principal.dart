import 'package:gamezone/menu/menu_estadisticas.dart';
import 'package:gamezone/menu/menu_jugadores.dart';
import 'package:gamezone/menu/menu_reto.dart';
import 'package:gamezone/menu/menu_torneos.dart';
import 'package:gamezone/services/estadistica_service.dart';
import 'package:gamezone/services/jugador_service.dart';
import 'package:gamezone/services/participacion_service.dart';
import 'package:gamezone/services/resultado_service.dart';
import 'package:gamezone/utils/consola.dart';

/// Menú principal de GameZone. Crea los servicios una sola vez y se los
/// pasa a cada submenú.
class MenuPrincipal {
  final _jugadores = JugadorService();
  final _participaciones = ParticipacionService();
  final _reto = ResultadoService();
  final _estadisticas = EstadisticaService();

  Future<void> ejecutar() async {
    print('''

  ╔═══════════════════════════╗
  ║         GAMEZONE          ║
  ║  Torneos de videojuegos   ║
  ╚═══════════════════════════╝''');
    while (true) {
      print('''

--- MENÚ PRINCIPAL ---
1. Jugadores
2. Torneos y clasificación
3. Registrar resultado
4. Estadísticas y consultas
0. Salir''');
      final opcion = Consola.leer('Elige una opción');
      switch (opcion) {
        case '1':
          await MenuJugadores(_jugadores, _participaciones).ejecutar();
        case '2':
          await MenuTorneos(_participaciones).ejecutar();
        case '3':
          await MenuReto(_reto, _participaciones).ejecutar();
        case '4':
          await MenuEstadisticas(_estadisticas).ejecutar();
        case '0':
          print('\n¡Hasta pronto!');
          return;
        default:
          Consola.error('Opción no válida');
      }
    }
  }
}
