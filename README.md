# EasyGo Rentals

Sri Lankan vehicle-rental marketplace connecting customers with independent vehicle owners.

## Stack
- Next.js App Router + TypeScript
- Supabase Auth, PostgreSQL, Storage (project access to be configured)
- Google Maps Platform for maps and location selection
- PostGIS for nearby vehicle discovery

## Getting started
1. Install Node.js 20.9+.
2. Run `npm install`.
3. Copy `.env.example` to `.env.local` and add the Supabase project URL and publishable key.
4. Run `npm run dev`.

## Product rules
- Vehicles: cars, vans, buses, SUVs / jeeps.
- Rental modes: self-drive and with-driver.
- Handover: customer pickup or owner delivery.
- Booking: instant booking (when enabled) or owner approval.
- Payment: online gateway or cash.
- Platform commission: 15% of rental price; refundable security deposits are tracked separately.
- Public map pins use approximate locations. Exact pickup details are shared only after confirmation.

Never commit service-role keys, payment secrets, or private customer/vehicle documents.
