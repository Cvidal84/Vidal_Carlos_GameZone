-- =====================================================================
-- GameZone · policies.sql
-- Seguridad a nivel de fila (RLS).
-- La app de consola Dart entra con la clave "anon" (sin login), así que
-- las políticas se dan al rol anon. Es una práctica: en un sistema real
-- habría usuarios autenticados y políticas más estrictas.
-- Ejecutar DESPUÉS de schema.sql. Se puede repetir sin problema.
-- =====================================================================

alter table jugadores       enable row level security;
alter table torneos         enable row level security;
alter table participaciones enable row level security;
alter table partidas        enable row level security;

drop policy if exists jugadores_select on jugadores;
drop policy if exists jugadores_insert on jugadores;
drop policy if exists jugadores_update on jugadores;
drop policy if exists jugadores_delete on jugadores;
drop policy if exists torneos_select   on torneos;
drop policy if exists torneos_insert   on torneos;
drop policy if exists torneos_update   on torneos;
drop policy if exists part_select      on participaciones;
drop policy if exists part_insert      on participaciones;
drop policy if exists part_delete      on participaciones;
drop policy if exists partidas_select  on partidas;

-- JUGADORES: CRUD completo (RF1-RF5). El borrado lo frena la FK (RN8).
create policy jugadores_select on jugadores for select to anon using (true);
create policy jugadores_insert on jugadores for insert to anon with check (true);
create policy jugadores_update on jugadores for update to anon using (true) with check (true);
create policy jugadores_delete on jugadores for delete to anon using (true);

-- TORNEOS: se pueden ver, crear y cambiar de estado. No se borran desde la app.
create policy torneos_select on torneos for select to anon using (true);
create policy torneos_insert on torneos for insert to anon with check (true);
create policy torneos_update on torneos for update to anon using (true) with check (true);

-- PARTICIPACIONES: ver, inscribir y dar de baja. NO se modifican a mano:
-- los puntos solo cambian a través de la función registrar_resultado (RN7).
create policy part_select on participaciones for select to anon using (true);
create policy part_insert on participaciones for insert to anon with check (true);
create policy part_delete on participaciones for delete to anon using (true);

-- PARTIDAS: solo lectura. Se crean únicamente con registrar_resultado (RN6).
create policy partidas_select on partidas for select to anon using (true);
