Robot
Hey gnexj@airsworld.net, Quick input needed :
Ask Question
Agent will continue working after your reply
Here is the SQL schema for the Alert Notification System.

I have designed two tables to handle the requirements found in TyphoonDashboard.jsx and TyphoonAlertWatcher.jsx:

alerts: A generic system for all types of emergency notifications (Flood, Landslide, General).
typhoons: A specific table to store complex tracking data (Coordinates, Wind Speed, Forecast) for the Dashboard.
-- ==========================================
-- 6. ALERTS (Generic Notification System)
-- ==========================================
CREATE TABLE alerts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    title TEXT NOT NULL,         -- e.g., "Heavy Rainfall Warning"
    message TEXT NOT NULL,       -- e.g., "Orange rainfall warning in Albay..."
    type TEXT NOT NULL CHECK (type IN ('typhoon', 'flood', 'landslide', 'earthquake', 'general')),
    severity TEXT NOT NULL CHECK (severity IN ('info', 'low', 'medium', 'high', 'critical')),
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'resolved', 'archived')),
    affected_areas TEXT[],       -- Array of affected barangays/towns
    metadata JSONB DEFAULT '{}'::jsonb, -- Flexible field for extra data
    expires_at TIMESTAMP WITH TIME ZONE, -- Auto-expiration for alerts
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Index for fetching active alerts quickly
CREATE INDEX idx_alerts_status ON alerts(status);
CREATE INDEX idx_alerts_created_at ON alerts(created_at DESC);

-- RLS Policies for Alerts
ALTER TABLE alerts ENABLE ROW LEVEL SECURITY;

-- Public can read active alerts
CREATE POLICY "Allow public read access on alerts"
ON alerts FOR SELECT TO public USING (true);

-- Admins can manage alerts
CREATE POLICY "Allow authenticated manage on alerts"
ON alerts FOR ALL TO authenticated USING (
  EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
);

-- ==========================================
-- 7. TYPHOONS (Specific Tracking Data)
-- ==========================================
-- Stores the complex data needed for TyphoonDashboard.jsx
CREATE TABLE typhoons (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,           -- e.g., "CARINA"
    local_name TEXT,              -- e.g., "Gaemi"
    signal_level INTEGER DEFAULT 0, -- Used by TyphoonAlertWatcher (0-5)
    
    -- Tracking Details
    position TEXT,                -- e.g., "15.2°N, 120.5°E"
    latitude DECIMAL(10, 8),      -- For mapping
    longitude DECIMAL(11, 8),     -- For mapping
    max_wind_speed TEXT,          -- e.g., "185 km/h"
    movement TEXT,                -- e.g., "West at 15 km/h"
    intensity TEXT,               -- e.g., "Severe Tropical Storm"
    pressure TEXT,                -- e.g., "960 hPa"
    
    -- Forecast (Stored as JSON array to match frontend structure)
    -- Example: [{"time": "24h", "position": "...", "intensity": "..."}]
    forecast JSONB DEFAULT '[]'::jsonb,
    
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Only one typhoon should be 'active' usually, but we allow multiple for flexibility
CREATE INDEX idx_typhoons_active ON typhoons(is_active);

-- RLS Policies for Typhoons
ALTER TABLE typhoons ENABLE ROW LEVEL SECURITY;

-- Public read access
CREATE POLICY "Allow public read access on typhoons"
ON typhoons FOR SELECT TO public USING (true);

-- Admin manage access
CREATE POLICY "Allow authenticated manage on typhoons"
ON typhoons FOR ALL TO authenticated USING (
  EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
);

-- ==========================================
-- SEED DATA (Typhoon Carina Example)
-- ==========================================
INSERT INTO typhoons (
    name, local_name, signal_level, position, max_wind_speed, 
    movement, intensity, pressure, forecast, is_active
) VALUES (
    'CARINA', 
    'Gaemi', 
    3, 
    '15.2°N, 120.5°E', 
    '185 km/h', 
    'West at 15 km/h', 
    'Severe Tropical Storm', 
    '960 hPa',
    '[
        {"time": "24h", "position": "16.0°N, 119.0°E", "intensity": "Typhoon"},
        {"time": "48h", "position": "17.5°N, 117.5°E", "intensity": "Typhoon"},
        {"time": "72h", "position": "19.0°N, 116.0°E", "intensity": "Severe Tropical Storm"}
    ]'::jsonb,
    true
);