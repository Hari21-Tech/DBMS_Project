-- ============================================================
-- 03_views_queries.sql — Views and Complex SELECT Queries
-- Run after 02_sample_data.sql
-- ============================================================

-- ============================================================
-- VIEW 1: Event Sustainability Report
-- Joins Event + Organizer + Eco_Score + aggregated waste/energy
-- ============================================================
CREATE OR REPLACE VIEW Event_Sustainability_Report AS
SELECT
    e.event_id,
    e.event_name,
    e.event_date,
    e.participant_count,
    o.name             AS organizer_name,
    NVL(SUM(w.weight), 0)       AS total_waste_kg,
    NVL(el.units_consumed, 0)   AS energy_kwh,
    es.score                    AS eco_score,
    es.category                 AS eco_category
FROM Event e
JOIN Organizer o          ON e.organizer_id = o.organizer_id
LEFT JOIN Waste_Log w     ON e.event_id = w.event_id
LEFT JOIN Energy_Log el   ON e.event_id = el.event_id
LEFT JOIN Eco_Score es    ON e.event_id = es.event_id
GROUP BY e.event_id, e.event_name, e.event_date, e.participant_count,
         o.name, el.units_consumed, es.score, es.category;

-- ============================================================
-- VIEW 2: Resource Eco Compliance Summary
-- Shows % of eco-friendly resources used per event
-- ============================================================
CREATE OR REPLACE VIEW Resource_Eco_Compliance AS
SELECT
    e.event_id,
    e.event_name,
    COUNT(r.resource_id)                                  AS total_resources,
    SUM(CASE WHEN rt.eco_flag = 'Y' THEN 1 ELSE 0 END)  AS eco_resources,
    ROUND(
        SUM(CASE WHEN rt.eco_flag = 'Y' THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(r.resource_id), 0), 2
    )                                                     AS eco_pct
FROM Event e
JOIN Event_Resource r ON e.event_id = r.event_id
JOIN Resource_Type rt ON r.type_id = rt.type_id
GROUP BY e.event_id, e.event_name;

-- ============================================================
-- QUERY 1: Full Sustainability Report (from view)
-- ============================================================
SELECT * FROM Event_Sustainability_Report
ORDER BY eco_score DESC NULLS LAST;

-- ============================================================
-- QUERY 2: JOIN — Events with organizer and eco-score
-- ============================================================
SELECT
    e.event_name,
    e.event_date,
    e.participant_count,
    o.name AS organizer,
    NVL(TO_CHAR(es.score), 'Not Computed') AS eco_score,
    NVL(es.category, 'Pending')            AS category
FROM Event e
JOIN Organizer o         ON e.organizer_id = o.organizer_id
LEFT JOIN Eco_Score es   ON e.event_id = es.event_id
ORDER BY e.event_date;

-- ============================================================
-- QUERY 3: SUBQUERY — Events with above-average total waste
-- ============================================================
SELECT
    e.event_name,
    e.participant_count,
    SUM(w.weight) AS total_waste_kg
FROM Event e
JOIN Waste_Log w ON e.event_id = w.event_id
GROUP BY e.event_id, e.event_name, e.participant_count
HAVING SUM(w.weight) > (
    SELECT AVG(event_waste)
    FROM (
        SELECT SUM(weight) AS event_waste
        FROM Waste_Log
        GROUP BY event_id
    )
)
ORDER BY total_waste_kg DESC;

-- ============================================================
-- QUERY 4: Waste per participant (efficiency index)
-- ============================================================
SELECT
    e.event_name,
    e.participant_count,
    ROUND(SUM(w.weight), 2)                             AS total_waste_kg,
    ROUND(SUM(w.weight) / e.participant_count, 4)       AS waste_per_person
FROM Event e
JOIN Waste_Log w ON e.event_id = w.event_id
GROUP BY e.event_id, e.event_name, e.participant_count
ORDER BY waste_per_person ASC;

-- ============================================================
-- QUERY 5: GROUP BY + HAVING — Events with plastic waste > 50 kg
-- ============================================================
SELECT
    e.event_name,
    SUM(w.weight) AS plastic_waste_kg
FROM Event e
JOIN Waste_Log w ON e.event_id = w.event_id
WHERE LOWER(w.waste_type) = 'plastic'
GROUP BY e.event_id, e.event_name
HAVING SUM(w.weight) > 50
ORDER BY plastic_waste_kg DESC;

-- ============================================================
-- QUERY 6: Energy efficiency per participant
-- ============================================================
SELECT
    e.event_name,
    e.participant_count,
    el.units_consumed,
    ROUND(el.units_consumed / e.participant_count, 4) AS kwh_per_person
FROM Event e
JOIN Energy_Log el ON e.event_id = el.event_id
ORDER BY kwh_per_person ASC;

-- ============================================================
-- QUERY 7: Eco-score ranking with ROWNUM
-- ============================================================
SELECT
    ROWNUM              AS rank_pos,
    event_name,
    eco_score,
    eco_category
FROM Event_Sustainability_Report
WHERE eco_score IS NOT NULL
ORDER BY eco_score DESC;

-- ============================================================
-- QUERY 8: Resource eco-compliance per event
-- ============================================================
SELECT * FROM Resource_Eco_Compliance
ORDER BY eco_pct DESC;

-- ============================================================
-- QUERY 9: Recent audit trail
-- ============================================================
SELECT
    al.log_id,
    e.event_name,
    al.action,
    TO_CHAR(al.log_timestamp, 'DD-MON-YYYY HH24:MI:SS') AS logged_at
FROM Audit_Log al
LEFT JOIN Event e ON al.event_id = e.event_id
ORDER BY al.log_timestamp DESC;

-- ============================================================
-- QUERY 10: Events with no eco-score yet (subquery)
-- ============================================================
SELECT event_name, event_date
FROM Event
WHERE event_id NOT IN (SELECT event_id FROM Eco_Score)
ORDER BY event_date;
