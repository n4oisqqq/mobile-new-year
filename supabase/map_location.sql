<analysis>
### Analysis of Interactive Map and Related Components

I have analyzed the `InteractiveMap.jsx`, `ReportIncident.jsx`, and `IncidentValidation.jsx` files. The application revolves around disaster management, featuring facility mapping and incident reporting.

#### Key Entities Identified:

1.  **Facilities** (from `InteractiveMap.jsx`)
    *   Used to display markers on the map for Evacuation Centers, Hospitals, Police, and Government buildings.
    *   Currently uses static data in the frontend.
    *   **Fields**: `id`, `type` (evacuation, hospital, police, government), `name`, `address`, `latitude`, `longitude`, `capacity`, `hotline`, `services`.

2.  **Incidents** (from `ReportIncident.jsx`)
    *   User-submitted reports of disasters (Flooding, Landslide, etc.).
    *   **Fields**: `id`, `type`, `description`, `reporter_name`, `reporter_phone`, `latitude`, `longitude`, `status` (pending/verified), `images` (stored as JSON array of URLs/metadata), `created_at`.

3.  **Incident Validations** (from `IncidentValidation.jsx`)
    *   Community validation (upvotes/confirmations) of reported incidents.
    *   **Fields**: `id`, `incident_id`, `user_id`, `created_at`.

#### Proposed Supabase (PostgreSQL) Schema

This schema includes tables, indexes, and Row Level Security (RLS) policies to secure the data.

</analysis>

<implementation_plan>
I will generate the SQL schema.
</implementation_plan>

Here is the complete SQL schema optimized for Supabase/PostgreSQL.

```sql
-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ==========================================
-- 1. FACILITIES TABLE (Interactive Map)
-- ==========================================
CREATE TABLE facilities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    type TEXT NOT NULL CHECK (type IN ('evacuation', 'hospital', 'police', 'government')),
    name TEXT NOT NULL,
    address TEXT NOT NULL,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    capacity TEXT, -- Stored as text to match "Capacity: 300 persons" format
    hotline TEXT,
    services TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Index for faster filtering by type
CREATE INDEX idx_facilities_type ON facilities(type);

-- RLS Policies for Facilities
ALTER TABLE facilities ENABLE ROW LEVEL SECURITY;

-- Allow public read access (Map is public)
CREATE POLICY "Allow public read access on facilities"
ON facilities FOR SELECT TO public USING (true);

-- Allow authenticated admins to insert/update (Adjust logic as needed)
-- Assuming a generic 'authenticated' role for now
CREATE POLICY "Allow authenticated insert on facilities"
ON facilities FOR INSERT TO authenticated WITH CHECK (true);

-- ==========================================
-- 2. INCIDENTS TABLE (Reporting System)
-- ==========================================
CREATE TABLE incidents (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    type TEXT NOT NULL, -- e.g., 'Flooding', 'Landslide'
    description TEXT,
    reporter_name TEXT NOT NULL,
    reporter_phone TEXT,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'verified', 'resolved', 'false_report')),
    images JSONB DEFAULT '[]'::jsonb, -- Store image URLs/metadata
    user_id UUID REFERENCES auth.users(id), -- Optional: Link to user if logged in
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Index for filtering by status and type
CREATE INDEX idx_incidents_status ON incidents(status);
CREATE INDEX idx_incidents_type ON incidents(type);

-- RLS Policies for Incidents
ALTER TABLE incidents ENABLE ROW LEVEL SECURITY;

-- Allow public read access (Dashboard/Map view)
CREATE POLICY "Allow public read access on incidents"
ON incidents FOR SELECT TO public USING (true);

-- Allow public to create reports (Anonymous reporting)
CREATE POLICY "Allow public insert on incidents"
ON incidents FOR INSERT TO public WITH CHECK (true);

-- ==========================================
-- 3. INCIDENT VALIDATIONS (Crowdsourcing)
-- ==========================================
CREATE TABLE incident_validations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    incident_id UUID REFERENCES incidents(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES auth.users(id) NOT NULL,
    validation_type TEXT DEFAULT 'confirm' CHECK (validation_type IN ('confirm', 'deny')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(incident_id, user_id) -- One validation per user per incident
);

-- RLS Policies for Validations
ALTER TABLE incident_validations ENABLE ROW LEVEL SECURITY;

-- Allow public read (to count confirmations)
CREATE POLICY "Allow public read access on validations"
ON incident_validations FOR SELECT TO public USING (true);

-- Allow authenticated users to validate
CREATE POLICY "Allow authenticated insert on validations"
ON incident_validations FOR INSERT TO authenticated WITH CHECK (auth.uid() = user_id);

-- Allow users to remove their validation
CREATE POLICY "Allow users to delete own validation"
ON incident_validations FOR DELETE TO authenticated USING (auth.uid() = user_id);

-- ==========================================
-- SEED DATA (From InteractiveMap.jsx)
-- ==========================================
INSERT INTO facilities (type, name, address, latitude, longitude, capacity, hotline) VALUES
('evacuation', 'Pio Duran Evacuation Center', 'Brgy. Poblacion, Pio Duran, Albay', 13.0565, 123.5123, 'Capacity: 300 persons', '0917-772-5016'),
('evacuation', 'Community Hall Evac Center', 'Brgy. Malipo, Pio Duran, Albay', 13.0471, 123.5302, 'Capacity: 200 persons', NULL),
('hospital', 'Pio Duran Memorial District Hospital', 'Brgy. Banawan, Pio Duran, Albay', 13.0602, 123.5209, NULL, '0985-317-1769'),
('hospital', 'Rural Health Unit Pio Duran', 'Brgy. Centro, Pio Duran, Albay', 13.0522, 123.5238, NULL, '0927-943-4663'),
('police', 'PNP - Pio Duran MPS', 'Brgy. Centro, Pio Duran, Albay', 13.0538, 123.5201, NULL, '0998-598-5946'),
('police', 'Maritime Police Substation', 'Coastal Area, Pio Duran, Albay', 13.0421, 123.5159, NULL, '0917-500-2325'),
('government', 'Mayor''s Office', 'Municipal Hall, Pio Duran, Albay', 13.0549, 123.5218, NULL, '0961-690-2026'),
('government', 'MDRRMO Office', 'Municipal Hall Annex, Pio Duran, Albay', 13.0552, 123.5222, NULL, '0917-772-5016'),
('government', 'BFP - Pio Duran Fire Station', 'Brgy. Centro, Pio Duran, Albay', 13.0519, 123.5197, NULL, '0949-889-7134'),
('government', 'PCG - Pio Duran Sub Station', 'Port Area, Pio Duran, Albay', 13.0399, 123.5143, NULL, '0970-667-5457');
```