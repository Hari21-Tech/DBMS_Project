-- ============================================================
-- 02_sample_data.sql — DML: Sample Data Inserts
-- Run after 01_schema.sql
-- NOTE: Triggers will auto-populate Eco_Score and Audit_Log
-- ============================================================

-- ============================================================
-- ORGANIZERS (5 rows)
-- ============================================================
INSERT INTO Organizer VALUES (seq_organizer.NEXTVAL, 'Arjun Mehta',     'arjun.mehta@tiet.ac.in');
INSERT INTO Organizer VALUES (seq_organizer.NEXTVAL, 'Priya Sharma',    'priya.sharma@tiet.ac.in');
INSERT INTO Organizer VALUES (seq_organizer.NEXTVAL, 'Rohan Kapoor',    'rohan.kapoor@tiet.ac.in');
INSERT INTO Organizer VALUES (seq_organizer.NEXTVAL, 'Sneha Bhatia',    'sneha.bhatia@tiet.ac.in');
INSERT INTO Organizer VALUES (seq_organizer.NEXTVAL, 'Vikram Nair',     'vikram.nair@tiet.ac.in');
COMMIT;

-- ============================================================
-- RESOURCE TYPES (6 types — mix of eco and non-eco)
-- ============================================================
INSERT INTO Resource_Type VALUES (seq_resource_type.NEXTVAL, 'Biodegradable Plates', 'Y');
INSERT INTO Resource_Type VALUES (seq_resource_type.NEXTVAL, 'Plastic Cups',         'N');
INSERT INTO Resource_Type VALUES (seq_resource_type.NEXTVAL, 'Solar Lighting',       'Y');
INSERT INTO Resource_Type VALUES (seq_resource_type.NEXTVAL, 'Diesel Generator',     'N');
INSERT INTO Resource_Type VALUES (seq_resource_type.NEXTVAL, 'Cloth Banners',        'Y');
INSERT INTO Resource_Type VALUES (seq_resource_type.NEXTVAL, 'Paper Flyers',         'N');
COMMIT;

-- ============================================================
-- EVENTS (8 events across 2024-2025)
-- ============================================================
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Eco Fest 2024',          DATE '2024-03-15', 500,  1);
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Tech Summit 2024',       DATE '2024-06-20', 800,  2);
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Green Campus Drive',     DATE '2024-09-10', 200,  3);
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Annual Sports Meet',     DATE '2024-11-05', 1200, 4);
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Cultural Night 2025',    DATE '2025-01-25', 600,  1);
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Hackathon Spring 2025',  DATE '2025-02-14', 300,  5);
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Tree Plantation Drive',  DATE '2025-04-22', 150,  3);
INSERT INTO Event VALUES (seq_event.NEXTVAL, 'Alumni Reunion 2025',    DATE '2025-05-01', 400,  2);
COMMIT;

-- ============================================================
-- RESOURCES (events use different mixes of eco/non-eco types)
-- ============================================================
-- Eco Fest (event 1) — mostly eco-friendly
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 1, 1, 600,  520);   -- biodegradable plates
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 1, 3, 50,   45);    -- solar lighting
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 1, 5, 30,   28);    -- cloth banners

-- Tech Summit (event 2) — mixed
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 2, 2, 1000, 950);   -- plastic cups
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 2, 4, 5,    4);     -- diesel generator
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 2, 6, 500,  480);   -- paper flyers

-- Green Campus (event 3) — fully eco
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 3, 1, 250,  200);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 3, 3, 20,   18);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 3, 5, 15,   12);

-- Sports Meet (event 4) — heavy, mixed
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 4, 2, 1500, 1400);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 4, 4, 10,   9);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 4, 6, 800,  750);

-- Cultural Night (event 5) — mixed
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 5, 1, 700,  650);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 5, 4, 3,    3);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 5, 6, 400,  380);

-- Hackathon (event 6) — mostly eco
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 6, 1, 350,  300);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 6, 3, 30,   28);

-- Tree Plantation (event 7) — fully eco
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 7, 1, 200,  150);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 7, 3, 10,   10);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 7, 5, 20,   18);

-- Alumni Reunion (event 8) — non-eco heavy
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 8, 2, 500,  480);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 8, 4, 4,    4);
INSERT INTO Event_Resource VALUES (seq_resource.NEXTVAL, 8, 6, 300,  290);
COMMIT;

-- ============================================================
-- WASTE LOG (triggers will auto-compute eco scores)
-- ============================================================
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 1, 'Food',    80.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 1, 'Plastic', 15.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 2, 'Food',    320.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 2, 'Plastic', 150.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 3, 'Food',    20.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 3, 'Plastic', 5.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 4, 'Food',    600.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 4, 'Plastic', 280.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 4, 'Paper',   120.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 5, 'Food',    180.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 5, 'Plastic', 60.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 6, 'Food',    40.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 6, 'Plastic', 10.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 7, 'Food',    8.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 7, 'Plastic', 2.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 8, 'Food',    160.0);
INSERT INTO Waste_Log VALUES (seq_waste.NEXTVAL, 8, 'Plastic', 90.0);
COMMIT;

-- ============================================================
-- ENERGY LOG (kWh units consumed)
-- ============================================================
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 1, 200.0);
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 2, 850.0);
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 3, 60.0);
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 4, 2200.0);
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 5, 500.0);
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 6, 180.0);
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 7, 30.0);
INSERT INTO Energy_Log VALUES (seq_energy.NEXTVAL, 8, 380.0);
COMMIT;

-- Verify row counts
SELECT 'Organizer'    AS tbl, COUNT(*) AS cnt FROM Organizer    UNION ALL
SELECT 'Event',              COUNT(*)        FROM Event         UNION ALL
SELECT 'Resource_Type',      COUNT(*)        FROM Resource_Type UNION ALL
SELECT 'Event_Resource',     COUNT(*)        FROM Event_Resource UNION ALL
SELECT 'Waste_Log',          COUNT(*)        FROM Waste_Log     UNION ALL
SELECT 'Energy_Log',         COUNT(*)        FROM Energy_Log    UNION ALL
SELECT 'Eco_Score',          COUNT(*)        FROM Eco_Score     UNION ALL
SELECT 'Audit_Log',          COUNT(*)        FROM Audit_Log;
