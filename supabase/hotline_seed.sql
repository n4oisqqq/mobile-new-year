with agencies as (
  insert into public.hotline_agencies (label, category, sort_order)
  values
    ('MDRMMO - Municipal Disaster Risk Reduction Management Office', 'emergency', 10),
    ('PSO - Public Safety Officer', 'police', 20),
    ('Mayor''s Office', 'local', 30),
    ('MSWDO - Municipal Social Welfare and Development Office', 'social', 40),
    ('BFP - Bureau of Fire Protection - Pio Duran Fire Station', 'fire', 50),
    ('PNP - Philippine National Police - Pio Duran MPS', 'police', 60),
    ('Maritime Police', 'police', 70),
    ('BJMP - Bureau of Jail Management and Penology', 'police', 80),
    ('PCG - Philippine Coast Guard - Pio Duran Sub Station', 'police', 90),
    ('RHU - Rural Health Unit Pio Duran', 'medical', 100),
    ('PDMDH - Pio Duran Memorial District Hospital', 'medical', 110)
  on conflict (label) do update
    set category = excluded.category
  returning id, label
)
insert into public.hotline_numbers (agency_id, phone_raw, sort_order, is_primary)
select a.id, n.phone_raw, n.sort_order, n.is_primary
from agencies a
join (
  values
    ('MDRMMO - Municipal Disaster Risk Reduction Management Office', '0917-772-5016', 10, true),
    ('MDRMMO - Municipal Disaster Risk Reduction Management Office', '0966-395-6804', 20, false),

    ('PSO - Public Safety Officer', '0946-743-2735', 10, true),

    ('Mayor''s Office', '0961-690-2026', 10, true),
    ('Mayor''s Office', '0995-072-9306', 20, false),

    ('MSWDO - Municipal Social Welfare and Development Office', '0910-122-8971', 10, true),
    ('MSWDO - Municipal Social Welfare and Development Office', '0919-950-9515', 20, false),

    ('BFP - Bureau of Fire Protection - Pio Duran Fire Station', '0949-889-7134', 10, true),
    ('BFP - Bureau of Fire Protection - Pio Duran Fire Station', '0931-929-3408', 20, false),

    ('PNP - Philippine National Police - Pio Duran MPS', '0998-598-5946', 10, true),

    ('Maritime Police', '0917-500-2325', 10, true),

    ('BJMP - Bureau of Jail Management and Penology', '0936-572-9067', 10, true),

    ('PCG - Philippine Coast Guard - Pio Duran Sub Station', '0970-667-5457', 10, true),

    ('RHU - Rural Health Unit Pio Duran', '0927-943-4663', 10, true),
    ('RHU - Rural Health Unit Pio Duran', '0907-640-7701', 20, false),

    ('PDMDH - Pio Duran Memorial District Hospital', '0985-317-1769', 10, true)
) as n(label, phone_raw, sort_order, is_primary)
  on n.label = a.label
on conflict (agency_id, phone_raw) do nothing;