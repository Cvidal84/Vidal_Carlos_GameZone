import 'package:gamezone/models/jugador.dart';
import 'package:gamezone/services/jugador_service.dart';
import 'package:gamezone/services/participacion_service.dart';
import 'package:gamezone/utils/consola.dart';
import 'package:gamezone/utils/validacion_exception.dart';
import 'package:gamezone/utils/validador.dart';

/// Pantallas 02 Listado, 03 Detalle y 04 Formulario del diseño de Figma.
class MenuJugadores {
  final JugadorService _jugadores;
  final ParticipacionService _participaciones;

  MenuJugadores(this._jugadores, this._participaciones);

  Future<void> ejecutar() async {
    while (true) {
      print('''

--- JUGADORES ---
1. Listar (filtrar por país y ordenar)
2. Buscar por nickname
3. Ver detalle de un jugador
4. Añadir jugador
5. Modificar jugador
6. Eliminar jugador
0. Volver''');
      final opcion = Consola.leer('Elige una opción');
      if (opcion == '0') return;
      await Consola.proteger(() async {
        switch (opcion) {
          case '1':
            await _listar();
          case '2':
            await _buscar();
          case '3':
            await _detalle();
          case '4':
            await _alta();
          case '5':
            await _modificar();
          case '6':
            await _eliminar();
          default:
            throw ValidacionException('Opción no válida');
        }
      });
      Consola.pausa();
    }
  }

  void _mostrar(List<Jugador> lista) {
    Consola.tabla(
      ['ID', 'Nickname', 'Nombre', 'País', 'Nivel'],
      [
        for (final j in lista)
          ['${j.id}', j.nickname, j.nombre, j.pais, '${j.nivel}'],
      ],
    );
    print('\n${Consola.plural(lista.length, 'jugador', 'jugadores')}');
  }

  Future<void> _listar() async {
    Consola.titulo('Listado de jugadores');
    final pais = Consola.leer('Filtrar por país (Enter = todos)');
    print('Ordenar por: 1) nickname  2) nivel  3) país  4) fecha de registro');
    final orden = Consola.leer('Orden (Enter = nickname)');
    final columnas = {
      '': 'nickname',
      '1': 'nickname',
      '2': 'nivel',
      '3': 'pais',
      '4': 'fecha_registro',
    };
    final columna = columnas[orden];
    if (columna == null) throw ValidacionException('Orden no válido');
    final desc = Consola.leer('¿Descendente? (s/n, Enter = no)').toLowerCase();
    final lista = await _jugadores.listar(
      pais: pais,
      orden: columna,
      ascendente: desc != 's',
    );
    _mostrar(lista);
  }

  Future<void> _buscar() async {
    Consola.titulo('Buscar por nickname');
    final texto = Consola.leer('Texto a buscar');
    _mostrar(await _jugadores.buscar(texto));
  }

  Future<void> _detalle() async {
    Consola.titulo('Detalle de un jugador');
    final id = Validador.entero(
      Consola.leer('ID del jugador'),
      'El id',
      min: 1,
    );
    final j = await _jugadores.buscarPorId(id);
    print('Nickname:  ${j.nickname}');
    print('Nombre:    ${j.nombre}');
    print('Email:     ${j.email}');
    print('País:      ${j.pais}');
    print('Nivel:     ${j.nivel}');
    print('Registro:  ${Consola.fecha(j.fechaRegistro!)}');

    final torneos = await _participaciones.torneosDeJugador(id);
    print('\nTorneos:');
    Consola.tabla(
      ['Torneo', 'Posición', 'Puntos', 'Partidas', 'V', 'E', 'D'],
      [
        for (final p in torneos)
          [
            p.torneoNombre ?? '-',
            '${p.posicion ?? '-'}',
            '${p.puntos}',
            '${p.partidas}',
            '${p.victorias}',
            '${p.empates}',
            '${p.derrotas}',
          ],
      ],
    );
  }

  Future<void> _alta() async {
    Consola.titulo('Añadir jugador');
    final nombre = Consola.leer('Nombre');
    final email = Consola.leer('Email');
    final nickname = Consola.leer('Nickname');
    final pais = Consola.leer('País');
    final nivel = Consola.leer('Nivel (1-100)');
    final j = await _jugadores.registrar(
      nickname: nickname,
      nombre: nombre,
      email: email,
      pais: pais,
      nivel: nivel,
    );
    Consola.ok('Jugador guardado: $j (id ${j.id})');
  }

  Future<void> _modificar() async {
    Consola.titulo('Modificar jugador');
    final id = Validador.entero(
      Consola.leer('ID del jugador'),
      'El id',
      min: 1,
    );
    final actual = await _jugadores.buscarPorId(id);
    print('Pulsa Enter en un campo para dejarlo como está.');
    final nombre = Consola.leer('Nombre [${actual.nombre}]');
    final email = Consola.leer('Email [${actual.email}]');
    final nickname = Consola.leer('Nickname [${actual.nickname}]');
    final pais = Consola.leer('País [${actual.pais}]');
    final nivel = Consola.leer('Nivel [${actual.nivel}]');
    final j = await _jugadores.modificar(
      id,
      nickname: nickname,
      nombre: nombre,
      email: email,
      pais: pais,
      nivel: nivel,
    );
    Consola.ok('Jugador actualizado: $j');
  }

  Future<void> _eliminar() async {
    Consola.titulo('Eliminar jugador');
    final id = Validador.entero(
      Consola.leer('ID del jugador'),
      'El id',
      min: 1,
    );
    final j = await _jugadores.buscarPorId(id);
    print('Vas a eliminar a $j.');
    if (!Consola.confirmar('Esta acción no se puede deshacer. ¿Continuar?')) {
      print('Operación cancelada.');
      return;
    }
    await _jugadores.eliminar(id);
    Consola.ok('Jugador eliminado');
  }
}
