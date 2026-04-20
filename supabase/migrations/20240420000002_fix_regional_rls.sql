-- Fix Regional Deletion Issues
-- 1. Add DELETE policies for Admin/Super Admin
CREATE POLICY "Only admins can delete daerah." ON daerah
  FOR DELETE USING (is_admin(auth.uid()));

CREATE POLICY "Only admins can delete desa." ON desa
  FOR DELETE USING (is_admin(auth.uid()));

-- 2. Update Foreign Key constraints in 'generus' table
-- We need to drop the old constraints and add new ones with ON DELETE SET NULL
-- This ensures participants aren't deleted when their region is removed.

DO $$ 
BEGIN 
    -- Check and replace daerah_id constraint
    IF EXISTS (SELECT 1 FROM information_schema.table_constraints WHERE constraint_name = 'generus_daerah_id_fkey') THEN
        ALTER TABLE generus DROP CONSTRAINT generus_daerah_id_fkey;
    END IF;
    ALTER TABLE generus ADD CONSTRAINT generus_daerah_id_fkey 
        FOREIGN KEY (daerah_id) REFERENCES daerah(id) ON DELETE SET NULL;

    -- Check and replace desa_id constraint
    IF EXISTS (SELECT 1 FROM information_schema.table_constraints WHERE constraint_name = 'generus_desa_id_fkey') THEN
        ALTER TABLE generus DROP CONSTRAINT generus_desa_id_fkey;
    END IF;
    ALTER TABLE generus ADD CONSTRAINT generus_desa_id_fkey 
        FOREIGN KEY (desa_id) REFERENCES desa(id) ON DELETE SET NULL;
END $$;
