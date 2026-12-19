-- Hane: Supabase veritabanı kurulumu
-- Supabase panelinde: SQL Editor > New query > bu dosyanın tamamını yapıştır > Run.
-- Tekrar çalıştırmak zarar vermez (var olanlar atlanır / güncellenir).

create extension if not exists pgcrypto;

-- Haneler
create table if not exists public.households (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  invite_code text unique not null default upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 6)),
  created_by uuid references auth.users on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);

-- Hane üyeleri
create table if not exists public.members (
  household_id uuid not null references public.households on delete cascade,
  user_id uuid not null references auth.users on delete cascade,
  display_name text,
  role text not null default 'uye',
  joined_at timestamptz not null default now(),
  primary key (household_id, user_id)
);

-- Kayıtlar (harcama, kart, kredi, bordro, ayarlar...) - uygulamadaki JSON kayıtlarının aynısı
create table if not exists public.items (
  household_id uuid not null references public.households on delete cascade,
  id text not null,
  data jsonb not null default '{}'::jsonb,
  deleted boolean not null default false,
  updated_at timestamptz not null default clock_timestamp(),
  updated_by uuid default auth.uid(),
  primary key (household_id, id)
);
create index if not exists items_household_updated on public.items (household_id, updated_at);

create or replace function public.items_touch() returns trigger
language plpgsql as $$
begin
  new.updated_at := clock_timestamp();
  new.updated_by := auth.uid();
  return new;
end $$;

drop trigger if exists items_touch on public.items;
create trigger items_touch before insert or update on public.items
  for each row execute function public.items_touch();

-- Kullanıcı bu hanenin üyesi mi?
create or replace function public.is_member(h uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.members where household_id = h and user_id = auth.uid());
$$;

-- Satır düzeyi güvenlik: herkes yalnızca kendi hanesini görür
alter table public.households enable row level security;
alter table public.members enable row level security;
alter table public.items enable row level security;

drop policy if exists households_select on public.households;
create policy households_select on public.households for select to authenticated using (public.is_member(id));
drop policy if exists households_update on public.households;
create policy households_update on public.households for update to authenticated using (public.is_member(id)) with check (public.is_member(id));

drop policy if exists members_select on public.members;
create policy members_select on public.members for select to authenticated using (public.is_member(household_id));
drop policy if exists members_leave on public.members;
create policy members_leave on public.members for delete to authenticated using (user_id = auth.uid());
drop policy if exists members_rename on public.members;
create policy members_rename on public.members for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

drop policy if exists items_select on public.items;
create policy items_select on public.items for select to authenticated using (public.is_member(household_id));
drop policy if exists items_insert on public.items;
create policy items_insert on public.items for insert to authenticated with check (public.is_member(household_id));
drop policy if exists items_update on public.items;
create policy items_update on public.items for update to authenticated using (public.is_member(household_id)) with check (public.is_member(household_id));

-- Hane oluştur (oluşturan kişi kurucu üye olur)
create or replace function public.create_household(p_name text, p_display text) returns json
language plpgsql security definer set search_path = public as $$
declare h public.households;
begin
  if auth.uid() is null then raise exception 'Giriş yapılmamış'; end if;
  insert into public.households (name, created_by) values (coalesce(nullif(trim(p_name), ''), 'Hanem'), auth.uid()) returning * into h;
  insert into public.members (household_id, user_id, display_name, role) values (h.id, auth.uid(), p_display, 'kurucu');
  return json_build_object('id', h.id, 'name', h.name, 'invite_code', h.invite_code);
end $$;

-- Davet koduyla haneye katıl
create or replace function public.join_household(p_code text, p_display text) returns json
language plpgsql security definer set search_path = public as $$
declare h public.households;
begin
  if auth.uid() is null then raise exception 'Giriş yapılmamış'; end if;
  select * into h from public.households where invite_code = upper(trim(p_code));
  if h.id is null then raise exception 'Davet kodu bulunamadı'; end if;
  insert into public.members (household_id, user_id, display_name) values (h.id, auth.uid(), p_display)
    on conflict (household_id, user_id) do update set display_name = excluded.display_name;
  return json_build_object('id', h.id, 'name', h.name, 'invite_code', h.invite_code);
end $$;

-- Davet kodunu yenile (eski kod geçersiz olur)
create or replace function public.new_invite_code(p_household uuid) returns text
language plpgsql security definer set search_path = public as $$
declare c text;
begin
  if not public.is_member(p_household) then raise exception 'Bu hanenin üyesi değilsin'; end if;
  c := upper(substr(encode(gen_random_bytes(6), 'hex'), 1, 6));
  update public.households set invite_code = c where id = p_household;
  return c;
end $$;

revoke all on function public.create_household(text, text) from public, anon;
revoke all on function public.join_household(text, text) from public, anon;
revoke all on function public.new_invite_code(uuid) from public, anon;
grant execute on function public.create_household(text, text) to authenticated;
grant execute on function public.join_household(text, text) to authenticated;
grant execute on function public.new_invite_code(uuid) to authenticated;
grant select, insert, update on public.items to authenticated;
grant select, update on public.households to authenticated;
grant select, update, delete on public.members to authenticated;
