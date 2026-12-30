-- =====================================================================
-- GameZone · datos_prueba.sql
-- Datos de ejemplo que cuadran con las capturas de Figma.
--   8 jugadores · 3 torneos (2 en curso, 1 abierto)
--   15 inscripciones · 12 partidas (todas en el torneo 1)
-- Ejecutar DESPUÉS de schema.sql y policies.sql.
-- Se puede repetir: vacía las tablas y reinicia los ids.
-- =====================================================================

truncate partidas, participaciones, torneos, jugadores restart identity cascade;

-- JUGADORES (ids 1..8 en este orden)
insert into jugadores (nickname, nombre, email, pais, nivel, fecha_registro) values
 ('ShadowFox',  'Álvaro Reyes',    'alvaro.reyes@example.com',    'España',    82, '2026-09-03'),
 ('PixelWolf',  'Lucía Marín',     'lucia.marin@example.com',     'España',    76, '2026-09-10'),
 ('NovaStrike', 'Mateo Fernández', 'mateo.fernandez@example.com', 'Argentina', 71, '2026-09-18'),
 ('IronByte',   'Sofía Castillo',  'sofia.castillo@example.com',  'México',    64, '2026-10-02'),
 ('CyberLynx',  'Diego Navarro',   'diego.navarro@example.com',   'Chile',     58, '2026-10-15'),
 ('RexOmega',   'Paula Ortega',    'paula.ortega@example.com',    'Colombia',  49, '2026-11-01'),
 ('LunaByte',   'Hugo Salazar',    'hugo.salazar@example.com',    'Perú',      37, '2026-11-12'),
 ('FrostMage',  'Irene Campos',    'irene.campos@example.com',    'España',    25, '2026-11-20');

-- TORNEOS (ids 1..3). Se crean "abierto" para poder inscribir (RN5) y
-- después se pasan a "en curso" los dos primeros.
insert into torneos (nombre, videojuego, fecha_inicio, fecha_fin, aforo_maximo, cuota, estado) values
 ('Copa Invierno 2026', 'EA FC 26',      '2026-12-15', '2027-01-15',  8, 10.00, 'abierto'),
 ('Liga Relámpago',     'Rocket League', '2026-12-20', '2027-01-31',  8,  5.00, 'abierto'),
 ('Open Primavera',     'Valorant',      '2027-03-01', '2027-03-15', 16, 15.00, 'abierto');

-- INSCRIPCIONES: 8 + 5 + 2 = 15
insert into participaciones (torneo_id, jugador_id) values
 (1,1),(1,2),(1,3),(1,4),(1,5),(1,6),(1,7),(1,8),   -- Copa Invierno: los 8
 (2,1),(2,3),(2,5),(2,7),(2,8),                      -- Liga Relámpago: 5
 (3,2),(3,4);                                        -- Open Primavera: 2

update torneos set estado = 'en curso' where id in (1, 2);

-- PARTIDAS del torneo 1 (ganador_id NULL = empate)
-- 1 ShadowFox, 2 PixelWolf, 3 NovaStrike, 4 IronByte,
-- 5 CyberLynx, 6 RexOmega, 7 LunaByte, 8 FrostMage
insert into partidas (torneo_id, jugador1_id, jugador2_id, ganador_id, fecha) values
 (1, 1, 8, 1,    '2026-12-16'),
 (1, 1, 6, 1,    '2026-12-17'),
 (1, 1, 7, 1,    '2026-12-18'),
 (1, 2, 5, 2,    '2026-12-19'),
 (1, 2, 3, 2,    '2026-12-20'),
 (1, 3, 8, 3,    '2026-12-21'),
 (1, 3, 7, 3,    '2026-12-22'),
 (1, 4, 8, 4,    '2026-12-23'),
 (1, 5, 6, 5,    '2026-12-24'),
 (1, 6, 3, 6,    '2026-12-26'),
 (1, 2, 8, null, '2026-12-27'),
 (1, 4, 7, null, '2026-12-28');

-- ESTADÍSTICAS: se calculan a partir de las partidas (RN7:
-- victoria 3, empate 1, derrota 0) para que siempre cuadren.
with resultados as (
    select torneo_id, jugador1_id as jugador_id,
           case when ganador_id is null then 'E'
                when ganador_id = jugador1_id then 'V' else 'D' end as r
      from partidas
    union all
    select torneo_id, jugador2_id,
           case when ganador_id is null then 'E'
                when ganador_id = jugador2_id then 'V' else 'D' end
      from partidas
), totales as (
    select torneo_id, jugador_id,
           count(*) filter (where r = 'V') as v,
           count(*) filter (where r = 'E') as e,
           count(*) filter (where r = 'D') as d
      from resultados
     group by torneo_id, jugador_id
)
update participaciones p
   set victorias = t.v,
       empates   = t.e,
       derrotas  = t.d,
       puntos    = t.v * 3 + t.e
  from totales t
 where p.torneo_id = t.torneo_id and p.jugador_id = t.jugador_id;

-- POSICIÓN (RN7: puntos, luego más victorias, luego menos derrotas)
-- Solo en torneos que ya tienen partidas.
with clasif as (
    select id,
           row_number() over (
               partition by torneo_id
               order by puntos desc, victorias desc, derrotas asc, id asc
           ) as pos
      from participaciones
     where torneo_id in (select distinct torneo_id from partidas)
)
update participaciones p
   set posicion = c.pos
  from clasif c
 where p.id = c.id;

-- COMPROBACIÓN: debe salir ShadowFox 9, PixelWolf 7, NovaStrike 6,
-- IronByte 4, CyberLynx 3, RexOmega 3, LunaByte 1, FrostMage 1.
select p.posicion, j.nickname, p.puntos, p.victorias, p.empates, p.derrotas
  from participaciones p
  join jugadores j on j.id = p.jugador_id
 where p.torneo_id = 1
 order by p.posicion;
