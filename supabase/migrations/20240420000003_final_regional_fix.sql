-- FINAL CONSOLIDATED FIX FOR REGIONAL DELETION
-- Run this in your Supabase SQL Editor

-- 1. Ensure DELETE policies exist for Admin users
DROP POLICY IF EXISTS "Only admins can delete daerah." ON daerah;
CREATE POLICY "Only admins can delete daerah." ON daerah
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM profiles 
      WHERE profiles.id = auth.uid() 
      AND profiles.role IN ('Super Admin', 'Admin')
    )
  );

DROP POLICY IF EXISTS "Only admins can delete desa." ON desa;
CREATE POLICY "Only admins can delete desa." ON desa
  FOR DELETE USING (
    EXISTS (
      SELECT 1 FROM profiles 
      WHERE profiles.id = auth.uid() 
      AND profiles.role IN ('Super Admin', 'Admin')
    )
  );

-- 2. Update Foreign Key constraints to allow deletion without deleting participants
-- We set the reference to NULL instead of blocking the delete.

DO $$ 
BEGIN 
    -- Fix 'generus' table constraints
    IF EXISTS (SELECT 1 FROM information_schema.table_constraints WHERE constraint_name = 'generus_daerah_id_fkey') THEN
        ALTER TABLE generus DROP CONSTRAINT generus_daerah_id_fkey;
    END IF;
    ALTER TABLE generus ADD CONSTRAINT generus_daerah_id_fkey 
        FOREIGN KEY (daerah_id) REFERENCES daerah(id) ON DELETE SET NULL;

    IF EXISTS (SELECT 1 FROM information_schema.table_constraints WHERE constraint_name = 'generus_desa_id_fkey') THEN
        ALTER TABLE generus DROP CONSTRAINT generus_desa_id_fkey;
    END IF;
    ALTER TABLE generus ADD CONSTRAINT generus_desa_id_fkey 
        FOREIGN KEY (desa_id) REFERENCES desa(id) ON DELETE SET NULL;
END $$;
