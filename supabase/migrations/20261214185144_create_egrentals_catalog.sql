/*
# Create EGRENTALS shared catalog and availability tables

1. New Tables
- `vehicles` stores the public rental catalog: vehicle name, category, daily rate, description, image URL, and whether the listing is active.
- `bookings` stores owner-confirmed rental periods used for availability checks. The website never inserts enquiries here.
- `blocked_dates` stores owner-defined maintenance or unavailable periods used for availability checks.

2. Columns
- `vehicles.id` is a stable UUID identifier.
- `vehicles.category` is `bike` or `scooty`.
- `vehicles.daily_rate` is the displayed rental rate in INR per pickup-inclusive, return-exclusive day.
- `bookings.status` is used so only `confirmed` rows affect availability.
- `blocked_dates.start_date` and `blocked_dates.end_date` are date-only, return-exclusive boundaries.

3. Security
- Row level security is enabled on every table.
- Public visitors can read active vehicles and public availability inputs through the anon key.
- Insert, update, and delete policies are explicitly denied for public roles; owner maintenance happens outside this customer-facing website.
- Grants expose SELECT only to anon and authenticated roles.

4. Important notes
- No customer accounts, customer identity, enquiry records, payment details, or reservation holds are stored.
- Availability uses pickup-inclusive and return-exclusive overlap logic: existing start < requested return AND existing end > requested pickup.
- Seed rows are replaceable demo catalog content and can be edited by the owner in the database.
*/

CREATE TABLE IF NOT EXISTS public.vehicles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  category text NOT NULL CHECK (category IN ('bike', 'scooty')),
  daily_rate integer NOT NULL CHECK (daily_rate > 0),
  description text NOT NULL,
  image_url text,
  active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.bookings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  vehicle_id uuid NOT NULL REFERENCES public.vehicles(id) ON DELETE CASCADE,
  pickup_date date NOT NULL,
  return_date date NOT NULL,
  status text NOT NULL DEFAULT 'enquiry' CHECK (status IN ('enquiry', 'confirmed', 'cancelled')),
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT bookings_valid_period CHECK (return_date > pickup_date)
);

CREATE TABLE IF NOT EXISTS public.blocked_dates (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  vehicle_id uuid NOT NULL REFERENCES public.vehicles(id) ON DELETE CASCADE,
  start_date date NOT NULL,
  end_date date NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT blocked_dates_valid_period CHECK (end_date > start_date)
);

CREATE INDEX IF NOT EXISTS bookings_vehicle_period_idx ON public.bookings (vehicle_id, pickup_date, return_date);
CREATE INDEX IF NOT EXISTS blocked_dates_vehicle_period_idx ON public.blocked_dates (vehicle_id, start_date, end_date);
CREATE INDEX IF NOT EXISTS vehicles_active_category_idx ON public.vehicles (active, category);

ALTER TABLE public.vehicles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.blocked_dates ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON public.vehicles TO anon, authenticated;
GRANT SELECT ON public.bookings TO anon, authenticated;
GRANT SELECT ON public.blocked_dates TO anon, authenticated;

DROP POLICY IF EXISTS "Public can read active vehicles" ON public.vehicles;
CREATE POLICY "Public can read active vehicles" ON public.vehicles FOR SELECT TO anon, authenticated USING (active = true);
DROP POLICY IF EXISTS "Public cannot insert vehicles" ON public.vehicles;
CREATE POLICY "Public cannot insert vehicles" ON public.vehicles FOR INSERT TO anon, authenticated WITH CHECK (false);
DROP POLICY IF EXISTS "Public cannot update vehicles" ON public.vehicles;
CREATE POLICY "Public cannot update vehicles" ON public.vehicles FOR UPDATE TO anon, authenticated USING (false) WITH CHECK (false);
DROP POLICY IF EXISTS "Public cannot delete vehicles" ON public.vehicles;
CREATE POLICY "Public cannot delete vehicles" ON public.vehicles FOR DELETE TO anon, authenticated USING (false);

DROP POLICY IF EXISTS "Public can read bookings for availability" ON public.bookings;
CREATE POLICY "Public can read bookings for availability" ON public.bookings FOR SELECT TO anon, authenticated USING (status = 'confirmed');
DROP POLICY IF EXISTS "Public cannot insert bookings" ON public.bookings;
CREATE POLICY "Public cannot insert bookings" ON public.bookings FOR INSERT TO anon, authenticated WITH CHECK (false);
DROP POLICY IF EXISTS "Public cannot update bookings" ON public.bookings;
CREATE POLICY "Public cannot update bookings" ON public.bookings FOR UPDATE TO anon, authenticated USING (false) WITH CHECK (false);
DROP POLICY IF EXISTS "Public cannot delete bookings" ON public.bookings;
CREATE POLICY "Public cannot delete bookings" ON public.bookings FOR DELETE TO anon, authenticated USING (false);

DROP POLICY IF EXISTS "Public can read blocked dates for availability" ON public.blocked_dates;
CREATE POLICY "Public can read blocked dates for availability" ON public.blocked_dates FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "Public cannot insert blocked dates" ON public.blocked_dates;
CREATE POLICY "Public cannot insert blocked dates" ON public.blocked_dates FOR INSERT TO anon, authenticated WITH CHECK (false);
DROP POLICY IF EXISTS "Public cannot update blocked dates" ON public.blocked_dates;
CREATE POLICY "Public cannot update blocked dates" ON public.blocked_dates FOR UPDATE TO anon, authenticated USING (false) WITH CHECK (false);
DROP POLICY IF EXISTS "Public cannot delete blocked dates" ON public.blocked_dates;
CREATE POLICY "Public cannot delete blocked dates" ON public.blocked_dates FOR DELETE TO anon, authenticated USING (false);

INSERT INTO public.vehicles (id, name, category, daily_rate, description, image_url, active)
VALUES
  ('e3cabf5b-b9f8-5c28-8782-36b3ccfbefe1', 'Xpulse 200', 'bike', 999, 'A light adventure motorcycle for city streets, weekend trails, and open-road plans.', 'https://www.motofichas.com/images/phocagallery/hero/xpulse-200-pro/10-hero-xpulse-200-pro-2026-estudio-blanco-01.jpg', true),
  ('2d91ada2-cd79-5dcd-8f17-2bfed0235a27', 'Himalayan 411', 'bike', 1299, 'A capable touring motorcycle made for long rides, rough roads, and bigger adventures.', 'https://images.91wheels.com/assets/b_images/main/models/profile/profile1702880446.png?w=1100&q=40', true),
  ('10ba5c3f-0bb8-5f31-8625-9f2eebfc2215', 'Himalayan 450', 'bike', 1599, 'A modern adventure tourer with strong performance for highways and challenging routes.', 'https://images.91wheels.com/assets/b_images/gallery/royalenfield/himalayan-450/royalenfield-himalayan-450-0-1766235092.png?w=1100&q=40', true),
  ('cef60e99-dd2e-5b87-a5f6-928dfae34f48', 'Meteor 350', 'bike', 1299, 'A relaxed cruiser designed for smooth highway miles and comfortable everyday touring.', 'https://images.91wheels.com/assets/b_images/gallery/royalenfield/meteor-350/royalenfield-meteor-350-0-1768629932.png?w=1100&q=40', true),
  ('4db772d3-6e15-5ac8-a347-06e819b0ec8a', 'Scram 411', 'bike', 1299, 'A nimble scrambler for urban commutes, back roads, and easygoing weekend escapes.', 'https://images.91wheels.com/assets/b_images/gallery/royalenfield/scram-411/royalenfield-scram-411-3-1778240418.jpg?w=1100&q=40', true),
  ('429194de-5dca-5f82-8845-7d40e02485ee', 'Ronin 225', 'bike', 999, 'A distinctive urban motorcycle with a relaxed stance and easy, responsive handling.', 'https://images.91wheels.com/assets/b_images/gallery/tvs/ronin-225/tvs-ronin-225-0-1790164361.png?w=1100&q=40', true),
  ('46057d5a-4441-591b-9c83-fe6a49c586f6', 'Hunter 350', 'bike', 1199, 'A compact roadster with agile handling for city rides and short weekend routes.', 'https://images.91wheels.com/assets/b_images/gallery/royalenfield/hunter-350/royalenfield-hunter-350-0-1768629127.png?w=1100&q=40', true),
  ('939e2022-fd13-5ef4-9d79-63c4b04da5c2', 'Classic 350', 'bike', 1199, 'A timeless motorcycle with a comfortable ride for unhurried city and highway journeys.', 'https://images.91wheels.com/assets/b_images/gallery/royalenfield/classic-350/royalenfield-classic-350-0-1768628135.png?w=1100&q=40', true),
  ('711380e9-8868-5270-b212-ef01c8da9999', 'NTORQ 125XT', 'scooty', 699, 'A sporty automatic scooter with a lively feel for quick city trips and daily errands.', 'https://cdn.bikedekho.com/processedimages/tvs/ntorq-125/source/ntorq-1256a3e458edb293.jpg?imwidth=600&impolicy=resize', true),
  ('8c5a4bcf-70c4-52fa-8b61-1e7c57a5dc94', 'NTORQ 125', 'scooty', 599, 'A practical automatic scooter with sporty styling for busy streets and everyday travel.', 'https://cdn.bikedekho.com/processedimages/tvs/ntorq-125/source/ntorq-1256a3e458edb293.jpg?imwidth=600&impolicy=resize', true),
  ('de0bb989-0d5f-5076-bcca-2ff9e047b531', 'Dio 125', 'scooty', 599, 'A stylish, easy-to-use automatic scooter for comfortable everyday city travel.', 'https://cdn.bikedekho.com/processedimages/honda/dio-125/source/dio-1256a27a6a397993.jpg?imwidth=600&impolicy=resize', true),
  ('7d394aed-9336-56a4-aad0-2e51b25e928d', 'DIO110', 'scooty', 549, 'A lightweight automatic scooter with simple controls for errands and daily city rides.', 'https://cdn.bikedekho.com/processedimages/honda/2025-dio/source/2025-dio69c3ced694db2.jpg?imwidth=600&impolicy=resize', true),
  ('bf6ae8b9-21f0-5bf9-b33a-1bd8cd9e872e', 'Fascino 125', 'scooty', 549, 'A smooth automatic scooter with classic styling for relaxed and reliable city journeys.', 'https://cdn.bikedekho.com/processedimages/yamaha/fascino/source/fascino6a8433973be64.jpg?imwidth=600&impolicy=resize', true)
ON CONFLICT (id) DO NOTHING;