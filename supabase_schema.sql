-- ==========================================
-- FIXIT SUPABASE SCHEMA + ADMIN CMS + RLS
-- ==========================================

create table if not exists public.profiles (
  id uuid references auth.users on delete cascade primary key,
  full_name text not null,
  phone text,
  default_address text,
  role text not null default 'customer' check (role in ('customer', 'admin')),
  created_at timestamptz default now()
);

alter table public.profiles
add column if not exists role text not null default 'customer';

create table if not exists public.device_categories (
  id uuid default gen_random_uuid() primary key,
  name text not null unique,
  subtitle text not null,
  icon_key text not null,
  common_issues jsonb not null default '[]'::jsonb,
  sort_order int default 0
);

create table if not exists public.technicians (
  id uuid default gen_random_uuid() primary key,
  name text not null,
  initials text not null,
  rating numeric(2,1) default 5.0,
  completed_jobs int default 0,
  base_visit_fee int not null,
  is_recommended boolean default false,
  is_active boolean default true,
  created_at timestamptz default now()
);

create table if not exists public.app_settings (
  id text primary key,
  banner_tag text not null default 'LAYANAN SERVIS ELEKTRONIK',
  banner_title text not null default 'Perbaiki lebih mudah.
Teknisi datang ke rumah.',
  updated_at timestamptz default now()
);

create sequence if not exists public.booking_code_seq start 128;

create table if not exists public.bookings (
  id uuid default gen_random_uuid() primary key,
  order_code text unique,
  user_id uuid references public.profiles(id) on delete cascade not null,
  category_id uuid references public.device_categories(id) not null,
  technician_id uuid references public.technicians(id) not null,
  issue_type text not null,
  issue_notes text,
  photo_url text,
  scheduled_date date not null,
  time_slot text not null,
  service_address text not null,
  status text not null default 'confirmed',
  inspection_findings text,
  service_fee int default 0,
  material_fee int default 0,
  total_estimate int generated always as (coalesce(service_fee, 0) + coalesce(material_fee, 0)) stored,
  estimate_approved boolean default false,
  payment_method text default 'Tunai setelah servis',
  payment_confirmed_at timestamptz,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

create table if not exists public.booking_status_logs (
  id uuid default gen_random_uuid() primary key,
  booking_id uuid references public.bookings(id) on delete cascade not null,
  step_key text not null,
  title text not null,
  description text,
  created_at timestamptz default now()
);

create table if not exists public.reviews (
  id uuid default gen_random_uuid() primary key,
  booking_id uuid references public.bookings(id) on delete cascade unique not null,
  user_id uuid references public.profiles(id) on delete cascade not null,
  technician_id uuid references public.technicians(id) on delete cascade not null,
  rating int not null check (rating between 1 and 5),
  comment text,
  created_at timestamptz default now()
);

-- Fungsi helper cek admin
create or replace function public.is_admin()
returns boolean
language sql
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

-- Trigger auto-profile
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'Pengguna'),
    new.raw_user_meta_data->>'phone'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- Trigger auto order_code
create or replace function public.generate_booking_order_code()
returns trigger
language plpgsql
as $$
begin
  if new.order_code is null then
    new.order_code := 'FX-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('public.booking_code_seq')::text, 5, '0');
  end if;
  return new;
end;
$$;

drop trigger if exists set_booking_order_code on public.bookings;
create trigger set_booking_order_code
  before insert on public.bookings
  for each row execute procedure public.generate_booking_order_code();

-- Trigger auto log status awal
create or replace function public.log_initial_booking_status()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.booking_status_logs (booking_id, step_key, title, description)
  values (new.id, 'confirmed', 'Pesanan dikonfirmasi', 'Permintaan servis berhasil diterima.');
  return new;
end;
$$;

drop trigger if exists on_booking_created on public.bookings;
create trigger on_booking_created
  after insert on public.bookings
  for each row execute procedure public.log_initial_booking_status();

-- Sinkronisasi user lama ke profiles
insert into public.profiles (id, full_name, phone)
select id, coalesce(raw_user_meta_data->>'full_name', 'Pengguna'), raw_user_meta_data->>'phone'
from auth.users
on conflict (id) do nothing;

-- RLS
alter table public.profiles enable row level security;
alter table public.device_categories enable row level security;
alter table public.technicians enable row level security;
alter table public.app_settings enable row level security;
alter table public.bookings enable row level security;
alter table public.booking_status_logs enable row level security;
alter table public.reviews enable row level security;

-- Policies Profiles
drop policy if exists "Users can view own profile" on public.profiles;
create policy "Users can view own profile" on public.profiles for select using (auth.uid() = id);
drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile" on public.profiles for update using (auth.uid() = id);
drop policy if exists "Admin can view all profiles" on public.profiles;
create policy "Admin can view all profiles" on public.profiles for select using (public.is_admin());

-- Policies Categories (Public read, Admin full CRUD)
drop policy if exists "Public read categories" on public.device_categories;
create policy "Public read categories" on public.device_categories for select using (true);
drop policy if exists "Admin manage categories" on public.device_categories;
create policy "Admin manage categories" on public.device_categories for all using (public.is_admin()) with check (public.is_admin());

-- Policies Technicians (Public read, Admin full CRUD)
drop policy if exists "Public read technicians" on public.technicians;
create policy "Public read technicians" on public.technicians for select using (true);
drop policy if exists "Admin manage technicians" on public.technicians;
create policy "Admin manage technicians" on public.technicians for all using (public.is_admin()) with check (public.is_admin());

-- Policies App Settings (Public read, Admin full CRUD)
drop policy if exists "Public read app settings" on public.app_settings;
create policy "Public read app settings" on public.app_settings for select using (true);
drop policy if exists "Admin manage app settings" on public.app_settings;
create policy "Admin manage app settings" on public.app_settings for all using (public.is_admin()) with check (public.is_admin());

-- Policies Bookings
drop policy if exists "Users can view own bookings" on public.bookings;
create policy "Users can view own bookings" on public.bookings for select using (auth.uid() = user_id);
drop policy if exists "Users can create own bookings" on public.bookings;
create policy "Users can create own bookings" on public.bookings for insert with check (auth.uid() = user_id);
drop policy if exists "Users can update own bookings" on public.bookings;
create policy "Users can update own bookings" on public.bookings for update using (auth.uid() = user_id);
drop policy if exists "Admin can manage all bookings" on public.bookings;
create policy "Admin can manage all bookings" on public.bookings for all using (public.is_admin()) with check (public.is_admin());

-- Policies Logs
drop policy if exists "Users can view own booking logs" on public.booking_status_logs;
create policy "Users can view own booking logs" on public.booking_status_logs for select using (
  exists (select 1 from public.bookings where bookings.id = booking_status_logs.booking_id and bookings.user_id = auth.uid())
);
drop policy if exists "Admin can manage all booking logs" on public.booking_status_logs;
create policy "Admin can manage all booking logs" on public.booking_status_logs for all using (public.is_admin()) with check (public.is_admin());

-- Policies Reviews
drop policy if exists "Public read reviews" on public.reviews;
create policy "Public read reviews" on public.reviews for select using (true);
drop policy if exists "Users can insert own reviews" on public.reviews;
create policy "Users can insert own reviews" on public.reviews for insert with check (auth.uid() = user_id);

-- Grant permissions + reload cache
grant usage on schema public to anon, authenticated;
grant all on all tables in schema public to anon, authenticated;
grant all on all sequences in schema public to anon, authenticated;

-- Seed Data
insert into public.app_settings (id, banner_tag, banner_title) values
  ('home_banner', 'LAYANAN SERVIS ELEKTRONIK', E'Perbaiki lebih mudah.
Teknisi datang ke rumah.')
on conflict (id) do nothing;

insert into public.device_categories (name, subtitle, icon_key, common_issues, sort_order) values
  ('AC', 'Pendingin ruangan', 'ac', '["AC tidak dingin", "AC bocor / menetes", "AC tidak menyala", "Berbunyi tidak normal"]', 1),
  ('Kulkas', 'Lemari pendingin', 'fridge', '["Kulkas tidak dingin", "Freezer tidak membeku", "Pintu tidak rapat", "Berbunyi keras"]', 2),
  ('Mesin cuci', 'Washer & dryer', 'washer', '["Tidak mau berputar", "Air tidak keluar", "Pengering bermasalah", "Mesin mati total"]', 3),
  ('Televisi', 'TV dan layar', 'tv', '["Layar gelap / bergaris", "Tidak ada suara", "Tidak bisa menyala", "Port HDMI rusak"]', 4),
  ('Lainnya', 'Elektronik lainnya', 'other', '["Mati total", "Korsleting / bau hangus", "Komponen rusak", "Perawatan rutin"]', 5)
on conflict (name) do nothing;

insert into public.technicians (name, initials, rating, completed_jobs, base_visit_fee, is_recommended)
select 'Andi Repair', 'AR', 4.9, 120, 75000, true
where not exists (select 1 from public.technicians where name = 'Andi Repair');

insert into public.technicians (name, initials, rating, completed_jobs, base_visit_fee, is_recommended)
select 'Budi Service', 'BS', 4.8, 95, 65000, false
where not exists (select 1 from public.technicians where name = 'Budi Service');

insert into public.technicians (name, initials, rating, completed_jobs, base_visit_fee, is_recommended)
select 'Citra Teknik', 'CT', 4.7, 80, 70000, false
where not exists (select 1 from public.technicians where name = 'Citra Teknik');

-- Storage bucket
insert into storage.buckets (id, name, public)
values ('damage-photos', 'damage-photos', true)
on conflict (id) do nothing;

notify pgrst, 'reload schema';
