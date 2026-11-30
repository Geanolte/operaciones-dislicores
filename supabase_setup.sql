-- Operaciones Dislicores · REFERENCIA del estado de seguridad aplicado en Supabase (proyecto de Semáforos).
-- No es un instalador: describe lo que ya está aplicado. Los nombres de tablas y columnas se infieren del uso de la app.
-- ESTADO: la base aún NO exige ingreso real (el visitante anónimo lee y edita). Ver README, sección Seguridad.

-- Tabla única de documentos: una fila por documento, agrupada por "coleccion" (maestro, matrices/<C.O.>/lineas, ofertas, ops_tareas, ...).
-- create table if not exists public.documentos (coleccion text not null, id text not null, datos jsonb not null default '{}'::jsonb, actualizado timestamptz not null default now(), primary key (coleccion, id));
alter table public.documentos enable row level security;

-- Políticas para el visitante anónimo (la app usa la clave publicable).
-- leer / insertar / actualizar: abiertas por ahora.
-- borrar: cerrado para la BASE (maestro, ofertas, ofertas_cat, poblaciones, usuarios, vehiculos, config y matrices/*); abierto para lo operativo.
-- alter policy prueba_leer       on public.documentos using (true);
-- alter policy prueba_insertar   on public.documentos with check (true);
-- alter policy prueba_actualizar on public.documentos using (true) with check (true);
alter policy prueba_borrar on public.documentos using (
  coleccion not in ('maestro','ofertas','ofertas_cat','poblaciones','usuarios','vehiculos','config')
  and coleccion not like 'matrices/%'
);

-- Claves de usuario: tabla cifrada, sin políticas (no accesible por la API). Solo se usa a través de funciones SECURITY DEFINER.
-- credenciales (usuario text primary key, hash text, es_super boolean)
-- Bloqueo de intentos: 5 fallos seguidos bloquean 15 minutos a ese usuario; tabla sin políticas (no accesible por la API).
create table if not exists public.intentos_clave (
  usuario text primary key,
  fallos integer not null default 0,
  ultimo timestamptz not null default now(),
  bloqueado_hasta timestamptz
);
alter table public.intentos_clave enable row level security;

create or replace function public.verificar_clave(p_usuario text, p_clave text) returns boolean
language plpgsql security definer set search_path to 'public','extensions' as $fn$
declare u text := lower(p_usuario); ok boolean; b timestamptz;
begin
  if u is null then return false; end if;
  select bloqueado_hasta into b from public.intentos_clave where usuario = u;
  if b is not null and b > now() then return false; end if;
  ok := exists(select 1 from public.credenciales where usuario = u and hash = crypt(p_clave, hash));
  if ok then delete from public.intentos_clave where usuario = u; return true; end if;
  insert into public.intentos_clave(usuario, fallos, ultimo) values (u, 1, now())
    on conflict (usuario) do update set
      fallos = case when public.intentos_clave.ultimo < now() - interval '15 minutes' then 1 else public.intentos_clave.fallos + 1 end,
      ultimo = now();
  update public.intentos_clave set bloqueado_hasta = case when fallos >= 5 then now() + interval '15 minutes' else null end where usuario = u;
  return false;
end $fn$;

create or replace function public.restablecer_clave(p_super text, p_clave text, p_objetivo text) returns boolean
language plpgsql security definer set search_path to 'public','extensions' as $fn$
begin
  if not public.verificar_clave(p_super, p_clave) then return false; end if;
  if not exists(select 1 from public.credenciales where usuario = lower(p_super) and es_super) then return false; end if;
  if exists(select 1 from public.credenciales where usuario = lower(p_objetivo) and es_super) then return false; end if;
  delete from public.credenciales where usuario = lower(p_objetivo);
  return true;
end $fn$;

-- Para desbloquear a un usuario antes de los 15 minutos (como administrador, en el editor SQL):
--   delete from public.intentos_clave where usuario = '<id del usuario en minúsculas>';