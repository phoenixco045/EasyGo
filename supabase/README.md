# EasyGo Rentals

Next.js 15 + TypeScript marketplace for third-party vehicle rentals in Sri Lanka.

## Supabase project
- Project ref: `wuxwxlqayralbcihfcxu`
- URL: `https://wuxwxlqayralbcihfcxu.supabase.co`
- The project already contains Sellmark Engineering data. EasyGo uses isolated `easygo_*` tables and dedicated storage buckets. Do not drop or rename the existing Sellmark tables.

## Current EasyGo schema
Applied Supabase migrations:
- `easygo_marketplace_foundation`
- `easygo_security_and_owner_verification`
- `easygo_booking_status_workflow`
- `easygo_admin_vehicle_moderation`
- `easygo_admin_rls_and_nearby_search`
- `easygo_instant_booking_and_payment_guard`
- `easygo_security_function_permissions_and_indexes`
- `easygo_booking_payment_ledger`
- `easygo_admin_role_read_policy`
- `easygo_admin_rls_helper`

Core tables: `easygo_profiles`, `easygo_user_roles`, `easygo_vehicles`, `easygo_vehicle_images`, `easygo_vehicle_unavailability`, `easygo_bookings`, `easygo_payments`, `easygo_reviews`, `easygo_owner_verifications`.

## Environment
Set these in Vercel and local `.env.local`:
```env
NEXT_PUBLIC_SUPABASE_URL=https://wuxwxlqayralbcihfcxu.supabase.co
NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY=YOUR_SUPABASE_PUBLISHABLE_KEY
```
Only the publishable key belongs in browser code. Never expose the service-role key.

## Roles
Public signup supports customer and owner roles. Admin is never self-assignable. After the intended admin has signed up, provision the admin role in Supabase SQL Editor with:
```sql
insert into public.easygo_user_roles(user_id, role)
select id, 'admin' from auth.users where email = 'YOUR_ADMIN_EMAIL'
on conflict do nothing;
```

## Current implementation
- Live approved vehicle catalogue and category/location filters
- Email/password sign-up and login
- Customer and owner dashboards
- Owner vehicle submission and photo uploads
- Vehicle detail and booking requests
- Booking acceptance, rejection, cancellation and trip status actions
- Admin vehicle approval controls
- Nearby vehicle search using browser geolocation and PostGIS
- 15% commission calculation on rental subtotal only
- Private owner document storage bucket

Online payment gateway credentials and provider configuration are still required before online payments can be enabled. Cash booking is currently available.
