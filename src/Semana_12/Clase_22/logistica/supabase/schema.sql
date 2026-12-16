-- Esquema de base de datos para la app de logística (traslado de vehículos).
-- Script idempotente para ejecutar en Supabase SQL Editor.

create extension if not exists pgcrypto;

-- 1. Eventos de frenazo
create table if not exists public.braking_events (
  id uuid primary key default gen_random_uuid(),
  trip_id text not null default 'traslado-001',
  magnitude double precision not null,
  latitude double precision not null,
  longitude double precision not null,
  source text not null check (source in ('real', 'simulated')),
  is_dangerous_alert boolean not null default false,
  notified_supervisor boolean not null default false,
  created_at timestamptz not null default now()
);

create index if not exists idx_braking_events_trip_created
  on public.braking_events (trip_id, created_at desc);

-- 2. Posiciones del vehículo
create table if not exists public.vehicle_positions (
  id uuid primary key default gen_random_uuid(),
  trip_id text not null default 'traslado-001',
  latitude double precision not null,
  longitude double precision not null,
  recorded_at timestamptz not null default now()
);

create index if not exists idx_vehicle_positions_trip_recorded
  on public.vehicle_positions (trip_id, recorded_at desc);

-- 3. Mensajes de chat entre conductor, supervisor y sistema
create table if not exists public.chat_messages (
  id uuid primary key default gen_random_uuid(),
  trip_id text not null default 'traslado-001',
  sender_role text not null check (sender_role in ('driver', 'supervisor', 'system')),
  content text not null,
  created_at timestamptz not null default now()
);

alter table public.chat_messages
  drop constraint if exists chat_messages_sender_role_check;
alter table public.chat_messages
  add constraint chat_messages_sender_role_check
  check (sender_role in ('driver', 'supervisor', 'system'));

create index if not exists idx_chat_messages_trip_created
  on public.chat_messages (trip_id, created_at desc);

-- 4. Acceso directo sin Supabase Auth (clave publishable)
alter table public.braking_events disable row level security;
alter table public.vehicle_positions disable row level security;
alter table public.chat_messages disable row level security;

grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on table public.braking_events to anon, authenticated;
grant select, insert, update, delete on table public.vehicle_positions to anon, authenticated;
grant select, insert, update, delete on table public.chat_messages to anon, authenticated;

-- 5. Semilla inicial de posición (patio de concesionaria en Quito)
insert into public.vehicle_positions (trip_id, latitude, longitude)
select 'traslado-001', -0.1807, -78.4852
where not exists (
  select 1 from public.vehicle_positions where trip_id = 'traslado-001'
);

-- 6. Publicación de Realtime
do $$
declare
  t text;
begin
  foreach t in array array['braking_events', 'vehicle_positions', 'chat_messages'] loop
    begin
      execute format('alter publication supabase_realtime add table public.%I', t);
    exception when duplicate_object then
      null;
    end;
  end loop;
end $$;
