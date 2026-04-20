-- Seed Data for PDKT 2.0

-- 1. Insert Daerah
INSERT INTO daerah (id, nama) VALUES 
(1, 'Jakarta Barat'),
(2, 'Jakarta Selatan');

-- 2. Insert Desa
INSERT INTO desa (id, nama, daerah_id) VALUES 
(1, 'Kebon Jeruk', 1),
(2, 'Cenkareng', 1),
(3, 'Tebet', 2);

-- 3. Insert Kelompok
INSERT INTO kelompok (id, nama, desa_id) VALUES 
(1, 'Kelompok Utara', 1),
(2, 'Kelompok Selatan', 2);

-- 4. Insert Rooms
INSERT INTO mandiri_rooms (id, nama, status) VALUES 
('RM-01', 'Bilik Sakinah', 'Kosong'),
('RM-02', 'Bilik Mawaddah', 'Kosong'),
('RM-03', 'Bilik Warahmah', 'Kosong'),
('RM-04', 'Bilik An-Nur', 'Kosong'),
('RM-05', 'Bilik Al-Jannah', 'Kosong');
