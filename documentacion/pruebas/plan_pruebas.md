# Plan de pruebas · GameZone

Cada prueba se ejecuta en la aplicación de consola (`dart run`, carpeta `dart/`) contra la
base de datos real de Supabase. Las capturas están en `capturas/`.

Estado: **OK** = el resultado obtenido coincide con el esperado · **KO** = no coincide.

## Pruebas generales

| ID | Objetivo | Datos de entrada | Resultado esperado | Resultado obtenido | Captura | Estado |
|---|---|---|---|---|---|---|
| PG-01 | Conexión con Supabase | `dart run`; menú 1 › 1 (listar), sin filtro | Aparece el menú y se listan los 8 jugadores de la base de datos | Se muestra el menú y el listado con los 8 jugadores y el pie «8 jugadores». | `capturas/PG-01.png` | OK |
| PG-02 | Inserción (RF1) | Menú 1 › 4: Laura Gil, laura.gil@example.com, LauraGG, España, nivel 45 | «✓ Jugador guardado: LauraGG (España) - nivel 45» con su id | «✓ Jugador guardado: LauraGG (España) - nivel 45 (id 14)». El primer intento dio un error de conexión por un corte puntual de red; el segundo se guardó bien. | `capturas/PG-02.png` | OK |
| PG-03 | Consulta (RF2, RF9) | Menú 1 › 3, id 1 | Ficha de ShadowFox y sus dos torneos (Copa Invierno: posición 1, 9 pts) | Ficha de ShadowFox (nivel 82, registro 2026-09-03) con Copa Invierno 2026 (pos. 1, 9 pts, 3 V) y Liga Relámpago (pos. 1, 3 pts, 1 V). | `capturas/PG-03.png` | OK |
| PG-04 | Actualización (RF4) | Menú 1 › 5, id de LauraGG; nivel 60; Enter en el resto | «✓ Jugador actualizado: LauraGG (España) - nivel 60» | «✓ Jugador actualizado: LauraGG (España) - nivel 60»; el resto de campos se conservó con Enter. | `capturas/PG-04.png` | OK |
| PG-05 | Eliminación (RF5) | Menú 1 › 6, id de LauraGG; confirmar con `s` | Aviso «Esta acción no se puede deshacer»; «✓ Jugador eliminado» | Aviso «Esta acción no se puede deshacer»; tras `s`, «✓ Jugador eliminado». | `capturas/PG-05.png` | OK |
| PG-06 | Búsqueda sin resultados (RF3) | Menú 1 › 2, texto `zzzz` | «(sin resultados)» y «0 jugadores» | «(sin resultados)» y «0 jugadores», sin error. | `capturas/PG-06.png` | OK |
| PG-07 | Entrada inválida (RN2) | Menú 1 › 4: Test, test@example.com, TestUser, España, nivel `150` | «✗ El nivel debe estar entre 1 y 100» y no se guarda nada | «✗ El nivel debe estar entre 1 y 100»; no se guarda nada. | `capturas/PG-07.png` | OK |
| PG-08 | Error de conexión | Wi-Fi desactivado; menú 1 › 1 | «✗ Error de conexión. Inténtalo de nuevo.» y el programa sigue funcionando | «✗ Error de conexión. Inténtalo de nuevo.» a los 15 s; el programa sigue funcionando (ver incidencias). | `capturas/PG-08.png` | OK |

## Pruebas del reto (registrar resultado, puntos y clasificación)

| ID | Tipo | Objetivo | Datos de entrada | Resultado esperado | Resultado obtenido | Captura | Estado |
|---|---|---|---|---|---|---|---|
| R-01 | Correcta | Victoria registrada y clasificación recalculada (RN7) | Menú 3, torneo 2 (Liga Relámpago), NovaStrike vs CyberLynx, resultado 1 | «✓ Resultado registrado»; NovaStrike 3 pts, CyberLynx 0; clasificación: 1.º ShadowFox (3), 2.º NovaStrike (3, una derrota más), CyberLynx último | «✓ Resultado registrado (partida 14): Gana NovaStrike». NovaStrike 3 pts, CyberLynx 0. Clasificación: 1.º ShadowFox (3), 2.º NovaStrike (3), 3.º LunaByte, 4.º FrostMage, 5.º CyberLynx (0, 1 derrota). | `capturas/R-01.png` | OK |
| R-02 | Incorrecta | Jugador no inscrito en el torneo (RN6) | Menú 3, torneo 2, ShadowFox vs PixelWolf, resultado 1 | «✗ Este nickname no está registrado en el torneo»; no cambia ningún punto | «✗ Este nickname no está registrado en el torneo»; no se guarda ninguna partida. | `capturas/R-02.png` | OK |
| R-03 | Límite | Empate entre dos jugadores sin partidas previas: reparto mínimo de puntos (1–1) | Menú 3, torneo 2, LunaByte vs FrostMage, resultado 2 | «✓ Resultado registrado: Empate»; ambos 1 pt, 0 victorias, 1 empate, 0 derrotas | «✓ Resultado registrado (partida 15): Empate». LunaByte y FrostMage con 1 pt, 0 V, 1 E, 0 D. | `capturas/R-03.png` | OK |

## Pruebas adicionales ya verificadas en el desarrollo

- Reglas en la base de datos (SQL Editor): jugador contra sí mismo, torneo no en curso y jugador
  no inscrito, llamando directamente a `registrar_resultado` (sin pasar por Dart).
- Nickname duplicado (RN1) y borrado de un jugador con participaciones (RN8).
- Validación de nivel fuera de 1–100 en el modelo `Jugador` (RN2).
- Inscripción en torneo en curso (RN5) y doble inscripción (RN4).

## Incidencias encontradas y resueltas

| Incidencia | Causa | Solución |
|---|---|---|
| El programa no terminaba tras la última consulta | El cliente de Supabase mantiene recursos abiertos | Método `Conexion.cerrar()` al salir |
| Las listas salían en orden inverso | En el paquete de Supabase para Dart `.order()` es descendente por defecto | `ascending: true` explícito |
| Dato de la contraseña en lugar de la clave en `.env` | Confusión entre contraseña de la base de datos y clave pública | Usar la clave *publishable* |
| Sin red, el programa se quedaba esperando sin mostrar nada (detectado en PG-08) | Las peticiones HTTP no tenían tiempo máximo de espera | Cliente HTTP con límite de 15 s en `Conexion`; al agotarse se muestra el error de conexión |
| Error de conexión puntual al dar de alta un jugador (PG-02) | Corte momentáneo de red; el mensaje de error funcionó como estaba previsto | Se repitió la prueba y se guardó correctamente |
| Faltaban la clase abstracta, la herencia y el polimorfismo que pide la actividad 11 (detectado al preparar el diagrama UML) | Los cuatro modelos eran clases independientes | Clase abstracta `Entidad`; `Jugador`, `Torneo`, `Participacion` y `Partida` heredan de ella; uso polimorfista en el resumen general de Estadísticas |

