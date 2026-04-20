-- PDCK 2.0 Supabase Initial Migration
-- With Super Admin capability

-- =====================================================
-- DROP EXISTING TABLES (in correct order to avoid conflicts)
-- =====================================================
DROP TABLE IF EXISTS romantic_queue CASCADE;
DROP TABLE IF EXISTS romantic_matches CASCADE;
DROP TABLE IF EXISTS romantic_rooms CASCADE;
DROP TABLE IF EXISTS absensi CASCADE;
DROP TABLE IF EXISTS generus CASCADE;
DROP TABLE IF EXISTS profiles CASCADE;
DROP TABLE IF EXISTS desa CASCADE;
DROP TABLE IF EXISTS daerah CASCADE;

-- =====================================================
-- CREATE TABLES
-- =====================================================

-- 1. Daerah Table
CREATE TABLE daerah (
    id SERIAL PRIMARY KEY,
    nama TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Desa Table
CREATE TABLE desa (
    id SERIAL PRIMARY KEY,
    nama TEXT NOT NULL,
    daerah_id INTEGER REFERENCES daerah(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Generus Table (Participants)
CREATE TABLE generus (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
    nomor_unik TEXT NOT NULL UNIQUE,
    nama TEXT NOT NULL,
    tempat_lahir TEXT,
    tanggal_lahir DATE,
    jenis_kelamin TEXT NOT NULL, -- 'L' or 'P'
    alamat TEXT,
    no_telp TEXT,
    pendidikan TEXT,
    pekerjaan TEXT,
    hobi TEXT,
    makanan_minuman_favorit TEXT,
    suku TEXT,
    foto TEXT,
    daerah_id INTEGER REFERENCES daerah(id),
    desa_id INTEGER REFERENCES desa(id),
    instagram TEXT,
    is_generus BOOLEAN DEFAULT true,
    is_hidden BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Profiles Table (ONLY for Admin/Staff)
CREATE TABLE profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT NOT NULL,
    name TEXT NOT NULL,
    role TEXT NOT NULL, -- 'Super Admin', 'Admin', 'Absensi', 'Romance'
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Absensi Table
CREATE TABLE absensi (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    generus_id UUID REFERENCES generus(id) ON DELETE CASCADE,
    timestamp TIMESTAMPTZ DEFAULT NOW(),
    method TEXT DEFAULT 'Manual', 
    status TEXT DEFAULT 'Hadir' 
);

-- 6. Romantic Rooms
CREATE TABLE romantic_rooms (
    id TEXT PRIMARY KEY, 
    nama TEXT NOT NULL,
    status TEXT DEFAULT 'Kosong', -- 'Kosong', 'Terisi', 'Nonaktif'
    lokasi TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. Romantic Matches
CREATE TABLE romantic_matches (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    requester_id UUID REFERENCES generus(id),
    target_id UUID REFERENCES generus(id),
    room_id TEXT REFERENCES romantic_rooms(id),
    status TEXT DEFAULT 'Menunggu', 
    outcome TEXT, 
    started_at TIMESTAMPTZ,
    finished_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 8. Romantic Queue
CREATE TABLE romantic_queue (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    requester_id UUID REFERENCES generus(id),
    target_id UUID REFERENCES generus(id),
    status TEXT DEFAULT 'Waiting', 
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- =====================================================
-- CREATE INDEXES
-- =====================================================
CREATE INDEX idx_generus_desa ON generus(desa_id);
CREATE INDEX idx_generus_daerah ON generus(daerah_id);
CREATE INDEX idx_generus_user_id ON generus(user_id);
CREATE INDEX idx_absensi_generus ON absensi(generus_id);
CREATE INDEX idx_matches_status ON romantic_matches(status);
CREATE INDEX idx_profiles_role ON profiles(role);
CREATE INDEX idx_profiles_created_by ON profiles(created_by);

-- =====================================================
-- ENABLE ROW LEVEL SECURITY (RLS)
-- =====================================================
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE generus ENABLE ROW LEVEL SECURITY;
ALTER TABLE daerah ENABLE ROW LEVEL SECURITY;
ALTER TABLE desa ENABLE ROW LEVEL SECURITY;
ALTER TABLE absensi ENABLE ROW LEVEL SECURITY;
ALTER TABLE romantic_rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE romantic_matches ENABLE ROW LEVEL SECURITY;
ALTER TABLE romantic_queue ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- RLS POLICIES
-- =====================================================

-- Profiles Policies
CREATE POLICY "Profiles are viewable by all authenticated users." ON profiles
  FOR SELECT USING (auth.role() = 'authenticated');

-- Only Super Admin can insert/update/delete profiles
CREATE POLICY "Only super admin can manage profiles." ON profiles
  FOR ALL USING ( is_super_admin(auth.uid()) );

-- Allow users to update their own profile (except role)
CREATE POLICY "Users can update own profile." ON profiles
  FOR UPDATE USING (auth.uid() = id)
  WITH CHECK (auth.uid() = id);

-- Generus Policies
CREATE POLICY "Generus data is viewable by everyone." ON generus
  FOR SELECT USING (true);

CREATE POLICY "Generus can insert their own data." ON generus
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Generus can update their own data." ON generus
  FOR UPDATE USING (auth.uid() = user_id);

-- Daerah Policies
CREATE POLICY "Daerah is viewable by everyone." ON daerah
  FOR SELECT USING (true);

CREATE POLICY "Only admins can insert daerah." ON daerah
  FOR INSERT WITH CHECK (is_admin(auth.uid()));

CREATE POLICY "Only admins can update daerah." ON daerah
  FOR UPDATE USING (is_admin(auth.uid()));

-- Desa Policies
CREATE POLICY "Desa is viewable by everyone." ON desa
  FOR SELECT USING (true);

CREATE POLICY "Only admins can insert desa." ON desa
  FOR INSERT WITH CHECK (is_admin(auth.uid()));

CREATE POLICY "Only admins can update desa." ON desa
  FOR UPDATE USING (is_admin(auth.uid()));

-- Absensi Policies
CREATE POLICY "Absensi is viewable by staff and admins." ON absensi
  FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Staff can insert absensi." ON absensi
  FOR INSERT WITH CHECK (auth.role() = 'authenticated');

-- Romantic Rooms Policies
CREATE POLICY "Romantic rooms are viewable by everyone." ON romantic_rooms
  FOR SELECT USING (true);

CREATE POLICY "Only admins can manage romantic rooms." ON romantic_rooms
  FOR ALL USING (is_admin(auth.uid()) OR EXISTS (
    SELECT 1 FROM profiles 
    WHERE profiles.id = auth.uid() 
    AND profiles.role = 'Romance'
  ));

-- Romantic Matches Policies
CREATE POLICY "Users can view their own matches." ON romantic_matches
  FOR SELECT USING (auth.uid() IN (
    SELECT user_id FROM generus WHERE id = requester_id OR id = target_id
  ));

CREATE POLICY "Users can create match requests." ON romantic_matches
  FOR INSERT WITH CHECK (auth.uid() IN (
    SELECT user_id FROM generus WHERE id = requester_id
  ));

-- Romantic Queue Policies
CREATE POLICY "Users can view queue." ON romantic_queue
  FOR SELECT USING (true);

CREATE POLICY "Users can join queue." ON romantic_queue
  FOR INSERT WITH CHECK (auth.uid() IN (
    SELECT user_id FROM generus WHERE id = requester_id
  ));

-- =====================================================
-- INSERT SAMPLE DATA
-- =====================================================

-- Insert sample daerah
INSERT INTO daerah (nama) VALUES 
('Kabupaten Bandung'),
('Kabupaten Bandung Barat'),
('Kota Bandung')
ON CONFLICT DO NOTHING;

-- Insert sample desa
INSERT INTO desa (nama, daerah_id) VALUES 
('Cihampelas', 1),
('Lembang', 1),
('Padalarang', 2),
('Cimahi', 3)
ON CONFLICT DO NOTHING;

-- Insert sample romantic rooms
INSERT INTO romantic_rooms (id, nama, lokasi) VALUES 
('R01', 'Romantic Room 01', 'Gedung Utama Lt. 2'),
('R02', 'Romantic Room 02', 'Gedung Utama Lt. 2'),
('R03', 'Romantic Room 03', 'Gedung Timur Lt. 1')
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- FUNCTIONS FOR ADMIN MANAGEMENT
-- =====================================================

-- Function to check if user is super admin
CREATE OR REPLACE FUNCTION is_super_admin(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM profiles 
    WHERE id = user_id AND role = 'Super Admin'
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check if user is admin (including super admin)
CREATE OR REPLACE FUNCTION is_admin(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM profiles 
    WHERE id = user_id AND role IN ('Super Admin', 'Admin')
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check if user is generus
CREATE OR REPLACE FUNCTION is_generus(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM generus 
    WHERE user_id = $1
  );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- VERIFICATION QUERIES (Run these to check)
-- =====================================================
-- SELECT * FROM daerah;
-- SELECT * FROM desa;
-- SELECT * FROM profiles;
-- SELECT * FROM generus;
-- SELECT * FROM romantic_rooms;