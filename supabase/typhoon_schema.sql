-- =====================================================
-- MDRRMO Pio Duran - Typhoon Tracking System
-- Supabase SQL Schema
-- =====================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- ENUMS
-- =====================================================

-- Signal level enum (Philippine typhoon warning signals 1-5)
CREATE TYPE signal_level_enum AS ENUM ('1', '2', '3', '4', '5');

-- Typhoon intensity classification
CREATE TYPE intensity_enum AS ENUM (
  'Tropical Depression',
  'Tropical Storm', 
  'Severe Tropical Storm',
  'Typhoon',
  'Super Typhoon'
);

-- Typhoon status
CREATE TYPE typhoon_status_enum AS ENUM (
  'active',        -- Currently being tracked
  'inactive',      -- No longer active but recent
  'historical'     -- Archived historical data
);

-- =====================================================
-- MAIN TABLES
-- =====================================================

-- -----------------------------------------------------
-- Table: typhoons
-- Main table for storing typhoon records
-- -----------------------------------------------------
CREATE TABLE typhoons (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  
  -- Names
  local_name VARCHAR(100) NOT NULL,           -- Philippine name (e.g., 'Odette', 'Carina')
  international_name VARCHAR(100),            -- International name (e.g., 'Rai', 'Gaemi')
  
  -- Classification
  signal_level signal_level_enum,             -- PAGASA Signal Level (1-5)
  intensity intensity_enum NOT NULL,          -- Intensity classification
  
  -- Meteorological data
  max_wind_speed_kmh DECIMAL(5,1),           -- Maximum sustained winds in km/h
  gust_speed_kmh DECIMAL(5,1),               -- Gust speed in km/h
  central_pressure_hpa DECIMAL(6,1),         -- Central pressure in hPa
  
  -- Position (current or last known)
  latitude DECIMAL(8,5),                      -- Current latitude
  longitude DECIMAL(9,5),                     -- Current longitude
  position_description VARCHAR(255),          -- Human-readable location (e.g., 'East of Luzon')
  
  -- Movement
  movement_direction VARCHAR(50),             -- Direction (e.g., 'West', 'Northwest')
  movement_speed_kmh DECIMAL(5,1),           -- Movement speed in km/h
  
  -- PAGASA Bulletin
  bulletin_number INTEGER,                    -- TC Bulletin number
  
  -- Status and timestamps
  status typhoon_status_enum DEFAULT 'active',
  landfall_date TIMESTAMP WITH TIME ZONE,    -- When/if it made landfall
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  -- Indexes for common queries
  CONSTRAINT valid_latitude CHECK (latitude >= -90 AND latitude <= 90),
  CONSTRAINT valid_longitude CHECK (longitude >= -180 AND longitude <= 180)
);

-- Create indexes
CREATE INDEX idx_typhoons_status ON typhoons(status);
CREATE INDEX idx_typhoons_created_at ON typhoons(created_at DESC);
CREATE INDEX idx_typhoons_signal_level ON typhoons(signal_level);
CREATE INDEX idx_typhoons_intensity ON typhoons(intensity);
CREATE INDEX idx_typhoons_local_name ON typhoons(local_name);

-- -----------------------------------------------------
-- Table: typhoon_forecasts
-- Forecast track points for typhoons
-- -----------------------------------------------------
CREATE TABLE typhoon_forecasts (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  typhoon_id UUID NOT NULL REFERENCES typhoons(id) ON DELETE CASCADE,
  
  -- Forecast time
  forecast_hours INTEGER NOT NULL,            -- Hours from now (e.g., 24, 48, 72)
  valid_at TIMESTAMP WITH TIME ZONE,          -- When this forecast is valid for
  
  -- Predicted position
  latitude DECIMAL(8,5),
  longitude DECIMAL(9,5),
  position_description VARCHAR(255),
  
  -- Predicted intensity
  predicted_intensity intensity_enum,
  predicted_wind_speed_kmh DECIMAL(5,1),
  
  -- Metadata
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  CONSTRAINT valid_forecast_latitude CHECK (latitude >= -90 AND latitude <= 90),
  CONSTRAINT valid_forecast_longitude CHECK (longitude >= -180 AND longitude <= 180)
);

CREATE INDEX idx_forecasts_typhoon_id ON typhoon_forecasts(typhoon_id);
CREATE INDEX idx_forecasts_hours ON typhoon_forecasts(forecast_hours);

-- -----------------------------------------------------
-- Table: typhoon_updates
-- Track history/updates for each typhoon
-- -----------------------------------------------------
CREATE TABLE typhoon_updates (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  typhoon_id UUID NOT NULL REFERENCES typhoons(id) ON DELETE CASCADE,
  
  -- Bulletin info
  bulletin_number INTEGER,
  bulletin_time TIMESTAMP WITH TIME ZONE,
  
  -- Position at this update
  latitude DECIMAL(8,5),
  longitude DECIMAL(9,5),
  position_description VARCHAR(255),
  
  -- Conditions at this update
  signal_level signal_level_enum,
  intensity intensity_enum,
  max_wind_speed_kmh DECIMAL(5,1),
  central_pressure_hpa DECIMAL(6,1),
  movement_direction VARCHAR(50),
  movement_speed_kmh DECIMAL(5,1),
  
  -- Additional info
  remarks TEXT,
  satellite_image_url TEXT,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_updates_typhoon_id ON typhoon_updates(typhoon_id);
CREATE INDEX idx_updates_bulletin_time ON typhoon_updates(bulletin_time DESC);

-- -----------------------------------------------------
-- Table: affected_areas
-- Areas affected by typhoons
-- -----------------------------------------------------
CREATE TABLE affected_areas (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  typhoon_id UUID NOT NULL REFERENCES typhoons(id) ON DELETE CASCADE,
  
  -- Location
  region VARCHAR(100),
  province VARCHAR(100),
  municipality VARCHAR(100),
  barangay VARCHAR(100),
  
  -- Signal level for this area
  signal_level signal_level_enum,
  
  -- Timestamps
  signal_raised_at TIMESTAMP WITH TIME ZONE,
  signal_lowered_at TIMESTAMP WITH TIME ZONE,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_affected_typhoon_id ON affected_areas(typhoon_id);
CREATE INDEX idx_affected_province ON affected_areas(province);
CREATE INDEX idx_affected_municipality ON affected_areas(municipality);

-- -----------------------------------------------------
-- Table: satellite_images
-- Store satellite image references
-- -----------------------------------------------------
CREATE TABLE satellite_images (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  typhoon_id UUID REFERENCES typhoons(id) ON DELETE SET NULL,
  
  image_url TEXT NOT NULL,
  image_type VARCHAR(50) DEFAULT 'himawari-8',  -- himawari-8, colored, infrared, etc.
  capture_time TIMESTAMP WITH TIME ZONE,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_satellite_typhoon_id ON satellite_images(typhoon_id);
CREATE INDEX idx_satellite_capture_time ON satellite_images(capture_time DESC);

-- =====================================================
-- ANALYTICS VIEWS
-- =====================================================

-- -----------------------------------------------------
-- View: typhoon_analytics_summary
-- Summary statistics for dashboard
-- -----------------------------------------------------
CREATE OR REPLACE VIEW typhoon_analytics_summary AS
SELECT
  COUNT(*) AS total_typhoons,
  COUNT(*) FILTER (WHERE created_at >= NOW() - INTERVAL '12 months') AS typhoons_last_12_months,
  ROUND(COUNT(*)::DECIMAL / 12, 2) AS average_per_month,
  COUNT(*) FILTER (WHERE intensity = 'Super Typhoon') AS super_typhoons,
  COUNT(*) FILTER (WHERE intensity = 'Typhoon') AS typhoons,
  COUNT(*) FILTER (WHERE signal_level = '5') AS signal_5_count,
  COUNT(*) FILTER (WHERE signal_level = '4') AS signal_4_count,
  COUNT(*) FILTER (WHERE signal_level = '3') AS signal_3_count,
  MAX(max_wind_speed_kmh) AS max_recorded_wind_speed,
  MIN(central_pressure_hpa) AS lowest_recorded_pressure
FROM typhoons
WHERE status IN ('inactive', 'historical');

-- -----------------------------------------------------
-- View: monthly_typhoon_distribution
-- Monthly distribution for charts
-- -----------------------------------------------------
CREATE OR REPLACE VIEW monthly_typhoon_distribution AS
SELECT
  TO_CHAR(created_at, 'Mon') AS month,
  EXTRACT(MONTH FROM created_at)::INTEGER AS month_number,
  COUNT(*) AS count
FROM typhoons
WHERE created_at >= NOW() - INTERVAL '12 months'
GROUP BY TO_CHAR(created_at, 'Mon'), EXTRACT(MONTH FROM created_at)
ORDER BY month_number;

-- -----------------------------------------------------
-- View: signal_level_distribution
-- Signal level distribution for pie charts
-- -----------------------------------------------------
CREATE OR REPLACE VIEW signal_level_distribution AS
SELECT
  signal_level::TEXT AS signal_level,
  COUNT(*) AS count
FROM typhoons
WHERE signal_level IS NOT NULL
GROUP BY signal_level
ORDER BY signal_level;

-- -----------------------------------------------------
-- View: intensity_distribution
-- Intensity distribution for charts
-- -----------------------------------------------------
CREATE OR REPLACE VIEW intensity_distribution AS
SELECT
  intensity::TEXT AS intensity,
  COUNT(*) AS count
FROM typhoons
GROUP BY intensity
ORDER BY 
  CASE intensity
    WHEN 'Super Typhoon' THEN 1
    WHEN 'Typhoon' THEN 2
    WHEN 'Severe Tropical Storm' THEN 3
    WHEN 'Tropical Storm' THEN 4
    WHEN 'Tropical Depression' THEN 5
  END;

-- -----------------------------------------------------
-- View: active_typhoons
-- Currently active typhoons
-- -----------------------------------------------------
CREATE OR REPLACE VIEW active_typhoons AS
SELECT
  t.*,
  (
    SELECT json_agg(f ORDER BY f.forecast_hours)
    FROM typhoon_forecasts f
    WHERE f.typhoon_id = t.id
  ) AS forecasts
FROM typhoons t
WHERE t.status = 'active'
ORDER BY t.updated_at DESC;

-- =====================================================
-- FUNCTIONS
-- =====================================================

-- -----------------------------------------------------
-- Function: Update updated_at timestamp
-- -----------------------------------------------------
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to tables
CREATE TRIGGER update_typhoons_updated_at
  BEFORE UPDATE ON typhoons
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_affected_areas_updated_at
  BEFORE UPDATE ON affected_areas
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- -----------------------------------------------------
-- Function: Get typhoon analytics for a period
-- -----------------------------------------------------
CREATE OR REPLACE FUNCTION get_typhoon_analytics(months_back INTEGER DEFAULT 12)
RETURNS JSON AS $$
DECLARE
  result JSON;
BEGIN
  SELECT json_build_object(
    'total_typhoons', COUNT(*),
    'average_per_month', ROUND(COUNT(*)::DECIMAL / months_back, 2),
    'monthly_distribution', (
      SELECT json_agg(json_build_object('month', month, 'count', count))
      FROM (
        SELECT
          TO_CHAR(created_at, 'Mon') AS month,
          COUNT(*) AS count
        FROM typhoons
        WHERE created_at >= NOW() - (months_back || ' months')::INTERVAL
        GROUP BY TO_CHAR(created_at, 'Mon'), EXTRACT(MONTH FROM created_at)
        ORDER BY EXTRACT(MONTH FROM created_at)
      ) monthly
    ),
    'signal_level_distribution', (
      SELECT json_agg(json_build_object('signal_level', signal_level::TEXT, 'count', count))
      FROM (
        SELECT signal_level, COUNT(*) AS count
        FROM typhoons
        WHERE created_at >= NOW() - (months_back || ' months')::INTERVAL
          AND signal_level IS NOT NULL
        GROUP BY signal_level
        ORDER BY signal_level
      ) signals
    ),
    'intensity_distribution', (
      SELECT json_agg(json_build_object('intensity', intensity::TEXT, 'count', count))
      FROM (
        SELECT intensity, COUNT(*) AS count
        FROM typhoons
        WHERE created_at >= NOW() - (months_back || ' months')::INTERVAL
        GROUP BY intensity
      ) intensities
    )
  ) INTO result
  FROM typhoons
  WHERE created_at >= NOW() - (months_back || ' months')::INTERVAL;
  
  RETURN result;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- ROW LEVEL SECURITY (RLS)
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE typhoons ENABLE ROW LEVEL SECURITY;
ALTER TABLE typhoon_forecasts ENABLE ROW LEVEL SECURITY;
ALTER TABLE typhoon_updates ENABLE ROW LEVEL SECURITY;
ALTER TABLE affected_areas ENABLE ROW LEVEL SECURITY;
ALTER TABLE satellite_images ENABLE ROW LEVEL SECURITY;

-- Public read access for all typhoon data (public safety information)
CREATE POLICY "Public read access for typhoons"
  ON typhoons FOR SELECT
  TO public
  USING (true);

CREATE POLICY "Public read access for forecasts"
  ON typhoon_forecasts FOR SELECT
  TO public
  USING (true);

CREATE POLICY "Public read access for updates"
  ON typhoon_updates FOR SELECT
  TO public
  USING (true);

CREATE POLICY "Public read access for affected areas"
  ON affected_areas FOR SELECT
  TO public
  USING (true);

CREATE POLICY "Public read access for satellite images"
  ON satellite_images FOR SELECT
  TO public
  USING (true);

-- Admin write access (authenticated users with admin role)
-- Note: You'll need to set up a custom claim or use a profiles table for admin role

CREATE POLICY "Admin insert for typhoons"
  ON typhoons FOR INSERT
  TO authenticated
  WITH CHECK (true);  -- Add role check: (auth.jwt() ->> 'role' = 'admin')

CREATE POLICY "Admin update for typhoons"
  ON typhoons FOR UPDATE
  TO authenticated
  USING (true);  -- Add role check: (auth.jwt() ->> 'role' = 'admin')

CREATE POLICY "Admin delete for typhoons"
  ON typhoons FOR DELETE
  TO authenticated
  USING (true);  -- Add role check: (auth.jwt() ->> 'role' = 'admin')

-- Similar policies for other tables...
CREATE POLICY "Admin insert for forecasts"
  ON typhoon_forecasts FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Admin update for forecasts"
  ON typhoon_forecasts FOR UPDATE
  TO authenticated
  USING (true);

CREATE POLICY "Admin insert for updates"
  ON typhoon_updates FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Admin insert for affected_areas"
  ON affected_areas FOR INSERT
  TO authenticated
  WITH CHECK (true);

CREATE POLICY "Admin update for affected_areas"
  ON affected_areas FOR UPDATE
  TO authenticated
  USING (true);

CREATE POLICY "Admin insert for satellite_images"
  ON satellite_images FOR INSERT
  TO authenticated
  WITH CHECK (true);

-- =====================================================
-- SAMPLE DATA (for testing)
-- =====================================================

-- Insert sample historical typhoons
INSERT INTO typhoons (local_name, international_name, signal_level, intensity, max_wind_speed_kmh, central_pressure_hpa, latitude, longitude, position_description, movement_direction, movement_speed_kmh, status, created_at) VALUES
('Odette', 'Rai', '4', 'Super Typhoon', 195, 955, 10.1, 124.6, 'Central Visayas', 'West', 20, 'historical', '2021-12-16'),
('Rolly', 'Goni', '5', 'Super Typhoon', 225, 920, 13.4, 123.8, 'Bicol Region', 'West-Northwest', 25, 'historical', '2020-11-01'),
('Ulysses', 'Vamco', '3', 'Typhoon', 140, 975, 15.2, 121.4, 'Metro Manila', 'West', 15, 'historical', '2020-11-11'),
('Yolanda', 'Haiyan', '4', 'Super Typhoon', 315, 895, 11.3, 124.1, 'Eastern Visayas', 'West-Northwest', 35, 'historical', '2013-11-08'),
('Milenyo', 'Xangsane', '3', 'Typhoon', 165, 945, 14.8, 121.5, 'Luzon', 'West', 18, 'historical', '2006-09-28');

-- Insert a sample active typhoon
INSERT INTO typhoons (local_name, international_name, signal_level, intensity, max_wind_speed_kmh, central_pressure_hpa, latitude, longitude, position_description, movement_direction, movement_speed_kmh, bulletin_number, status, created_at) VALUES
('Carina', 'Gaemi', '3', 'Severe Tropical Storm', 185, 960, 15.2, 120.5, 'East of Luzon', 'West', 15, 5, 'active', NOW());

-- Get the active typhoon ID for forecasts
DO $$
DECLARE
  active_typhoon_id UUID;
BEGIN
  SELECT id INTO active_typhoon_id FROM typhoons WHERE local_name = 'Carina' AND status = 'active' LIMIT 1;
  
  -- Insert forecast data for active typhoon
  INSERT INTO typhoon_forecasts (typhoon_id, forecast_hours, latitude, longitude, position_description, predicted_intensity) VALUES
  (active_typhoon_id, 24, 16.0, 119.0, 'West Philippine Sea', 'Typhoon'),
  (active_typhoon_id, 48, 17.5, 117.5, 'South China Sea', 'Typhoon'),
  (active_typhoon_id, 72, 19.0, 116.0, 'Moving away from PAR', 'Severe Tropical Storm');
END $$;

-- =====================================================
-- COMMENTS
-- =====================================================

COMMENT ON TABLE typhoons IS 'Main table storing all typhoon records (active, inactive, and historical)';
COMMENT ON TABLE typhoon_forecasts IS 'Forecast track points for each typhoon (24h, 48h, 72h predictions)';
COMMENT ON TABLE typhoon_updates IS 'Historical updates/bulletins for tracking typhoon progression';
COMMENT ON TABLE affected_areas IS 'Geographic areas affected by typhoons with signal levels';
COMMENT ON TABLE satellite_images IS 'Satellite imagery references for typhoons';
COMMENT ON VIEW active_typhoons IS 'View showing currently active typhoons with their forecasts';
COMMENT ON FUNCTION get_typhoon_analytics IS 'Returns JSON analytics data for a specified period';
