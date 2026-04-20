-- System Settings Table for PDKT 2.0
-- Stores global feature flags and scheduled opening times

CREATE TABLE IF NOT EXISTS system_settings (
    id TEXT PRIMARY KEY DEFAULT 'main',
    registration_enabled BOOLEAN DEFAULT true,
    login_enabled BOOLEAN DEFAULT true,
    rr_enabled BOOLEAN DEFAULT true,
    registration_open_at TIMESTAMPTZ,
    login_open_at TIMESTAMPTZ,
    rr_open_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT solo_row CHECK (id = 'main')
);

-- Insert default configuration
INSERT INTO system_settings (id) 
VALUES ('main') 
ON CONFLICT (id) DO NOTHING;

-- RLS Policies
ALTER TABLE system_settings ENABLE ROW LEVEL SECURITY;

-- Allow everyone to read settings (needed for front-end gates)
CREATE POLICY "System settings are viewable by everyone" ON system_settings
    FOR SELECT USING (true);

-- Only admins can update settings
CREATE POLICY "Only admins can update system settings" ON system_settings
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM profiles 
            WHERE profiles.id = auth.uid() 
            AND profiles.role IN ('Super Admin', 'Admin')
        )
    );
