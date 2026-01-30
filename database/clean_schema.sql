-- ============================================
-- AGROCONNECT CLEAN DATABASE SCHEMA
-- No Sample/Demo/Mock Data - Production Ready
-- ============================================

-- Drop existing tables if they exist (cleanup)
DROP TABLE IF EXISTS activities CASCADE;
DROP TABLE IF EXISTS notifications CASCADE;
DROP TABLE IF EXISTS job_applications CASCADE;
DROP TABLE IF EXISTS jobs CASCADE;
DROP TABLE IF EXISTS daily_status CASCADE;
DROP TABLE IF EXISTS equipment CASCADE;
DROP TABLE IF EXISTS crops CASCADE;
DROP TABLE IF EXISTS orders CASCADE;
DROP TABLE IF EXISTS equipment_bookings CASCADE;
DROP TABLE IF EXISTS users CASCADE;

-- Clean up any existing sample data from auth.users (if any exist)
DELETE FROM auth.users WHERE email LIKE '%@test.com';

-- ============================================
-- 1. USERS TABLE (Enhanced)
-- ============================================
CREATE TABLE IF NOT EXISTS users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text UNIQUE NOT NULL,
  phone_number text,
  name text NOT NULL,
  role text NOT NULL CHECK (role IN ('Farmer', 'Worker', 'Buyer', 'Shop Owner', 'Equipment Holder')),
  location jsonb,
  profile_image text,
  is_verified bool DEFAULT false,
  rating numeric DEFAULT 0.0,
  total_reviews int4 DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================
-- 2. DAILY STATUS TABLE
-- ============================================
CREATE TABLE daily_status (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status text NOT NULL CHECK (status IN ('available', 'busy', 'partial', 'absent')),
  date date NOT NULL DEFAULT CURRENT_DATE,
  available_from time,
  available_until time,
  notes text,
  location jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE(user_id, date)
);

-- ============================================
-- 3. JOBS TABLE
-- ============================================
CREATE TABLE jobs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  farmer_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text,
  category text NOT NULL CHECK (category IN ('planting', 'harvesting', 'irrigation', 'pest_control', 'soil_preparation', 'maintenance', 'transport', 'general')),
  workers_needed int4 NOT NULL DEFAULT 1,
  pay_rate numeric NOT NULL,
  pay_frequency text NOT NULL DEFAULT 'per_day' CHECK (pay_frequency IN ('per_hour', 'per_day', 'fixed', 'per_piece')),
  work_date date NOT NULL,
  start_time time,
  end_time time,
  location jsonb,
  requirements text,
  skills_required text[],
  urgency text NOT NULL DEFAULT 'medium' CHECK (urgency IN ('low', 'medium', 'high', 'urgent')),
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('draft', 'open', 'filled', 'in_progress', 'completed', 'cancelled')),
  applications_count int4 DEFAULT 0,
  deadline_date date,
  contact_phone text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================
-- 4. JOB APPLICATIONS TABLE
-- ============================================
CREATE TABLE job_applications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  job_id uuid NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  worker_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  message text,
  proposed_rate numeric,
  availability_start date,
  availability_end date,
  experience_years int4 NOT NULL DEFAULT 0,
  skills text[],
  previous_work_examples text,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'reviewed', 'accepted', 'rejected', 'withdrawn')),
  farmer_notes text,
  rejection_reason text,
  interview_scheduled timestamptz,
  applied_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz,
  UNIQUE(job_id, worker_id)
);

-- ============================================
-- 5. EQUIPMENT TABLE
-- ============================================
CREATE TABLE equipment (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name text NOT NULL,
  type text NOT NULL CHECK (type IN ('tractor', 'harvester', 'plough', 'sprayer', 'seeder', 'cultivator', 'thresher', 'pump', 'other')),
  model text,
  year_manufactured int4,
  description text,
  rate_per_day numeric,
  rate_per_hour numeric,
  availability_status text DEFAULT 'available' CHECK (availability_status IN ('available', 'booked', 'maintenance', 'unavailable')),
  location jsonb,
  images text[],
  specifications jsonb,
  fuel_type text CHECK (fuel_type IN ('diesel', 'petrol', 'electric', 'manual', 'other')),
  condition_rating numeric DEFAULT 5.0 CHECK (condition_rating >= 1 AND condition_rating <= 5),
  maintenance_due date,
  is_verified bool DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================
-- 6. EQUIPMENT BOOKINGS TABLE
-- ============================================
CREATE TABLE equipment_bookings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  equipment_id uuid NOT NULL REFERENCES equipment(id) ON DELETE CASCADE,
  renter_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  owner_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  start_date date NOT NULL,
  end_date date NOT NULL,
  start_time time,
  end_time time,
  total_hours numeric,
  total_days numeric,
  rate_agreed numeric NOT NULL,
  total_amount numeric NOT NULL,
  deposit_amount numeric,
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'in_use', 'completed', 'cancelled')),
  pickup_location jsonb,
  delivery_required bool DEFAULT false,
  delivery_charge numeric DEFAULT 0,
  notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================
-- 7. CROPS TABLE
-- ============================================
CREATE TABLE crops (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  farmer_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name text NOT NULL,
  variety text,
  quantity numeric NOT NULL,
  unit text NOT NULL CHECK (unit IN ('kg', 'quintal', 'ton', 'bags', 'pieces', 'liters')),
  price_per_unit numeric NOT NULL,
  harvest_date date,
  expiry_date date,
  quality_grade text CHECK (quality_grade IN ('premium', 'grade_a', 'grade_b', 'grade_c')),
  organic bool DEFAULT false,
  location jsonb,
  images text[],
  description text,
  storage_conditions text,
  minimum_order_quantity numeric,
  status text DEFAULT 'available' CHECK (status IN ('available', 'sold', 'reserved', 'expired')),
  pesticide_free bool DEFAULT false,
  certification text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================
-- 8. ORDERS TABLE
-- ============================================
CREATE TABLE orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  buyer_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  seller_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  crop_id uuid REFERENCES crops(id) ON DELETE SET NULL,
  product_name text NOT NULL,
  quantity numeric NOT NULL,
  unit text NOT NULL,
  price_per_unit numeric NOT NULL,
  total_amount numeric NOT NULL,
  status text DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'packed', 'shipped', 'delivered', 'cancelled', 'returned')),
  delivery_date date,
  delivery_address jsonb,
  payment_method text CHECK (payment_method IN ('cash', 'bank_transfer', 'upi', 'card')),
  payment_status text DEFAULT 'pending' CHECK (payment_status IN ('pending', 'paid', 'failed', 'refunded')),
  tracking_number text,
  delivery_notes text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================
-- 9. NOTIFICATIONS TABLE
-- ============================================
CREATE TABLE notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title text NOT NULL,
  message text,
  type text NOT NULL CHECK (type IN ('job_posted', 'application_received', 'application_status', 'status_update', 'payment', 'reminder', 'system', 'equipment_booking', 'crop_order', 'review_request')),
  priority text NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'urgent')),
  is_read bool NOT NULL DEFAULT false,
  metadata jsonb,
  action_url text,
  expires_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================
-- 10. ACTIVITIES TABLE
-- ============================================
CREATE TABLE activities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  activity_type text NOT NULL CHECK (activity_type IN ('job_posted', 'job_applied', 'status_updated', 'worker_available', 'application_accepted', 'application_rejected', 'job_completed', 'payment_made', 'profile_updated', 'equipment_listed', 'crop_listed', 'order_placed')),
  title text NOT NULL,
  description text,
  metadata jsonb,
  related_id uuid,
  related_type text CHECK (related_type IN ('job', 'application', 'equipment', 'crop', 'order', 'user')),
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================
-- INDEXES FOR PERFORMANCE
-- ============================================

-- Daily Status Indexes
CREATE INDEX idx_daily_status_user_date ON daily_status(user_id, date);
CREATE INDEX idx_daily_status_date_status ON daily_status(date, status);

-- Jobs Indexes
CREATE INDEX idx_jobs_farmer_id ON jobs(farmer_id);
CREATE INDEX idx_jobs_category_status ON jobs(category, status);
CREATE INDEX idx_jobs_work_date ON jobs(work_date);
CREATE INDEX idx_jobs_location ON jobs USING GIN(location);

-- Job Applications Indexes
CREATE INDEX idx_job_applications_job_id ON job_applications(job_id);
CREATE INDEX idx_job_applications_worker_id ON job_applications(worker_id);
CREATE INDEX idx_job_applications_status ON job_applications(status);

-- Equipment Indexes
CREATE INDEX idx_equipment_owner_id ON equipment(owner_id);
CREATE INDEX idx_equipment_type_status ON equipment(type, availability_status);
CREATE INDEX idx_equipment_location ON equipment USING GIN(location);

-- Crops Indexes
CREATE INDEX idx_crops_farmer_id ON crops(farmer_id);
CREATE INDEX idx_crops_name_status ON crops(name, status);
CREATE INDEX idx_crops_harvest_date ON crops(harvest_date);

-- Orders Indexes
CREATE INDEX idx_orders_buyer_id ON orders(buyer_id);
CREATE INDEX idx_orders_seller_id ON orders(seller_id);
CREATE INDEX idx_orders_status ON orders(status);

-- Notifications Indexes
CREATE INDEX idx_notifications_user_id_read ON notifications(user_id, is_read);
CREATE INDEX idx_notifications_type ON notifications(type);
CREATE INDEX idx_notifications_created_at ON notifications(created_at);

-- Activities Indexes
CREATE INDEX idx_activities_user_id ON activities(user_id);
CREATE INDEX idx_activities_type ON activities(activity_type);
CREATE INDEX idx_activities_created_at ON activities(created_at);

-- ============================================
-- FUNCTIONS AND TRIGGERS
-- ============================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers for updated_at
CREATE TRIGGER update_users_updated_at BEFORE UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_daily_status_updated_at BEFORE UPDATE ON daily_status FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_jobs_updated_at BEFORE UPDATE ON jobs FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_equipment_updated_at BEFORE UPDATE ON equipment FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_crops_updated_at BEFORE UPDATE ON crops FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_orders_updated_at BEFORE UPDATE ON orders FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_equipment_bookings_updated_at BEFORE UPDATE ON equipment_bookings FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to increment applications count
CREATE OR REPLACE FUNCTION increment_job_applications_count()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE jobs SET applications_count = applications_count + 1 WHERE id = NEW.job_id;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Function to decrement applications count
CREATE OR REPLACE FUNCTION decrement_job_applications_count()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE jobs SET applications_count = applications_count - 1 WHERE id = OLD.job_id;
    RETURN OLD;
END;
$$ language 'plpgsql';

-- Triggers for application count
CREATE TRIGGER trigger_increment_applications AFTER INSERT ON job_applications FOR EACH ROW EXECUTE FUNCTION increment_job_applications_count();
CREATE TRIGGER trigger_decrement_applications AFTER DELETE ON job_applications FOR EACH ROW EXECUTE FUNCTION decrement_job_applications_count();

-- ============================================
-- AUTO-CREATE USER FUNCTION
-- Function to automatically create user profile when auth user is created
-- ============================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.users (id, email, name, role, phone_number)
  VALUES (
    new.id,
    new.email,
    COALESCE(new.raw_user_meta_data->>'name', 'User'),
    COALESCE(new.raw_user_meta_data->>'role', 'Farmer'),
    COALESCE(new.raw_user_meta_data->>'phone_number', new.raw_user_meta_data->>'phone', null)
  );
  RETURN new;
EXCEPTION
  WHEN others THEN
    -- Log the error but don't fail the auth user creation
    RAISE WARNING 'Failed to create user profile: %', SQLERRM;
    RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger to automatically create user profile
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ============================================

-- Enable RLS on all tables
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_status ENABLE ROW LEVEL SECURITY;
ALTER TABLE jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE job_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE equipment ENABLE ROW LEVEL SECURITY;
ALTER TABLE equipment_bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE crops ENABLE ROW LEVEL SECURITY;
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE activities ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Users can view all profiles" ON users;
DROP POLICY IF EXISTS "Users can update own profile" ON users;
DROP POLICY IF EXISTS "Users can insert own profile" ON users;

-- Basic RLS policies (users can read/write their own data)
CREATE POLICY "Users can view all profiles" ON users FOR SELECT USING (true);
CREATE POLICY "Users can update own profile" ON users FOR UPDATE USING (auth.uid()::text = id::text);
CREATE POLICY "Users can insert own profile" ON users FOR INSERT WITH CHECK (auth.uid()::text = id::text);

CREATE POLICY "Users can manage own daily status" ON daily_status FOR ALL USING (auth.uid()::text = user_id::text);
CREATE POLICY "All can view daily status" ON daily_status FOR SELECT USING (true);

CREATE POLICY "Farmers can manage own jobs" ON jobs FOR ALL USING (auth.uid()::text = farmer_id::text);
CREATE POLICY "All can view open jobs" ON jobs FOR SELECT USING (status = 'open' OR auth.uid()::text = farmer_id::text);

CREATE POLICY "Users can manage own applications" ON job_applications FOR ALL USING (auth.uid()::text = worker_id::text);
CREATE POLICY "Farmers can view applications for their jobs" ON job_applications FOR SELECT USING (
  auth.uid()::text IN (
    SELECT farmer_id::text FROM jobs WHERE jobs.id = job_applications.job_id
  )
);

CREATE POLICY "Users can manage own equipment" ON equipment FOR ALL USING (auth.uid()::text = owner_id::text);
CREATE POLICY "All can view available equipment" ON equipment FOR SELECT USING (availability_status = 'available' OR auth.uid()::text = owner_id::text);

CREATE POLICY "Users can manage own crops" ON crops FOR ALL USING (auth.uid()::text = farmer_id::text);
CREATE POLICY "All can view available crops" ON crops FOR SELECT USING (status = 'available' OR auth.uid()::text = farmer_id::text);

CREATE POLICY "Users can view own notifications" ON notifications FOR ALL USING (auth.uid()::text = user_id::text);
CREATE POLICY "Users can view own activities" ON activities FOR ALL USING (auth.uid()::text = user_id::text);

CREATE POLICY "Users can manage equipment bookings" ON equipment_bookings FOR ALL USING (
  auth.uid()::text = renter_id::text OR auth.uid()::text = owner_id::text
);

CREATE POLICY "Users can manage orders" ON orders FOR ALL USING (
  auth.uid()::text = buyer_id::text OR auth.uid()::text = seller_id::text
);

-- ============================================
-- COMPLETION MESSAGE
-- ============================================
DO $$
BEGIN
    RAISE NOTICE '🎉 AgroConnect CLEAN database schema created successfully!';
    RAISE NOTICE '📊 Tables created: users, daily_status, jobs, job_applications, equipment, equipment_bookings, crops, orders, notifications, activities';
    RAISE NOTICE '🔧 Indexes and triggers added for performance';
    RAISE NOTICE '🛡️ Row Level Security policies enabled';
    RAISE NOTICE '🚫 NO sample/demo/mock data included - users will be created through app only';
    RAISE NOTICE '🔄 Auto-user creation trigger enabled for new auth users';
    RAISE NOTICE '✅ Production-ready database schema deployed';
    RAISE NOTICE '🚀 Your AgroConnect app is now ready for real users!';
END $$;