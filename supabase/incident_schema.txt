-- =====================================================
-- DISASTER MANAGEMENT SYSTEM - SUPABASE SQL SCHEMA
-- =====================================================
-- This schema supports a comprehensive disaster/typhoon 
-- management application with incident reporting, 
-- community validation, and admin features
-- =====================================================

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis"; -- For geospatial data

-- =====================================================
-- 1. USERS TABLE
-- =====================================================
-- Extends Supabase auth.users with application-specific fields
CREATE TABLE public.users (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT,
    phone TEXT,
    is_admin BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for users
CREATE INDEX idx_users_email ON public.users(email);
CREATE INDEX idx_users_is_admin ON public.users(is_admin);

-- =====================================================
-- 2. INCIDENTS TABLE
-- =====================================================
-- Main table for incident/disaster reports
CREATE TABLE public.incidents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Reporter Information
    reporter_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    reporter_name TEXT NOT NULL,
    reporter_phone TEXT,
    reporter_email TEXT,
    
    -- Incident Details
    incident_type TEXT NOT NULL CHECK (incident_type IN (
        'Flooding', 
        'Landslide', 
        'Storm Surge', 
        'Fire', 
        'Road Accident', 
        'Building Collapse', 
        'Power Outage', 
        'Medical Emergency', 
        'Typhoon Damage', 
        'Other'
    )),
    description TEXT NOT NULL,
    
    -- Location Data
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    location_accuracy DECIMAL(10, 2), -- GPS accuracy in meters
    location_point GEOGRAPHY(POINT, 4326), -- PostGIS point for spatial queries
    address TEXT,
    
    -- Timing
    incident_date DATE NOT NULL,
    incident_time TIME NOT NULL,
    reported_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Status Management
    status TEXT DEFAULT 'new' CHECK (status IN ('new', 'in-progress', 'resolved')),
    priority TEXT DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
    
    -- Admin Fields
    internal_notes TEXT,
    assigned_to UUID REFERENCES public.users(id) ON DELETE SET NULL,
    resolved_at TIMESTAMPTZ,
    resolved_by UUID REFERENCES public.users(id) ON DELETE SET NULL,
    
    -- Validation Tracking
    validation_count INTEGER DEFAULT 0,
    is_verified BOOLEAN DEFAULT FALSE,
    
    -- Metadata
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Soft delete
    deleted_at TIMESTAMPTZ
);

-- Indexes for incidents
CREATE INDEX idx_incidents_reporter_id ON public.incidents(reporter_id);
CREATE INDEX idx_incidents_status ON public.incidents(status);
CREATE INDEX idx_incidents_incident_type ON public.incidents(incident_type);
CREATE INDEX idx_incidents_reported_at ON public.incidents(reported_at DESC);
CREATE INDEX idx_incidents_incident_date ON public.incidents(incident_date DESC);
CREATE INDEX idx_incidents_deleted_at ON public.incidents(deleted_at);
CREATE INDEX idx_incidents_location ON public.incidents USING GIST(location_point);

-- Function to automatically create PostGIS point from lat/lng
CREATE OR REPLACE FUNCTION update_incident_location_point()
RETURNS TRIGGER AS $$
BEGIN
    NEW.location_point = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER incidents_location_point_trigger
    BEFORE INSERT OR UPDATE OF latitude, longitude ON public.incidents
    FOR EACH ROW
    EXECUTE FUNCTION update_incident_location_point();

-- =====================================================
-- 3. INCIDENT IMAGES TABLE
-- =====================================================
-- Stores images associated with incident reports
CREATE TABLE public.incident_images (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    incident_id UUID NOT NULL REFERENCES public.incidents(id) ON DELETE CASCADE,
    
    -- Image Data
    image_url TEXT NOT NULL, -- URL to stored image (Supabase Storage)
    image_data TEXT, -- Base64 encoded image data (optional, for offline sync)
    file_name TEXT,
    file_size INTEGER, -- Size in bytes
    mime_type TEXT DEFAULT 'image/jpeg',
    
    -- Image Metadata
    original_size INTEGER,
    compression_ratio DECIMAL(5, 2),
    width INTEGER,
    height INTEGER,
    
    -- Timestamps
    uploaded_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for incident_images
CREATE INDEX idx_incident_images_incident_id ON public.incident_images(incident_id);
CREATE INDEX idx_incident_images_uploaded_at ON public.incident_images(uploaded_at DESC);

-- =====================================================
-- 4. INCIDENT VALIDATIONS TABLE
-- =====================================================
-- Community-driven incident verification/confirmation
CREATE TABLE public.incident_validations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    incident_id UUID NOT NULL REFERENCES public.incidents(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
    
    -- Validation Details
    validation_type TEXT NOT NULL CHECK (validation_type IN ('confirm', 'dispute', 'update')),
    comment TEXT,
    confidence_level TEXT CHECK (confidence_level IN ('low', 'medium', 'high')),
    
    -- Location verification (user was near incident location)
    validator_latitude DECIMAL(10, 8),
    validator_longitude DECIMAL(11, 8),
    distance_from_incident DECIMAL(10, 2), -- Distance in meters
    
    -- Timestamps
    validated_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    
    -- Ensure one validation per user per incident
    UNIQUE(incident_id, user_id)
);

-- Indexes for incident_validations
CREATE INDEX idx_incident_validations_incident_id ON public.incident_validations(incident_id);
CREATE INDEX idx_incident_validations_user_id ON public.incident_validations(user_id);
CREATE INDEX idx_incident_validations_type ON public.incident_validations(validation_type);

-- Function to update incident validation count
CREATE OR REPLACE FUNCTION update_incident_validation_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.incidents 
        SET validation_count = validation_count + 1,
            updated_at = NOW()
        WHERE id = NEW.incident_id;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.incidents 
        SET validation_count = GREATEST(0, validation_count - 1),
            updated_at = NOW()
        WHERE id = OLD.incident_id;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER incident_validations_count_trigger
    AFTER INSERT OR DELETE ON public.incident_validations
    FOR EACH ROW
    EXECUTE FUNCTION update_incident_validation_count();

-- =====================================================
-- 5. HOTLINES TABLE
-- =====================================================
-- Emergency contact numbers and hotlines
CREATE TABLE public.hotlines (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Hotline Details
    label TEXT NOT NULL,
    number TEXT NOT NULL,
    category TEXT NOT NULL CHECK (category IN (
        'emergency', 
        'police', 
        'fire', 
        'medical', 
        'rescue',
        'disaster',
        'local', 
        'social',
        'government',
        'other'
    )),
    
    -- Additional Info
    description TEXT,
    availability TEXT DEFAULT '24/7',
    is_active BOOLEAN DEFAULT TRUE,
    display_order INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for hotlines
CREATE INDEX idx_hotlines_category ON public.hotlines(category);
CREATE INDEX idx_hotlines_is_active ON public.hotlines(is_active);
CREATE INDEX idx_hotlines_display_order ON public.hotlines(display_order);

-- =====================================================
-- 6. FACILITY LOCATIONS TABLE
-- =====================================================
-- Evacuation centers, hospitals, police stations, etc.
CREATE TABLE public.facility_locations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Facility Type
    type TEXT NOT NULL CHECK (type IN (
        'evacuation', 
        'hospital', 
        'police', 
        'fire', 
        'government',
        'relief',
        'shelter',
        'other'
    )),
    
    -- Basic Information
    name TEXT NOT NULL,
    address TEXT NOT NULL,
    
    -- Location Data
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    location_point GEOGRAPHY(POINT, 4326),
    
    -- Facility Details
    capacity TEXT, -- e.g., "500 persons", "100 beds"
    services TEXT, -- e.g., "24/7 Emergency, Surgery"
    hotline TEXT,
    email TEXT,
    website TEXT,
    
    -- Status
    is_active BOOLEAN DEFAULT TRUE,
    is_available BOOLEAN DEFAULT TRUE,
    current_occupancy INTEGER,
    
    -- Additional Info
    description TEXT,
    operating_hours TEXT,
    amenities TEXT[], -- Array of amenities
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for facility_locations
CREATE INDEX idx_facility_locations_type ON public.facility_locations(type);
CREATE INDEX idx_facility_locations_is_active ON public.facility_locations(is_active);
CREATE INDEX idx_facility_locations_is_available ON public.facility_locations(is_available);
CREATE INDEX idx_facility_locations_location ON public.facility_locations USING GIST(location_point);

-- Function to update facility location point
CREATE OR REPLACE FUNCTION update_facility_location_point()
RETURNS TRIGGER AS $$
BEGIN
    NEW.location_point = ST_SetSRID(ST_MakePoint(NEW.longitude, NEW.latitude), 4326)::geography;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER facility_locations_point_trigger
    BEFORE INSERT OR UPDATE OF latitude, longitude ON public.facility_locations
    FOR EACH ROW
    EXECUTE FUNCTION update_facility_location_point();

-- =====================================================
-- 7. TYPHOON STATUS TABLE
-- =====================================================
-- Real-time typhoon tracking and status
CREATE TABLE public.typhoon_status (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Typhoon Identity
    name TEXT NOT NULL, -- International name
    local_name TEXT, -- Philippine/Local name
    year INTEGER DEFAULT EXTRACT(YEAR FROM NOW()),
    
    -- Current Status
    is_active BOOLEAN DEFAULT TRUE,
    
    -- Position & Movement
    current_position TEXT, -- e.g., "15.5°N, 125.2°E"
    position_latitude DECIMAL(10, 8),
    position_longitude DECIMAL(11, 8),
    movement TEXT, -- e.g., "West Northwest at 20 km/h"
    
    -- Intensity
    intensity TEXT, -- e.g., "Severe Tropical Storm", "Typhoon"
    signal_level INTEGER DEFAULT 0 CHECK (signal_level >= 0 AND signal_level <= 5),
    max_wind_speed TEXT, -- e.g., "120 km/h"
    pressure TEXT, -- e.g., "985 mb"
    
    -- Media
    satellite_image_url TEXT,
    radar_image_url TEXT,
    
    -- Administrative
    last_updated_by UUID REFERENCES public.users(id),
    
    -- Timestamps
    issued_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for typhoon_status
CREATE INDEX idx_typhoon_status_is_active ON public.typhoon_status(is_active);
CREATE INDEX idx_typhoon_status_year ON public.typhoon_status(year DESC);
CREATE INDEX idx_typhoon_status_signal_level ON public.typhoon_status(signal_level DESC);
CREATE INDEX idx_typhoon_status_issued_at ON public.typhoon_status(issued_at DESC);

-- =====================================================
-- 8. TYPHOON WARNINGS TABLE
-- =====================================================
-- Bulletins and warnings for typhoons
CREATE TABLE public.typhoon_warnings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    typhoon_id UUID NOT NULL REFERENCES public.typhoon_status(id) ON DELETE CASCADE,
    
    -- Warning Details
    warning_text TEXT NOT NULL,
    warning_type TEXT CHECK (warning_type IN ('advisory', 'alert', 'bulletin', 'forecast')),
    severity TEXT CHECK (severity IN ('info', 'low', 'medium', 'high', 'critical')),
    
    -- Affected Areas
    affected_areas TEXT[], -- Array of locations
    
    -- Display Order
    display_order INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for typhoon_warnings
CREATE INDEX idx_typhoon_warnings_typhoon_id ON public.typhoon_warnings(typhoon_id);
CREATE INDEX idx_typhoon_warnings_display_order ON public.typhoon_warnings(display_order);

-- =====================================================
-- 9. TYPHOON FORECAST TABLE
-- =====================================================
-- Forecast track points for typhoons
CREATE TABLE public.typhoon_forecast (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    typhoon_id UUID NOT NULL REFERENCES public.typhoon_status(id) ON DELETE CASCADE,
    
    -- Forecast Details
    forecast_time TEXT NOT NULL, -- e.g., "12h", "24h", "48h"
    forecast_hours INTEGER, -- Numeric hours ahead
    position TEXT NOT NULL,
    position_latitude DECIMAL(10, 8),
    position_longitude DECIMAL(11, 8),
    intensity TEXT,
    max_wind_speed TEXT,
    
    -- Display Order
    display_order INTEGER DEFAULT 0,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for typhoon_forecast
CREATE INDEX idx_typhoon_forecast_typhoon_id ON public.typhoon_forecast(typhoon_id);
CREATE INDEX idx_typhoon_forecast_hours ON public.typhoon_forecast(forecast_hours);
CREATE INDEX idx_typhoon_forecast_display_order ON public.typhoon_forecast(display_order);

-- =====================================================
-- 10. ACTIVITY LOG TABLE
-- =====================================================
-- Audit trail for admin actions
CREATE TABLE public.activity_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Actor
    user_id UUID REFERENCES public.users(id) ON DELETE SET NULL,
    user_email TEXT,
    
    -- Action Details
    action TEXT NOT NULL, -- e.g., "incident_status_changed", "hotline_created"
    entity_type TEXT NOT NULL, -- e.g., "incident", "hotline", "location"
    entity_id UUID,
    
    -- Changes
    old_value JSONB,
    new_value JSONB,
    
    -- Context
    ip_address INET,
    user_agent TEXT,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for activity_log
CREATE INDEX idx_activity_log_user_id ON public.activity_log(user_id);
CREATE INDEX idx_activity_log_entity_type ON public.activity_log(entity_type);
CREATE INDEX idx_activity_log_entity_id ON public.activity_log(entity_id);
CREATE INDEX idx_activity_log_created_at ON public.activity_log(created_at DESC);

-- =====================================================
-- 11. NOTIFICATIONS TABLE
-- =====================================================
-- System notifications for users
CREATE TABLE public.notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Recipient
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE,
    
    -- Notification Details
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT CHECK (type IN ('info', 'warning', 'alert', 'success', 'incident')),
    
    -- Related Entity
    related_entity_type TEXT,
    related_entity_id UUID,
    
    -- Status
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMPTZ,
    
    -- Timestamps
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Indexes for notifications
CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_is_read ON public.notifications(is_read);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at DESC);

-- =====================================================
-- FUNCTIONS & TRIGGERS
-- =====================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply updated_at trigger to all relevant tables
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON public.users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_incidents_updated_at
    BEFORE UPDATE ON public.incidents
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_hotlines_updated_at
    BEFORE UPDATE ON public.hotlines
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_facility_locations_updated_at
    BEFORE UPDATE ON public.facility_locations
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_typhoon_status_updated_at
    BEFORE UPDATE ON public.typhoon_status
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- =====================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- =====================================================

-- Enable RLS on all tables
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incidents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incident_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.incident_validations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.hotlines ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.facility_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.typhoon_status ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.typhoon_warnings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.typhoon_forecast ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- USERS POLICIES
-- =====================================================

-- Users can read their own data
CREATE POLICY "Users can view own profile"
    ON public.users FOR SELECT
    USING (auth.uid() = id);

-- Users can update their own data
CREATE POLICY "Users can update own profile"
    ON public.users FOR UPDATE
    USING (auth.uid() = id);

-- Admins can view all users
CREATE POLICY "Admins can view all users"
    ON public.users FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- INCIDENTS POLICIES
-- =====================================================

-- Anyone can view non-deleted incidents (public access)
CREATE POLICY "Anyone can view incidents"
    ON public.incidents FOR SELECT
    USING (deleted_at IS NULL);

-- Authenticated users can create incidents
CREATE POLICY "Authenticated users can create incidents"
    ON public.incidents FOR INSERT
    WITH CHECK (auth.uid() IS NOT NULL OR TRUE); -- Allow anonymous reports too

-- Users can update their own incidents
CREATE POLICY "Users can update own incidents"
    ON public.incidents FOR UPDATE
    USING (reporter_id = auth.uid());

-- Admins can update any incident
CREATE POLICY "Admins can update any incident"
    ON public.incidents FOR UPDATE
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- Admins can delete incidents
CREATE POLICY "Admins can delete incidents"
    ON public.incidents FOR DELETE
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- INCIDENT IMAGES POLICIES
-- =====================================================

-- Anyone can view incident images
CREATE POLICY "Anyone can view incident images"
    ON public.incident_images FOR SELECT
    USING (TRUE);

-- Users can insert images for their incidents
CREATE POLICY "Users can insert incident images"
    ON public.incident_images FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.incidents
            WHERE id = incident_id 
            AND (reporter_id = auth.uid() OR reporter_id IS NULL)
        )
    );

-- =====================================================
-- INCIDENT VALIDATIONS POLICIES
-- =====================================================

-- Anyone can view validations
CREATE POLICY "Anyone can view validations"
    ON public.incident_validations FOR SELECT
    USING (TRUE);

-- Authenticated users can create validations
CREATE POLICY "Users can create validations"
    ON public.incident_validations FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can delete their own validations
CREATE POLICY "Users can delete own validations"
    ON public.incident_validations FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- HOTLINES POLICIES
-- =====================================================

-- Anyone can view active hotlines (public access)
CREATE POLICY "Anyone can view hotlines"
    ON public.hotlines FOR SELECT
    USING (is_active = TRUE);

-- Admins can manage hotlines
CREATE POLICY "Admins can manage hotlines"
    ON public.hotlines FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- FACILITY LOCATIONS POLICIES
-- =====================================================

-- Anyone can view active locations (public access)
CREATE POLICY "Anyone can view facility locations"
    ON public.facility_locations FOR SELECT
    USING (is_active = TRUE);

-- Admins can manage locations
CREATE POLICY "Admins can manage locations"
    ON public.facility_locations FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- TYPHOON STATUS POLICIES
-- =====================================================

-- Anyone can view active typhoon status (public access)
CREATE POLICY "Anyone can view typhoon status"
    ON public.typhoon_status FOR SELECT
    USING (TRUE);

-- Admins can manage typhoon status
CREATE POLICY "Admins can manage typhoon status"
    ON public.typhoon_status FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- TYPHOON WARNINGS & FORECAST POLICIES
-- =====================================================

-- Anyone can view warnings and forecasts
CREATE POLICY "Anyone can view typhoon warnings"
    ON public.typhoon_warnings FOR SELECT
    USING (TRUE);

CREATE POLICY "Anyone can view typhoon forecast"
    ON public.typhoon_forecast FOR SELECT
    USING (TRUE);

-- Admins can manage warnings and forecasts
CREATE POLICY "Admins can manage typhoon warnings"
    ON public.typhoon_warnings FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

CREATE POLICY "Admins can manage typhoon forecast"
    ON public.typhoon_forecast FOR ALL
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- NOTIFICATIONS POLICIES
-- =====================================================

-- Users can view their own notifications
CREATE POLICY "Users can view own notifications"
    ON public.notifications FOR SELECT
    USING (auth.uid() = user_id);

-- Users can update their own notifications (mark as read)
CREATE POLICY "Users can update own notifications"
    ON public.notifications FOR UPDATE
    USING (auth.uid() = user_id);

-- Admins can create notifications
CREATE POLICY "Admins can create notifications"
    ON public.notifications FOR INSERT
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- ACTIVITY LOG POLICIES
-- =====================================================

-- Only admins can view activity log
CREATE POLICY "Admins can view activity log"
    ON public.activity_log FOR SELECT
    USING (
        EXISTS (
            SELECT 1 FROM public.users
            WHERE id = auth.uid() AND is_admin = TRUE
        )
    );

-- =====================================================
-- HELPER VIEWS
-- =====================================================

-- View for incidents with validation counts
CREATE OR REPLACE VIEW public.incidents_with_stats AS
SELECT 
    i.*,
    COUNT(DISTINCT iv.id) FILTER (WHERE iv.validation_type = 'confirm') as confirmations,
    COUNT(DISTINCT iv.id) FILTER (WHERE iv.validation_type = 'dispute') as disputes,
    COUNT(DISTINCT img.id) as image_count,
    CASE 
        WHEN COUNT(DISTINCT iv.id) FILTER (WHERE iv.validation_type = 'confirm') >= 3 
        THEN TRUE 
        ELSE FALSE 
    END as is_community_verified
FROM public.incidents i
LEFT JOIN public.incident_validations iv ON i.id = iv.incident_id
LEFT JOIN public.incident_images img ON i.id = img.incident_id
WHERE i.deleted_at IS NULL
GROUP BY i.id;

-- View for nearby incidents (within 5km)
CREATE OR REPLACE FUNCTION public.get_nearby_incidents(
    lat DECIMAL,
    lng DECIMAL,
    radius_km DECIMAL DEFAULT 5
)
RETURNS TABLE (
    id UUID,
    incident_type TEXT,
    description TEXT,
    latitude DECIMAL,
    longitude DECIMAL,
    distance_km DECIMAL,
    reported_at TIMESTAMPTZ,
    status TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        i.id,
        i.incident_type,
        i.description,
        i.latitude,
        i.longitude,
        (ST_Distance(
            i.location_point,
            ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography
        ) / 1000)::DECIMAL as distance_km,
        i.reported_at,
        i.status
    FROM public.incidents i
    WHERE i.deleted_at IS NULL
    AND ST_DWithin(
        i.location_point,
        ST_SetSRID(ST_MakePoint(lng, lat), 4326)::geography,
        radius_km * 1000
    )
    ORDER BY distance_km;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- SAMPLE DATA (Optional - for testing)
-- =====================================================

-- Insert sample hotlines
INSERT INTO public.hotlines (label, number, category, description) VALUES
('MDRRMO Emergency', '911', 'emergency', '24/7 Municipal Disaster Risk Reduction'),
('PNP Hotline', '117', 'police', 'Philippine National Police'),
('BFP Fire Emergency', '160', 'fire', 'Bureau of Fire Protection'),
('Red Cross', '143', 'medical', 'Philippine Red Cross Emergency'),
('PAGASA Weather', '(02) 8926-1392', 'disaster', 'Weather updates and warnings');

-- =====================================================
-- END OF SCHEMA
-- =====================================================

-- Grant permissions (adjust as needed for your use case)
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO authenticated, anon;
