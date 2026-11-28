-- EasyGo Rentals: initial marketplace schema
-- Apply only to the dedicated EasyGo Supabase project after access is verified.
create extension if not exists pgcrypto;
create extension if not exists postgis with schema extensions;

create type public.app_role as enum ('customer', 'owner', 'admin');
create type public.vehicle_category as enum ('car', 'suv_jeep', 'van', 'bus');
create type public.driving_option as enum ('self_drive', 'with_driver', 'both');
create type public.booking_status as enum ('pending_owner', 'payment_pending', 'confirmed', 'ongoing', 'completed', 'rejected', 'cancelled', 'disputed');
create type public.payment_method as enum ('online', 'cash');
create type public.payment_status as enum ('pending', 'paid', 'failed', 'refunded', 'partially_refunded');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  avatar_path text,
  preferred_language text not null default 'en' check (preferred_language in ('en','si')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.app_role not null,
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);
create table public.owner_verifications (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  document_type text not null check (document_type in ('identity','address','driving_license','business')),
  storage_path text not null,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.vehicles (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete restrict,
  category public.vehicle_category not null,
  make text not null,
  model text not null,
  year smallint check (year between 1950 and 2100),
  registration_number text,
  seats smallint not null check (seats between 1 and 100),
  transmission text check (transmission in ('automatic','manual')),
  fuel_type text,
  driving_option public.driving_option not null default 'both',
  daily_rate numeric(12,2) not null check (daily_rate > 0),
  with_driver_daily_rate numeric(12,2) check (with_driver_daily_rate is null or with_driver_daily_rate > 0),
  instant_booking boolean not null default false,
  delivery_available boolean not null default false,
  delivery_fee numeric(12,2) not null default 0 check (delivery_fee >= 0),
  public_location extensions.geography(point,4326),
  location_label text,
  description text,
  approval_status text not null default 'pending' check (approval_status in ('pending','approved','rejected','suspended')),
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index vehicles_location_gix on public.vehicles using gist(public_location);
create index vehicles_search_idx on public.vehicles(category, approval_status, is_active, daily_rate);
create table public.vehicle_images (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  storage_path text not null,
  sort_order smallint not null default 0,
  created_at timestamptz not null default now(),
  unique(vehicle_id, storage_path)
);
create table public.vehicle_unavailability (
  id uuid primary key default gen_random_uuid(),
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  reason text,
  check (ends_at > starts_at)
);
create index vehicle_unavailability_range_idx on public.vehicle_unavailability(vehicle_id, starts_at, ends_at);
create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  booking_code text unique not null default upper(substr(encode(gen_random_bytes(8),'hex'),1,10)),
  vehicle_id uuid not null references public.vehicles(id) on delete restrict,
  customer_id uuid not null references auth.users(id) on delete restrict,
  owner_id uuid not null references auth.users(id) on delete restrict,
  driving_option text not null check (driving_option in ('self_drive','with_driver')),
  handover_option text not null check (handover_option in ('customer_pickup','owner_delivery')),
  pickup_at timestamptz not null,
  return_at timestamptz not null,
  pickup_location_label text,
  rental_subtotal numeric(12,2) not null check (rental_subtotal > 0),
  delivery_fee numeric(12,2) not null default 0 check (delivery_fee >= 0),
  refundable_deposit numeric(12,2) not null default 0 check (refundable_deposit >= 0),
  commission_rate numeric(5,4) not null default 0.15 check (commission_rate between 0 and 1),
  commission_amount numeric(12,2) generated always as (round(rental_subtotal * commission_rate, 2)) stored,
  total_amount numeric(12,2) generated always as (rental_subtotal + delivery_fee + refundable_deposit) stored,
  status public.booking_status not null default 'pending_owner',
  payment_method public.payment_method,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (return_at > pickup_at),
  check (customer_id <> owner_id)
);
create index bookings_customer_idx on public.bookings(customer_id, created_at desc);
create index bookings_owner_idx on public.bookings(owner_id, created_at desc);
create index bookings_vehicle_dates_idx on public.bookings(vehicle_id, pickup_at, return_at);
create table public.payments (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null references public.bookings(id) on delete restrict,
  amount numeric(12,2) not null check (amount > 0),
  method public.payment_method not null,
  status public.payment_status not null default 'pending',
  gateway_name text,
  gateway_reference text,
  paid_at timestamptz,
  created_at timestamptz not null default now()
);
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings(id) on delete cascade,
  reviewer_id uuid not null references auth.users(id) on delete cascade,
  vehicle_id uuid not null references public.vehicles(id) on delete cascade,
  rating smallint not null check (rating between 1 and 5),
  comment text,
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, full_name) values (new.id, nullif(new.raw_user_meta_data->>'full_name','')) on conflict (id) do nothing;
  insert into public.user_roles(user_id, role) values (new.id, case when new.raw_user_meta_data->>'requested_role' = 'owner' then 'owner'::public.app_role else 'customer'::public.app_role end) on conflict do nothing;
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create or replace function public.find_nearby_vehicles(lat double precision, lng double precision, radius_m integer default 25000)
returns table(vehicle_id uuid, distance_m double precision)
language sql stable security invoker set search_path = '' as $$
  select v.id, extensions.st_distance(v.public_location, extensions.st_setsrid(extensions.st_makepoint(lng,lat),4326)::extensions.geography) as distance_m
  from public.vehicles v
  where v.is_active and v.approval_status='approved' and v.public_location is not null
    and extensions.st_dwithin(v.public_location, extensions.st_setsrid(extensions.st_makepoint(lng,lat),4326)::extensions.geography, greatest(1000, least(radius_m,100000)))
  order by v.public_location <-> extensions.st_setsrid(extensions.st_makepoint(lng,lat),4326)::extensions.geography;
$$;

alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.owner_verifications enable row level security;
alter table public.vehicles enable row level security;
alter table public.vehicle_images enable row level security;
alter table public.vehicle_unavailability enable row level security;
alter table public.bookings enable row level security;
alter table public.payments enable row level security;
alter table public.reviews enable row level security;

create policy "Profiles are visible to their owner" on public.profiles for select to authenticated using (id = (select auth.uid()));
create policy "Users update own profile" on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "Users can view own roles" on public.user_roles for select to authenticated using (user_id = (select auth.uid()));
create policy "Owners manage own verification files" on public.owner_verifications for select to authenticated using (owner_id = (select auth.uid()));
create policy "Owners submit verification files" on public.owner_verifications for insert to authenticated with check (owner_id = (select auth.uid()));
create policy "Approved vehicles are public" on public.vehicles for select to anon, authenticated using (approval_status='approved' and is_active or owner_id=(select auth.uid()));
create policy "Owners create vehicles" on public.vehicles for insert to authenticated with check (owner_id=(select auth.uid()));
create or replace function public.guard_vehicle_owner_updates() returns trigger language plpgsql security invoker set search_path = '' as $fn$
begin
  if (select auth.uid()) is not null and old.owner_id = (select auth.uid()) then
    if new.owner_id is distinct from old.owner_id or new.approval_status is distinct from old.approval_status then
      raise exception 'Vehicle ownership and approval status can only be changed by platform administration';
    end if;
  end if;
  return new;
end; $fn$;
create trigger guard_vehicle_owner_updates before update on public.vehicles for each row execute function public.guard_vehicle_owner_updates();
create policy "Owners update own vehicle details" on public.vehicles for update to authenticated using (owner_id=(select auth.uid())) with check (owner_id=(select auth.uid()));
create policy "Owners delete own pending vehicles" on public.vehicles for delete to authenticated using (owner_id=(select auth.uid()) and approval_status='pending');
create policy "Vehicle images visible for public listings or owner" on public.vehicle_images for select to anon, authenticated using (exists(select 1 from public.vehicles v where v.id=vehicle_id and ((v.approval_status='approved' and v.is_active) or v.owner_id=(select auth.uid()))));
create policy "Owners manage images for own vehicles" on public.vehicle_images for all to authenticated using (exists(select 1 from public.vehicles v where v.id=vehicle_id and v.owner_id=(select auth.uid()))) with check (exists(select 1 from public.vehicles v where v.id=vehicle_id and v.owner_id=(select auth.uid())));
create policy "Vehicle availability visible to all" on public.vehicle_unavailability for select to anon, authenticated using (exists(select 1 from public.vehicles v where v.id=vehicle_id and ((v.approval_status='approved' and v.is_active) or v.owner_id=(select auth.uid()))));
create policy "Owners manage own vehicle availability" on public.vehicle_unavailability for all to authenticated using (exists(select 1 from public.vehicles v where v.id=vehicle_id and v.owner_id=(select auth.uid()))) with check (exists(select 1 from public.vehicles v where v.id=vehicle_id and v.owner_id=(select auth.uid())));
create or replace function public.request_vehicle_booking(
  p_vehicle_id uuid, p_pickup_at timestamptz, p_return_at timestamptz,
  p_driving_option text, p_handover_option text, p_payment_method public.payment_method,
  p_refundable_deposit numeric default 0
) returns uuid language plpgsql security invoker set search_path = '' as $fn$
declare v public.vehicles%rowtype; booking_id uuid; days_count integer; base_rate numeric(12,2); rental numeric(12,2); delivery numeric(12,2);
begin
  if (select auth.uid()) is null then raise exception 'Authentication required'; end if;
  if p_return_at <= p_pickup_at or p_pickup_at <= now() then raise exception 'Invalid booking dates'; end if;
  if p_driving_option not in ('self_drive','with_driver') or p_handover_option not in ('customer_pickup','owner_delivery') then raise exception 'Invalid booking option'; end if;
  select * into v from public.vehicles where id=p_vehicle_id and approval_status='approved' and is_active for update;
  if not found then raise exception 'Vehicle is not available'; end if;
  if v.owner_id=(select auth.uid()) then raise exception 'You cannot book your own vehicle'; end if;
  if v.driving_option::text not in (p_driving_option,'both') then raise exception 'Selected driving option is not offered'; end if;
  if p_handover_option='owner_delivery' and not v.delivery_available then raise exception 'Delivery is not offered'; end if;
  if exists(select 1 from public.vehicle_unavailability u where u.vehicle_id=v.id and u.starts_at < p_return_at and u.ends_at > p_pickup_at) then raise exception 'Vehicle is unavailable for these dates'; end if;
  if exists(select 1 from public.bookings b where b.vehicle_id=v.id and b.status in ('pending_owner','payment_pending','confirmed','ongoing') and b.pickup_at < p_return_at and b.return_at > p_pickup_at) then raise exception 'Vehicle has an overlapping booking'; end if;
  days_count := greatest(1,ceil(extract(epoch from (p_return_at-p_pickup_at))/86400)::integer);
  base_rate := case when p_driving_option='with_driver' and v.with_driver_daily_rate is not null then v.with_driver_daily_rate else v.daily_rate end;
  if p_driving_option='with_driver' and v.with_driver_daily_rate is null then raise exception 'Owner has not set a with-driver rate'; end if;
  rental := base_rate*days_count;
  delivery := case when p_handover_option='owner_delivery' then v.delivery_fee else 0 end;
  insert into public.bookings(vehicle_id,customer_id,owner_id,driving_option,handover_option,pickup_at,return_at,rental_subtotal,delivery_fee,refundable_deposit,status,payment_method)
  values(v.id,(select auth.uid()),v.owner_id,p_driving_option,p_handover_option,p_pickup_at,p_return_at,rental,delivery,greatest(0,p_refundable_deposit),'pending_owner',p_payment_method) returning id into booking_id;
  return booking_id;
end; $fn$;
revoke insert, update on public.bookings from authenticated;
grant execute on function public.request_vehicle_booking(uuid,timestamptz,timestamptz,text,text,public.payment_method,numeric) to authenticated;
create policy "Booking parties can view bookings" on public.bookings for select to authenticated using (customer_id=(select auth.uid()) or owner_id=(select auth.uid()));
create policy "Booking parties can view payments" on public.payments for select to authenticated using (exists(select 1 from public.bookings b where b.id=booking_id and (b.customer_id=(select auth.uid()) or b.owner_id=(select auth.uid()))));
create policy "Customers can view reviews" on public.reviews for select to anon, authenticated using (true);
create policy "Customers review own completed bookings" on public.reviews for insert to authenticated with check (reviewer_id=(select auth.uid()) and exists(select 1 from public.bookings b where b.id=booking_id and b.customer_id=(select auth.uid()) and b.vehicle_id=vehicle_id and b.status='completed'));

-- Note: admin operations and payment status changes must be performed through trusted server-side functions.
