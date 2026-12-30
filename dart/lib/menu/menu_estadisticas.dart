import 'package:gamezone/services/estadistica_service.dart';
import 'package:gamezone/utils/consola.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:gamezone/utils/validador.dart';

/// Pantalla 05 Estadísticas del diseño de Figma, más la consulta 5.
class MenuEstadisticas {
  final EstadisticaService _servicio;

  MenuEstadisticas(this._servicio);

  Future<void> ejecutar() async {
    while (true) {
      print('''

--- ESTADÍSTICAS Y CONSULTAS ---
1. Consulta combinada (país + nivel mínimo + estado del torneo)
2. Participaciones: ocupación de los torneos
3. Victorias por jugador
4. Clasificación y resumen de un torneo
5. Resumen general de los datos
0. Volver''');
      final opcion = Consola.leer('Elige una opción');
      if (opcion == '0') return;
      await Consola.proteger(() async {
        switch (opcion) {
          case '1':
            await _combinada();
          case '2':
            await _ocupacion();
          case '3':
            await _victorias();
          case '4':
            await _resumen();
          case '5':
            await _general();
          default:
            throw ValidacionException('Opción no válida');
        }
      });
      Consola.pausa();
    }
  }

  Future<void> _combinada() async {
    Consola.titulo('Consulta combinada');
    final pais = Consola.leer('País (Enter = cualquiera)');
    final nivelTexto = Consola.leer('Nivel mínimo (Enter = 1)');
    final estado = Consola.leer('Estado del torneo (Enter = en curso)');
    final filas = await _servicio.consultaCombinada(
      pais: pais.isEmpty ? null : pais,
      nivelMinimo: nivelTexto.isEmpty
          ? 1
          : Validador.entero(nivelTexto, 'El nivel mínimo', min: 1, max: 100),
      estadoTorneo: estado.isEmpty ? 'en curso' : estado,
    );
    Consola.tabla(
      ['Jugador', 'País', 'Nivel', 'Torneo', 'Puntos'],
      [
        for (final f in filas)
          [f.nickname, f.pais, '${f.nivel}', f.torneo, '${f.puntos}'],
      ],
    );
  }

  Future<void> _ocupacion() async {
    Consola.titulo('Participaciones por torneo');
    final datos = await _servicio.ocupacionPorTorneo();
    Consola.tabla(
      ['Torneo', 'Estado', 'Inscritos', 'Aforo', 'Plazas libres', 'Ocupación'],
      [
        for (final o in datos)
          [
            o.torneo.nombre,
            o.torneo.estado,
            '${o.inscritos}',
            '${o.torneo.aforoMaximo}',
            '${o.plazasLibres}',
            '${o.porcentaje.toStringAsFixed(1)} %',
          ],
      ],
    );
  }

  Future<void> _victorias() async {
    Consola.titulo('Victorias por jugador');
    final datos = await _servicio.victoriasPorJugador();
    Consola.tabla(
      [
        'Jugador',
        'Victorias',
        'Empates',
        'Derrotas',
        'Partidas',
        '% victorias',
      ],
      [
        for (final e in datos)
          [
            e.nickname,
            '${e.victorias}',
            '${e.empates}',
            '${e.derrotas}',
            '${e.partidas}',
            '${e.porcentajeVictorias.toStringAsFixed(1)} %',
          ],
      ],
    );
  }

  /// Recorre todas las tablas con el mismo código: es polimorfismo, porque
  /// cada elemento es una Entidad aunque sea de una clase distinta.
  Future<void> _general() async {
    Consola.titulo('Resumen general de los datos');
    final grupos = await _servicio.resumenGeneral();
    final paises = (await _servicio.paisesRepresentados()).toList()..sort();
    grupos.forEach((nombre, filas) {
      print('$nombre: ${filas.length}');
      for (final fila in filas.take(3)) {
        print('  - ${fila.resumen()}');
      }
      if (filas.length > 3) print('  ... y ${filas.length - 3} más');
    });
    print('\nPaíses de los jugadores (${paises.length}): ${paises.join(', ')}');
  }

  Future<void> _resumen() async {
    Consola.titulo('Clasificación y resumen');
    final id = Validador.entero(
      Consola.leer('ID del torneo'),
      'El id del torneo',
      min: 1,
    );
    final r = await _servicio.resumenClasificacion(id);
    print('${r.torneo.nombre} (${r.torneo.videojuego}) - ${r.torneo.estado}\n');
    Consola.tabla(
      ['Pos', 'Jugador', 'Puntos', 'Victorias', 'Derrotas'],
      [
        for (var i = 0; i < r.tabla.length; i++)
          [
            '${i + 1}',
            r.tabla[i].nickname ?? '-',
            '${r.tabla[i].puntos}',
            '${r.tabla[i].victorias}',
            '${r.tabla[i].derrotas}',
          ],
      ],
    );
    print('\nLíder: ${r.lider?.nickname ?? '-'}');
    print('Media de puntos: ${r.mediaPuntos.toStringAsFixed(2)}');
    print('Partidas jugadas: ${r.partidasJugadas}');
  }
}
