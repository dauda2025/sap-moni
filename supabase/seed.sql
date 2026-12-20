-- Sap Moni seed catalogue (optional).
-- The app also self-seeds this catalogue on first use when the campaigns
-- table is empty (SupabaseSapMoniRepository._ensureCatalogue), so running
-- this file is only needed if you want the data present before first launch.
-- Run AFTER schema.sql in the SQL Editor.

insert into public.profiles (id, auth_id, name, phone, role, city, business_name, payment_provider, payment_number, referral_code)
values ('11111111-1111-1111-1111-111111111111', null, 'Aminata Diallo', '+23299555111', 'advertiser', 'Freetown', 'Krio Bites Restaurant', 'afriMoney', '+23299555111', 'AMI9102')
on conflict (id) do nothing;

insert into public.campaigns (id, advertiser_id, business_name, title, caption, category, creative_emoji, creative_color, budget_leones, spent_leones, rate_per_view, duration_hours, target_publishers, accepted_publishers, verified_views, created_at) values
  ('22222222-2222-2222-2222-222222222201', '11111111-1111-1111-1111-111111111111', 'Krio Bites Restaurant', 'Jollof Fridays — Aberdeen', 'Jollof Fridays at Krio Bites! 🔥 Big plate Le 60, small Le 40. Aberdeen, Freetown. Come hungry!', 'Food & Drink', '🍚', -1683200, 300, 96.40, 0.02, 24, 120, 84, 4820, now() - interval '2 days'),
  ('22222222-2222-2222-2222-222222222202', '11111111-1111-1111-1111-111111111111', 'Rokel Mobile Phones', 'Tecno Camon 40 — Bo Road', 'New Tecno Camon 40 in stock! 256GB, best camera for photos. Pass by Rokel Mobiles, Bo Road, Kenema.', 'Retail', '📱', -15374912, 450, 210, 0.03, 24, 150, 102, 7000, now() - interval '3 days'),
  ('22222222-2222-2222-2222-222222222203', '11111111-1111-1111-1111-111111111111', 'Sierra Gym & Fitness', 'First month Le 100 — Aberdeen', 'Train hard for less! First month only Le 100 at Sierra Gym, Aberdeen. Student discount available. 💪', 'Health & Fitness', '💪', -13730510, 200, 41.60, 0.016, 24, 80, 40, 2600, now() - interval '1 day'),
  ('22222222-2222-2222-2222-222222222204', '11111111-1111-1111-1111-111111111111', 'Mama Put Cookshop', 'Best groundnut stew in town', 'Mama Put Cookshop, Tankoro Road, Makeni — fresh groundnut stew & rice daily from Le 35. Order ahead!', 'Food & Drink', '🍲', -9823334, 150, 22.50, 0.015, 24, 60, 31, 1500, now() - interval '10 hours'),
  ('22222222-2222-2222-2222-222222222205', '11111111-1111-1111-1111-111111111111', 'City Ride Taxi', 'Airport ride Le 250 flat', 'City Ride Taxi: Freetown ↔ Lungi Airport flat Le 250. Call/WhatsApp to book your seat. 🚕', 'Transport', '🚕', -16743537, 240, 0, 0.024, 24, 100, 0, 0, now() - interval '3 hours')
on conflict (id) do nothing;

insert into public.missions (id, campaign_id, title, business_name, caption, category, creative_emoji, creative_color, rate_per_view, duration_hours, status, posted_at, proof_views, proof_submitted_at, earned_leones) values
  ('33333333-3333-3333-3333-333333333301', '22222222-2222-2222-2222-222222222201', 'Jollof Fridays — Aberdeen', 'Krio Bites Restaurant', 'Jollof Fridays at Krio Bites! 🔥 Big plate Le 60, small Le 40. Aberdeen, Freetown. Come hungry!', 'Food & Drink', '🍚', -1683200, 0.02, 24, 'available', null, null, null, null),
  ('33333333-3333-3333-3333-3333-333333333302', '22222222-2222-2222-2222-222222222202', 'Tecno Camon 40 — Bo Road', 'Rokel Mobile Phones', 'New Tecno Camon 40 in stock! 256GB, best camera for photos. Pass by Rokel Mobiles, Bo Road, Kenema.', 'Retail', '📱', -15374912, 0.03, 24, 'available', null, null, null, null),
  ('33333333-3333-3333-3333-3333-333333333303', '22222222-2222-2222-2222-222222222203', 'First month Le 100 — Aberdeen', 'Sierra Gym & Fitness', 'Train hard for less! First month only Le 100 at Sierra Gym, Aberdeen. Student discount available. 💪', 'Health & Fitness', '💪', -13730510, 0.016, 24, 'posted', now() - interval '5 hours', null, null, null),
  ('33333333-3333-3333-3333-3333-333333333304', '22222222-2222-2222-2222-222222222204', 'Best groundnut stew in town', 'Mama Put Cookshop', 'Mama Put Cookshop, Tankoro Road, Makeni — fresh groundnut stew & rice daily from Le 35. Order ahead!', 'Food & Drink', '🍲', -9823334, 0.015, 24, 'available', null, null, null, null),
  ('33333333-3333-3333-3333-3333-3333-333333333305', '22222222-2222-2222-2222-222222222205', 'Airport ride Le 250 flat', 'City Ride Taxi', 'City Ride Taxi: Freetown ↔ Lungi Airport flat Le 250. Call/WhatsApp to book your seat. 🚕', 'Transport', '🚕', -16743537, 0.024, 24, 'available', null, null, null, null),
  ('33333333-3333-3333-3333-3333-333333333306', '22222222-2222-2222-2222-222222222201', 'Weekend suya night', 'Krio Bites Restaurant', 'Suya Saturday at Krio Bites from 6pm!', 'Food & Drink', '🍢', -1683200, 0.02, 24, 'approved', now() - interval '2 days 3 hours', 420, now() - interval '1 day 3 hours', 8.40)
on conflict (id) do nothing;
