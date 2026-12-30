-- =====================================================================
-- GameZone · schema.sql
-- Estructura de la base de datos (PostgreSQL / Supabase)
-- Autor: Carlos Vidal Puigcerver
-- Ejecutar en Supabase: SQL Editor > New query > pegar > Run
-- Es seguro repetirlo: borra y vuelve a crear todo (solo en desarrollo).
-- =====================================================================

drop table if exists partidas       cascade;
drop table if exists participaciones cascade;
drop table if exists torneos        cascade;
drop table if exists jugadores      cascade;
drop function if exists comprobar_inscripcion() cascade;

-- ---------------------------------------------------------------------
-- JUGADORES
-- RN1: nickname y email únicos.  RN2: nivel entre 1 y 100.
-- ---------------------------------------------------------------------
create table jugadores (
    id              bigint generated always as identity primary key,
    nickname        text        not null unique,
    nombre          text        not null,
    email           text        not null unique,
    pais            text        not null,
    nivel           integer     not null default 1,
    fecha_registro  date        not null default current_date,
    constraint ck_jugadores_nivel    check (nivel between 1 and 100),
    constraint ck_jugadores_nickname check (length(trim(nickname)) >= 3),
    constraint ck_jugadores_email    check (email like '%_@_%._%')
);

-- ---------------------------------------------------------------------
-- TORNEOS
-- RN3: la fecha de fin no puede ser anterior a la de inicio.
-- ---------------------------------------------------------------------
create table torneos (
    id            bigint generated always as identity primary key,
    nombre        text           not null,
    videojuego    text           not null,
    fecha_inicio  date           not null,
    fecha_fin     date           not null,
    aforo_maximo  integer        not null,
    cuota         numeric(8,2)   not null default 0,
    estado        text           not null default 'abierto',
    constraint ck_torneos_fechas check (fecha_fin >= fecha_inicio),
    constraint ck_torneos_aforo  check (aforo_maximo > 0),
    constraint ck_torneos_cuota  check (cuota >= 0),
    constraint ck_torneos_estado check (estado in ('abierto', 'en curso', 'finalizado'))
);

-- ---------------------------------------------------------------------
-- PARTICIPACIONES (jugador dentro de un torneo)
-- RN4: un jugador solo se inscribe una vez en cada torneo.
-- RN8: no se puede borrar un jugador con participaciones (RESTRICT).
-- Si se borra un torneo, se borran sus participaciones (CASCADE).
-- ---------------------------------------------------------------------
create table participaciones (
    id          bigint generated always as identity primary key,
    torneo_id   bigint   not null references torneos(id)   on delete cascade,
    jugador_id  bigint   not null references jugadores(id) on delete restrict,
    puntos      integer  not null default 0,
    victorias   integer  not null default 0,
    empates     integer  not null default 0,
    derrotas    integer  not null default 0,
    posicion    integer,
    constraint uq_participacion   unique (torneo_id, jugador_id),
    constraint ck_part_puntos     check (puntos    >= 0),
    constraint ck_part_victorias  check (victorias >= 0),
    constraint ck_part_empates    check (empates   >= 0),
    constraint ck_part_derrotas   check (derrotas  >= 0),
    constraint ck_part_posicion   check (posicion is null or posicion >= 1)
);

-- ---------------------------------------------------------------------
-- PARTIDAS (resultado entre dos jugadores de un torneo)
-- ganador_id NULL = empate.
-- RN6: los dos jugadores son distintos; que estén inscritos y que el
--      torneo esté en curso lo comprueba la función registrar_resultado.
-- ---------------------------------------------------------------------
create table partidas (
    id          bigint generated always as identity primary key,
    torneo_id   bigint  not null references torneos(id)   on delete cascade,
    jugador1_id bigint  not null references jugadores(id) on delete restrict,
    jugador2_id bigint  not null references jugadores(id) on delete restrict,
    ganador_id  bigint  references jugadores(id) on delete restrict,
    fecha       date    not null default current_date,
    constraint ck_partidas_distintos check (jugador1_id <> jugador2_id),
    constraint ck_partidas_ganador   check (
        ganador_id is null or ganador_id in (jugador1_id, jugador2_id)
    )
);

-- ---------------------------------------------------------------------
-- RN5: solo se puede inscribir en torneos ABIERTOS y con plazas libres.
-- ---------------------------------------------------------------------
create function comprobar_inscripcion() returns trigger
language plpgsql as $$
declare
    v_estado  text;
    v_aforo   integer;
    v_inscritos integer;
begin
    select estado, aforo_maximo into v_estado, v_aforo
      from torneos where id = new.torneo_id;

    if v_estado <> 'abierto' then
        raise exception 'El torneo no admite inscripciones (estado: %)', v_estado;
    end if;

    select count(*) into v_inscritos
      from participaciones where torneo_id = new.torneo_id;

    if v_inscritos >= v_aforo then
        raise exception 'El torneo está completo (aforo máximo: %)', v_aforo;
    end if;

    return new;
end;
$$;

create trigger trg_comprobar_inscripcion
    before insert on participaciones
    for each row execute function comprobar_inscripcion();

-- ---------------------------------------------------------------------
-- Índices para las consultas más habituales
-- ---------------------------------------------------------------------
create index idx_part_torneo  on participaciones (torneo_id);
create index idx_part_jugador on participaciones (jugador_id);
create index idx_partidas_torneo on partidas (torneo_id);

-- =====================================================================
-- RETO · registrar_resultado (RPC)
-- Registra una partida y actualiza puntos, estadísticas y clasificación
-- en UNA sola transacción: si algo falla, no se guarda nada.
--   p_resultado: 'gana1' | 'empate' | 'gana2'
-- Reglas: RN6 (torneo en curso, jugadores distintos e inscritos)
--         RN7 (victoria 3, empate 1, derrota 0; orden por puntos,
--              más victorias, menos derrotas)
-- SECURITY DEFINER: se ejecuta con los permisos del propietario, así la
-- app (rol anon) no necesita permiso para modificar puntos a mano.
-- =====================================================================
create or replace function registrar_resultado(
    p_torneo_id   bigint,
    p_jugador1_id bigint,
    p_jugador2_id bigint,
    p_resultado   text
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
    v_estado    text;
    v_ganador   bigint;
    v_partida   bigint;
    v_puntos1   integer;
    v_puntos2   integer;
begin
    -- Validaciones
    if p_jugador1_id = p_jugador2_id then
        raise exception 'Un jugador no puede jugar contra sí mismo';
    end if;

    if p_resultado not in ('gana1', 'empate', 'gana2') then
        raise exception 'Resultado no válido (usa gana1, empate o gana2)';
    end if;

    select estado into v_estado from torneos where id = p_torneo_id;
    if not found then
        raise exception 'El torneo no existe';
    end if;
    if v_estado <> 'en curso' then
        raise exception 'Solo se pueden registrar resultados en torneos en curso (estado: %)', v_estado;
    end if;

    -- Bloquea las dos filas (siempre en el mismo orden para evitar bloqueos mutuos)
    perform 1 from participaciones
     where torneo_id = p_torneo_id and jugador_id in (p_jugador1_id, p_jugador2_id)
     order by jugador_id
       for update;

    if not exists (select 1 from participaciones
                    where torneo_id = p_torneo_id and jugador_id = p_jugador1_id)
    or not exists (select 1 from participaciones
                    where torneo_id = p_torneo_id and jugador_id = p_jugador2_id) then
        raise exception 'Este nickname no está registrado en el torneo';
    end if;

    -- 1) Guardar la partida
    v_ganador := case p_resultado
                   when 'gana1' then p_jugador1_id
                   when 'gana2' then p_jugador2_id
                   else null end;

    insert into partidas (torneo_id, jugador1_id, jugador2_id, ganador_id)
    values (p_torneo_id, p_jugador1_id, p_jugador2_id, v_ganador)
    returning id into v_partida;

    -- 2) Actualizar a los dos jugadores
    update participaciones
       set victorias = victorias + (case when v_ganador = jugador_id then 1 else 0 end),
           empates   = empates   + (case when v_ganador is null      then 1 else 0 end),
           derrotas  = derrotas  + (case when v_ganador is not null and v_ganador <> jugador_id then 1 else 0 end),
           puntos    = puntos    + (case when v_ganador = jugador_id then 3
                                         when v_ganador is null      then 1
                                         else 0 end)
     where torneo_id = p_torneo_id
       and jugador_id in (p_jugador1_id, p_jugador2_id);

    -- 3) Recalcular la clasificación de todo el torneo
    update participaciones p
       set posicion = c.pos
      from (select id,
                   row_number() over (order by puntos desc, victorias desc, derrotas asc, id asc) as pos
              from participaciones
             where torneo_id = p_torneo_id) c
     where p.id = c.id;

    select puntos into v_puntos1 from participaciones
     where torneo_id = p_torneo_id and jugador_id = p_jugador1_id;
    select puntos into v_puntos2 from participaciones
     where torneo_id = p_torneo_id and jugador_id = p_jugador2_id;

    return jsonb_build_object(
        'partida_id', v_partida,
        'puntos_jugador1', v_puntos1,
        'puntos_jugador2', v_puntos2
    );
end;
$$;

grant execute on function registrar_resultado(bigint, bigint, bigint, text) to anon;
