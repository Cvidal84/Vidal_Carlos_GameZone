import 'package:gamezone/models/participacion.dart';
import 'package:gamezone/services/participacion_service.dart';
import 'package:gamezone/utils/consola.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:gamezone/utils/validador.dart';

/// Torneos, inscripciones y clasificación.
class MenuTorneos {
  final ParticipacionService _servicio;

  MenuTorneos(this._servicio);

  Future<void> ejecutar() async {
    while (true) {
      print('''

--- TORNEOS ---
1. Ver torneos
2. Inscribir un jugador en un torneo
3. Dar de baja a un jugador de un torneo
4. Ver la clasificación de un torneo
0. Volver''');
      final opcion = Consola.leer('Elige una opción');
      if (opcion == '0') return;
      await Consola.proteger(() async {
        switch (opcion) {
          case '1':
            await _listar();
          case '2':
            await _inscribir();
          case '3':
            await _baja();
          case '4':
            await _clasificacion();
          default:
            throw ValidacionException('Opción no válida');
        }
      });
      Consola.pausa();
    }
  }

  Future<void> _listar() async {
    Consola.titulo('Torneos');
    final torneos = await _servicio.listarTorneos();
    Consola.tabla(
      [
        'ID',
        'Nombre',
        'Videojuego',
        'Inicio',
        'Fin',
        'Estado',
        'Aforo',
        'Cuota',
      ],
      [
        for (final t in torneos)
          [
            '${t.id}',
            t.nombre,
            t.videojuego,
            Consola.fecha(t.fechaInicio),
            Consola.fecha(t.fechaFin),
            t.estado,
            '${t.aforoMaximo}',
            '${t.cuota.toStringAsFixed(2)} €',
          ],
      ],
    );
  }

  Future<void> _inscribir() async {
    Consola.titulo('Inscribir un jugador');
    final torneo = Validador.entero(
      Consola.leer('ID del torneo'),
      'El id del torneo',
      min: 1,
    );
    final jugador = Validador.entero(
      Consola.leer('ID del jugador'),
      'El id del jugador',
      min: 1,
    );
    await _servicio.inscribir(torneo, jugador);
    Consola.ok('Jugador $jugador inscrito en el torneo $torneo');
  }

  Future<void> _baja() async {
    Consola.titulo('Dar de baja a un jugador');
    final torneo = Validador.entero(
      Consola.leer('ID del torneo'),
      'El id del torneo',
      min: 1,
    );
    final jugador = Validador.entero(
      Consola.leer('ID del jugador'),
      'El id del jugador',
      min: 1,
    );
    if (!Consola.confirmar(
      '¿Dar de baja al jugador $jugador del torneo $torneo?',
    )) {
      print('Operación cancelada.');
      return;
    }
    await _servicio.darDeBaja(torneo, jugador);
    Consola.ok('Baja realizada');
  }

  Future<void> _clasificacion() async {
    Consola.titulo('Clasificación');
    final id = Validador.entero(
      Consola.leer('ID del torneo'),
      'El id del torneo',
      min: 1,
    );
    final torneo = await _servicio.torneo(id);
    print('${torneo.nombre} (${torneo.videojuego}) - ${torneo.estado}\n');
    mostrarClasificacion(await _servicio.clasificacion(id));
  }

  /// Tabla de clasificación; la reutiliza también el menú del reto.
  static void mostrarClasificacion(List<Participacion> tabla) {
    Consola.tabla(
      ['Pos', 'Jugador', 'Puntos', 'Partidas', 'V', 'E', 'D'],
      [
        for (final p in tabla)
          [
            '${p.posicion ?? '-'}',
            p.nickname ?? '${p.jugadorId}',
            '${p.puntos}',
            '${p.partidas}',
            '${p.victorias}',
            '${p.empates}',
            '${p.derrotas}',
          ],
      ],
    );
  }
}
