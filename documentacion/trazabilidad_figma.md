# Trazabilidad Figma – Dart – Supabase

Relaciona cada pantalla diseñada en Figma con la opción del menú de consola, el método Dart que
la implementa y la operación que se ejecuta en Supabase. Los nombres son los del código final
(`dart/lib/`). La arquitectura es: `menu` → `services` → `repositories` → Supabase.

## Matriz principal

| Pantalla de Figma | Opción en la consola | Servicio y repositorio (Dart) | Operación en Supabase | Requisitos |
|---|---|---|---|---|
| 04 Formulario (alta) | 1 › 4 Añadir jugador | `JugadorService.registrar()` → `JugadorRepository.insertar()` | INSERT en `jugadores` | RF1, RN1, RN2 |
| 02 Listado | 1 › 1 Listar | `JugadorService.listar()` → `JugadorRepository.listar()` | SELECT con filtro por país y orden | RF3, RF6, RF7 |
| 02 Listado (búsqueda) | 1 › 2 Buscar por nickname | `JugadorService.buscar()` → `JugadorRepository.buscarPorNickname()` | SELECT con `ilike` | RF3 |
| 03 Detalle | 1 › 3 Ver detalle | `JugadorService.buscarPorId()` → `JugadorRepository.buscarPorId()` y `ParticipacionService.torneosDeJugador()` → `ParticipacionRepository.listarPorJugador()` | SELECT por id y SELECT de sus participaciones | RF2, RF9 |
| 04 Formulario (edición) | 1 › 5 Modificar | `JugadorService.modificar()` → `JugadorRepository.actualizar()` | UPDATE en `jugadores` | RF4, RN1, RN2 |
| E5 Confirmación de eliminación | 1 › 6 Eliminar | `JugadorService.eliminar()` → `JugadorRepository.eliminar()` | DELETE (RESTRICT si tiene participaciones) | RF5, RN8 |
| Torneos (lista) | 2 › 1 Ver torneos | `ParticipacionService.listarTorneos()` → `TorneoRepository.listar()` | SELECT en `torneos` | RF9 |
| Torneos (inscripción) | 2 › 2 Inscribir jugador | `ParticipacionService.inscribir()` → `ParticipacionRepository.inscribir()` | INSERT en `participaciones` (trigger `comprobar_inscripcion`) | RF9, RN4, RN5 |
| Torneos (baja) | 2 › 3 Dar de baja | `ParticipacionService.darDeBaja()` → `ParticipacionRepository.darDeBaja()` | DELETE en `participaciones` (solo torneos abiertos) | RF9, RN5 |
| 05 Clasificación | 2 › 4 Clasificación | `ParticipacionService.clasificacion()` → `ParticipacionRepository.clasificacion()` | SELECT ordenado por posición | RF9, RN7 |
| 06 Registrar resultado | 3 Registrar resultado | `ResultadoService.registrar()` → `PartidaRepository.registrarResultado()` | Función RPC `registrar_resultado` (una transacción) | RF10, RN6, RN7 |
| 05 Estadísticas | 4 › 1 Consulta combinada | `EstadisticaService.consultaCombinada()` | SELECT de jugadores, torneos y participaciones combinados en Dart | RF8 |
| 05 Estadísticas | 4 › 2 Ocupación por torneo | `EstadisticaService.ocupacionPorTorneo()` | SELECT y cálculo (inscritos / aforo) | RF8 |
| 05 Estadísticas | 4 › 3 Victorias por jugador | `EstadisticaService.victoriasPorJugador()` | SELECT y cálculo (porcentaje de victorias) | RF8 |
| 05 Estadísticas | 4 › 4 Resumen de clasificación | `EstadisticaService.resumenClasificacion()` | SELECT y cálculo (media de puntos, partidas) | RF8, RF10 |
| 05 Estadísticas | 4 › 5 Resumen general | `EstadisticaService.resumenGeneral()` y `paisesRepresentados()` | SELECT en las cuatro tablas; se recorren como `Entidad` (polimorfismo) y `Set` de países | RF8 |

Sobre los nombres: el enunciado habla de `calcularEstadisticas()`. En el código ese cálculo está
repartido en los cuatro métodos de `EstadisticaService`, uno por estadística. El método
`registrarResultado()` pertenece a `PartidaRepository` y lo llama `ResultadoService.registrar()`
tras validar las reglas en Dart.

## Datos que muestra cada pantalla

- **Jugador:** nickname, nombre, email, país, nivel (1–100), fecha de registro. El formulario
  pide nombre, email, nickname, país y nivel.
- **Detalle de jugador:** datos del jugador y, por cada torneo, posición, puntos, partidas,
  victorias, empates y derrotas.
- **Clasificación:** posición, nickname, puntos, partidas y V/E/D. Orden: puntos, después más
  victorias, después menos derrotas (RN7).
- **Registrar resultado:** torneo, jugador 1, jugador 2 y resultado (gana 1, empate o gana 2).
  Victoria 3 puntos, empate 1, derrota 0.

## Mensajes de error: diseño en Figma y comportamiento real

| Mensaje | Origen | Dónde se genera | Probado en |
|---|---|---|---|
| «Este nickname ya existe» | UNIQUE nickname (RN1) | `JugadorRepository._traducir()` (error 23505) | Desarrollo |
| «Este nickname no está registrado en el torneo» | Jugador no inscrito (RN6) | `ResultadoService.registrar()` y función `registrar_resultado` | R-02 |
| «Error de conexión. Inténtalo de nuevo.» | Fallo o falta de red | `Consola.proteger()` y límite de 15 s en `Conexion` | PG-08 |
| «Esta acción no se puede deshacer.» | Confirmación antes de DELETE | `MenuJugadores._eliminar()` | PG-05 |
| «El nivel debe estar entre 1 y 100» | CHECK nivel (RN2) | `Jugador.nivel` (setter) | PG-07 |

## Diferencias entre el diseño de Figma y el programa

- **Datos de ejemplo.** Las capturas de Figma usan cifras ilustrativas (12 partidas en total).
  La base de datos real tiene ahora 15 partidas: 12 en la Copa Invierno 2026 (las del diseño) y
  3 en la Liga Relámpago, de las que 2 salieron de las pruebas R-01 y R-03. En la Copa Invierno
  la clasificación coincide con Figma: ShadowFox 9, PixelWolf 7, NovaStrike 6, IronByte 4,
  CyberLynx 3.
- **Interfaz.** Figma muestra pantallas gráficas y el programa es de consola, como pide el
  enunciado. Cada pantalla se convierte en una opción de menú con el mismo contenido.
