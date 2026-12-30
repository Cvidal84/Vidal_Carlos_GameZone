import 'package:gamezone/models/partida.dart';
import 'package:gamezone/menu/menu_torneos.dart';
import 'package:gamezone/services/participacion_service.dart';
import 'package:gamezone/services/resultado_service.dart';
import 'package:gamezone/utils/consola.dart';
import 'package:gamezone/utils/validador.dart';

/// Pantalla 06 del diseño de Figma: registrar un resultado.
/// Éxito = pantalla 07, error = pantalla 08.
class MenuReto {
  final ResultadoService _reto;
  final ParticipacionService _participaciones;

  MenuReto(this._reto, this._participaciones);

  Future<void> ejecutar() async {
    await Consola.proteger(_registrar);
    Consola.pausa();
  }

  Future<void> _registrar() async {
    Consola.titulo('Registrar resultado');

    // 1. Elegir torneo entre los que están en curso
    final enCurso = await _participaciones.listarTorneos(estado: 'en curso');
    Consola.tabla(
      ['ID', 'Torneo', 'Videojuego'],
      [
        for (final t in enCurso) ['${t.id}', t.nombre, t.videojuego],
      ],
    );
    final torneoId = Validador.entero(
      Consola.leer('\nID del torneo'),
      'El id del torneo',
      min: 1,
    );

    // 2. Mostrar quién está inscrito, para ayudar a escribir los nicknames
    final inscritos = await _participaciones.clasificacion(torneoId);
    print('Inscritos: ${inscritos.map((p) => p.nickname).join(', ')}');

    // 3. Datos del resultado
    final nick1 = Consola.leer('Nickname del jugador 1');
    final nick2 = Consola.leer('Nickname del jugador 2');
    print('Resultado: 1) gana el jugador 1  2) empate  3) gana el jugador 2');
    final resultado = ResultadoService.resultadoDesdeOpcion(
      Consola.leer('Elige resultado'),
    );

    // 4. Llamada al reto (transacción en PostgreSQL)
    final r = await _reto.registrar(
      torneoId: torneoId,
      nickname1: nick1,
      nickname2: nick2,
      resultado: resultado,
    );

    // 5. Pantalla de éxito
    final texto = switch (r.resultado) {
      Resultado.gana1 => 'Gana ${r.nickname1}',
      Resultado.gana2 => 'Gana ${r.nickname2}',
      Resultado.empate => 'Empate',
    };
    Consola.ok('Resultado registrado (partida ${r.partidaId}): $texto');
    print('${r.nickname1}: ${r.puntos1} pts en el torneo');
    print('${r.nickname2}: ${r.puntos2} pts en el torneo');
    print('\nClasificación actualizada:');
    MenuTorneos.mostrarClasificacion(
      await _participaciones.clasificacion(torneoId),
    );
  }
}
