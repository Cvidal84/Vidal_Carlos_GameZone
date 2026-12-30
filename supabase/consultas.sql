-- =====================================================================
-- GameZone · consultas.sql
-- Actividad 20 (cinco consultas) y Actividad 21 (tres estadísticas)
-- en SQL puro. Son las mismas que luego hará Dart con el paquete
-- supabase; aquí sirven para comprobar el resultado esperado.
-- Cada consulta se ejecuta por separado (selecciona y pulsa Run).
-- =====================================================================

-- ---------------------------------------------------------------------
-- CONSULTA 1 · Buscar por nombre (nickname que contenga "fox")
-- Dart: buscarPorNickname()  ->  .ilike('nickname', '%fox%')
-- ---------------------------------------------------------------------
select id, nickname, nombre, pais, nivel
  from jugadores
 where nickname ilike '%fox%';

-- ---------------------------------------------------------------------
-- CONSULTA 2 · Filtrar por una propiedad (jugadores de España)
-- Dart: listar(pais: 'España')  ->  .eq('pais', 'España')
-- ---------------------------------------------------------------------
select id, nickname, nombre, nivel
  from jugadores
 where pais = 'España';

-- ---------------------------------------------------------------------
-- CONSULTA 3 · Ordenar ascendente o descendente (por nivel, de mayor a menor)
-- Dart: listar(orden: 'nivel', ascendente: false)  ->  .order('nivel', ascending: false)
-- ---------------------------------------------------------------------
select nickname, pais, nivel
  from jugadores
 order by nivel desc;

-- ---------------------------------------------------------------------
-- CONSULTA 4 · Registros relacionados (torneos en los que juega un jugador)
-- Dart: .select('puntos, torneos(nombre, videojuego, estado)').eq('jugador_id', 1)
-- ---------------------------------------------------------------------
select j.nickname, t.nombre as torneo, t.videojuego, t.estado,
       p.puntos, p.posicion
  from participaciones p
  join jugadores j on j.id = p.jugador_id
  join torneos   t on t.id = p.torneo_id
 where j.id = 1
 order by t.fecha_inicio;

-- ---------------------------------------------------------------------
-- CONSULTA 5 · Varios criterios combinados
-- Jugadores de España con nivel >= 50 inscritos en un torneo en curso,
-- ordenados por puntos.
-- Dart: encadenar .eq() .gte() y .order() sobre participaciones
-- ---------------------------------------------------------------------
select j.nickname, j.pais, j.nivel, t.nombre as torneo, p.puntos
  from participaciones p
  join jugadores j on j.id = p.jugador_id
  join torneos   t on t.id = p.torneo_id
 where j.pais = 'España'
   and j.nivel >= 50
   and t.estado = 'en curso'
 order by p.puntos desc;

-- =====================================================================
-- ESTADÍSTICAS (Actividad 21): participaciones, victorias, clasificación
-- =====================================================================

-- ---------------------------------------------------------------------
-- ESTADÍSTICA 1 · Participaciones: inscritos por torneo y plazas libres
-- ---------------------------------------------------------------------
select t.nombre, t.estado, t.aforo_maximo,
       count(p.id)                  as inscritos,
       t.aforo_maximo - count(p.id) as plazas_libres
  from torneos t
  left join participaciones p on p.torneo_id = t.id
 group by t.id, t.nombre, t.estado, t.aforo_maximo
 order by t.id;

-- ---------------------------------------------------------------------
-- ESTADÍSTICA 2 · Victorias: total por jugador y porcentaje de victorias
-- ---------------------------------------------------------------------
select j.nickname,
       sum(p.victorias)                                  as victorias,
       sum(p.victorias + p.empates + p.derrotas)         as partidas,
       round(100.0 * sum(p.victorias)
             / nullif(sum(p.victorias + p.empates + p.derrotas), 0), 1) as pct_victorias
  from jugadores j
  join participaciones p on p.jugador_id = j.id
 group by j.id, j.nickname
having sum(p.victorias + p.empates + p.derrotas) > 0
 order by victorias desc, pct_victorias desc;

-- ---------------------------------------------------------------------
-- ESTADÍSTICA 3 · Clasificación del torneo 1 (RN7)
-- ---------------------------------------------------------------------
select p.posicion, j.nickname, p.puntos, p.victorias, p.empates, p.derrotas
  from participaciones p
  join jugadores j on j.id = p.jugador_id
 where p.torneo_id = 1
 order by p.puntos desc, p.victorias desc, p.derrotas asc;
