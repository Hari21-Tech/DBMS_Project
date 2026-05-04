-- ============================================================
-- 04_plsql.sql — PL/SQL: Functions, Procedures, Triggers, Cursors
-- Run after 03_views_queries.sql
-- ============================================================

-- ============================================================
-- FUNCTION 1: Calculate_Waste_Index
-- Returns kg of waste generated per participant for an event
-- ============================================================
CREATE OR REPLACE FUNCTION Calculate_Waste_Index(p_event_id IN NUMBER)
RETURN NUMBER IS
    v_total_waste    NUMBER := 0;
    v_participants   NUMBER := 0;
    v_waste_index    NUMBER := 0;
BEGIN
    SELECT NVL(SUM(weight), 0)
    INTO v_total_waste
    FROM Waste_Log
    WHERE event_id = p_event_id;

    SELECT participant_count
    INTO v_participants
    FROM Event
    WHERE event_id = p_event_id;

    IF v_participants = 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Participant count cannot be zero.');
    END IF;

    v_waste_index := ROUND(v_total_waste / v_participants, 4);
    RETURN v_waste_index;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'Event ID ' || p_event_id || ' not found.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error: ' || SQLERRM);
END Calculate_Waste_Index;
/

-- ============================================================
-- FUNCTION 2: Calculate_Eco_Score
-- Returns eco score 0-100 based on waste, energy, and resource mix
-- Formula:
--   score = 100
--           - (total_waste / participants) * 5   [waste penalty]
--           - (energy_kwh / participants) * 2    [energy penalty]
--           + (eco_resource_ratio * 10)           [eco bonus]
-- ============================================================
CREATE OR REPLACE FUNCTION Calculate_Eco_Score(p_event_id IN NUMBER)
RETURN NUMBER IS
    v_participants     NUMBER := 0;
    v_total_waste      NUMBER := 0;
    v_energy_kwh       NUMBER := 0;
    v_total_resources  NUMBER := 0;
    v_eco_resources    NUMBER := 0;
    v_eco_ratio        NUMBER := 0;
    v_score            NUMBER := 100;
BEGIN
    SELECT participant_count
    INTO v_participants
    FROM Event
    WHERE event_id = p_event_id;

    SELECT NVL(SUM(weight), 0)
    INTO v_total_waste
    FROM Waste_Log
    WHERE event_id = p_event_id;

    SELECT NVL(SUM(units_consumed), 0)
    INTO v_energy_kwh
    FROM Energy_Log
    WHERE event_id = p_event_id;

    SELECT COUNT(*),
           SUM(CASE WHEN rt.eco_flag = 'Y' THEN 1 ELSE 0 END)
    INTO v_total_resources, v_eco_resources
    FROM Event_Resource r
    JOIN Resource_Type rt ON r.type_id = rt.type_id
    WHERE r.event_id = p_event_id;

    IF v_total_resources > 0 THEN
        v_eco_ratio := v_eco_resources / v_total_resources;
    ELSE
        v_eco_ratio := 0;
    END IF;

    v_score := 100
               - (v_total_waste / NULLIF(v_participants, 0)) * 5
               - (v_energy_kwh  / NULLIF(v_participants, 0)) * 2
               + (v_eco_ratio * 10);

    -- Clamp between 0 and 100
    IF v_score > 100 THEN v_score := 100; END IF;
    IF v_score < 0   THEN v_score := 0;   END IF;

    RETURN ROUND(v_score, 2);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'Event ID ' || p_event_id || ' not found.');
    WHEN OTHERS THEN
        RAISE_APPLICATION_ERROR(-20099, 'Unexpected error in Calculate_Eco_Score: ' || SQLERRM);
END Calculate_Eco_Score;
/

-- ============================================================
-- PROCEDURE 1: Update_Eco_Score
-- Computes eco score and upserts into Eco_Score table
-- ============================================================
CREATE OR REPLACE PROCEDURE Update_Eco_Score(p_event_id IN NUMBER) IS
    v_score     NUMBER;
    v_category  VARCHAR2(10);
BEGIN
    v_score := Calculate_Eco_Score(p_event_id);

    IF v_score >= 75 THEN
        v_category := 'Green';
    ELSIF v_score >= 50 THEN
        v_category := 'Yellow';
    ELSE
        v_category := 'Red';
    END IF;

    MERGE INTO Eco_Score es
    USING DUAL
    ON (es.event_id = p_event_id)
    WHEN MATCHED THEN
        UPDATE SET es.score = v_score, es.category = v_category
    WHEN NOT MATCHED THEN
        INSERT (event_id, score, category)
        VALUES (p_event_id, v_score, v_category);

    DBMS_OUTPUT.PUT_LINE('Eco_Score updated for event ' || p_event_id ||
                         ': Score=' || v_score || ' Category=' || v_category);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Error updating eco score for event ' || p_event_id || ': ' || SQLERRM);
        RAISE;
END Update_Eco_Score;
/

-- ============================================================
-- PROCEDURE 2: Generate_Event_Report
-- Prints a full sustainability report for a single event
-- ============================================================
CREATE OR REPLACE PROCEDURE Generate_Event_Report(p_event_id IN NUMBER) IS
    v_event_name     Event.event_name%TYPE;
    v_event_date     Event.event_date%TYPE;
    v_participants   Event.participant_count%TYPE;
    v_organizer      Organizer.name%TYPE;
    v_total_waste    NUMBER;
    v_energy_kwh     NUMBER;
    v_eco_score      Eco_Score.score%TYPE;
    v_eco_category   Eco_Score.category%TYPE;
    v_waste_index    NUMBER;
BEGIN
    SELECT e.event_name, e.event_date, e.participant_count, o.name
    INTO v_event_name, v_event_date, v_participants, v_organizer
    FROM Event e
    JOIN Organizer o ON e.organizer_id = o.organizer_id
    WHERE e.event_id = p_event_id;

    SELECT NVL(SUM(weight), 0) INTO v_total_waste
    FROM Waste_Log WHERE event_id = p_event_id;

    SELECT NVL(SUM(units_consumed), 0) INTO v_energy_kwh
    FROM Energy_Log WHERE event_id = p_event_id;

    SELECT NVL(score, 0), NVL(category, 'N/A')
    INTO v_eco_score, v_eco_category
    FROM Eco_Score WHERE event_id = p_event_id;

    v_waste_index := Calculate_Waste_Index(p_event_id);

    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE('    EVENT SUSTAINABILITY REPORT');
    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE('Event Name   : ' || v_event_name);
    DBMS_OUTPUT.PUT_LINE('Date         : ' || TO_CHAR(v_event_date, 'DD-MON-YYYY'));
    DBMS_OUTPUT.PUT_LINE('Organizer    : ' || v_organizer);
    DBMS_OUTPUT.PUT_LINE('Participants : ' || v_participants);
    DBMS_OUTPUT.PUT_LINE('-----------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Total Waste  : ' || v_total_waste || ' kg');
    DBMS_OUTPUT.PUT_LINE('Waste/Person : ' || v_waste_index || ' kg');
    DBMS_OUTPUT.PUT_LINE('Energy Used  : ' || v_energy_kwh || ' kWh');
    DBMS_OUTPUT.PUT_LINE('kWh/Person   : ' || ROUND(v_energy_kwh / v_participants, 4));
    DBMS_OUTPUT.PUT_LINE('-----------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Eco Score    : ' || v_eco_score);
    DBMS_OUTPUT.PUT_LINE('Category     : ' || v_eco_category);
    DBMS_OUTPUT.PUT_LINE('=========================================');

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: Event ID ' || p_event_id || ' not found.');
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END Generate_Event_Report;
/

-- ============================================================
-- PROCEDURE 3: Rank_Events_By_Eco_Score
-- Uses explicit CURSOR to loop all events and print ranking
-- ============================================================
CREATE OR REPLACE PROCEDURE Rank_Events_By_Eco_Score IS
    CURSOR c_events IS
        SELECT e.event_id, e.event_name, e.participant_count, es.score, es.category
        FROM Event e
        JOIN Eco_Score es ON e.event_id = es.event_id
        ORDER BY es.score DESC;

    v_rank      NUMBER := 0;
    v_rec       c_events%ROWTYPE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE('     EVENT ECO-SCORE RANKING');
    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE(RPAD('Rank', 6) || RPAD('Event Name', 30) ||
                         RPAD('Score', 8) || 'Category');
    DBMS_OUTPUT.PUT_LINE('-----------------------------------------');

    OPEN c_events;
    LOOP
        FETCH c_events INTO v_rec;
        EXIT WHEN c_events%NOTFOUND;
        v_rank := v_rank + 1;
        DBMS_OUTPUT.PUT_LINE(
            RPAD(v_rank, 6) ||
            RPAD(v_rec.event_name, 30) ||
            RPAD(v_rec.score, 8) ||
            v_rec.category
        );
    END LOOP;
    CLOSE c_events;

    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE('Total events ranked: ' || v_rank);
EXCEPTION
    WHEN OTHERS THEN
        IF c_events%ISOPEN THEN CLOSE c_events; END IF;
        DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END Rank_Events_By_Eco_Score;
/

-- ============================================================
-- PROCEDURE 4: Annual_Sustainability_Summary
-- Uses explicit CURSOR to summarize all events in a given year
-- ============================================================
CREATE OR REPLACE PROCEDURE Annual_Sustainability_Summary(p_year IN NUMBER) IS
    CURSOR c_year_events IS
        SELECT e.event_id, e.event_name, e.participant_count, es.score, es.category
        FROM Event e
        LEFT JOIN Eco_Score es ON e.event_id = es.event_id
        WHERE EXTRACT(YEAR FROM e.event_date) = p_year
        ORDER BY e.event_date;

    v_rec            c_year_events%ROWTYPE;
    v_event_count    NUMBER := 0;
    v_total_waste    NUMBER := 0;
    v_total_energy   NUMBER := 0;
    v_total_score    NUMBER := 0;
    v_scored_count   NUMBER := 0;
    v_event_waste    NUMBER;
    v_event_energy   NUMBER;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=========================================');
    DBMS_OUTPUT.PUT_LINE('  ANNUAL SUSTAINABILITY SUMMARY: ' || p_year);
    DBMS_OUTPUT.PUT_LINE('=========================================');

    OPEN c_year_events;
    LOOP
        FETCH c_year_events INTO v_rec;
        EXIT WHEN c_year_events%NOTFOUND;

        v_event_count := v_event_count + 1;

        SELECT NVL(SUM(weight), 0) INTO v_event_waste
        FROM Waste_Log WHERE event_id = v_rec.event_id;

        SELECT NVL(SUM(units_consumed), 0) INTO v_event_energy
        FROM Energy_Log WHERE event_id = v_rec.event_id;

        v_total_waste  := v_total_waste  + v_event_waste;
        v_total_energy := v_total_energy + v_event_energy;

        IF v_rec.score IS NOT NULL THEN
            v_total_score  := v_total_score + v_rec.score;
            v_scored_count := v_scored_count + 1;
        END IF;

        DBMS_OUTPUT.PUT_LINE('> ' || v_rec.event_name ||
            ' | Waste: ' || v_event_waste || 'kg' ||
            ' | Energy: ' || v_event_energy || 'kWh' ||
            ' | Score: ' || NVL(TO_CHAR(v_rec.score), 'N/A'));
    END LOOP;
    CLOSE c_year_events;

    DBMS_OUTPUT.PUT_LINE('-----------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Total Events   : ' || v_event_count);
    DBMS_OUTPUT.PUT_LINE('Total Waste    : ' || v_total_waste || ' kg');
    DBMS_OUTPUT.PUT_LINE('Total Energy   : ' || v_total_energy || ' kWh');
    IF v_scored_count > 0 THEN
        DBMS_OUTPUT.PUT_LINE('Avg Eco Score  : ' ||
            ROUND(v_total_score / v_scored_count, 2));
    END IF;
    DBMS_OUTPUT.PUT_LINE('=========================================');

EXCEPTION
    WHEN OTHERS THEN
        IF c_year_events%ISOPEN THEN CLOSE c_year_events; END IF;
        DBMS_OUTPUT.PUT_LINE('ERROR: ' || SQLERRM);
END Annual_Sustainability_Summary;
/

-- ============================================================
-- TRIGGER 1: trg_validate_waste
-- BEFORE INSERT on Waste_Log — blocks unrealistic weight values
-- ============================================================
CREATE OR REPLACE TRIGGER trg_validate_waste
BEFORE INSERT ON Waste_Log
FOR EACH ROW
BEGIN
    IF :NEW.weight > 10000 THEN
        RAISE_APPLICATION_ERROR(-20010,
            'Waste weight exceeds maximum allowed limit of 10000 kg.');
    END IF;
    IF :NEW.weight <= 0 THEN
        RAISE_APPLICATION_ERROR(-20011,
            'Waste weight must be greater than zero.');
    END IF;
END trg_validate_waste;
/

-- ============================================================
-- TRIGGER 2: trg_auto_eco_score
-- Compound trigger on Waste_Log — collects event_id in row phase,
-- then recalculates eco score in statement phase (avoids ORA-04091
-- mutating table error that occurs with simple row-level triggers)
-- ============================================================
CREATE OR REPLACE TRIGGER trg_auto_eco_score
FOR INSERT OR UPDATE ON Waste_Log
COMPOUND TRIGGER

    TYPE t_event_ids IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
    v_event_ids t_event_ids;
    v_idx       PLS_INTEGER := 0;

AFTER EACH ROW IS
BEGIN
    v_idx := v_idx + 1;
    v_event_ids(v_idx) := :NEW.event_id;
END AFTER EACH ROW;

AFTER STATEMENT IS
BEGIN
    FOR i IN 1 .. v_idx LOOP
        Update_Eco_Score(v_event_ids(i));
    END LOOP;
END AFTER STATEMENT;

END trg_auto_eco_score;
/

-- ============================================================
-- TRIGGER 3: trg_audit_event
-- AFTER INSERT/UPDATE/DELETE on Event — writes to Audit_Log
-- ============================================================
CREATE OR REPLACE TRIGGER trg_audit_event
AFTER INSERT OR UPDATE OR DELETE ON Event
FOR EACH ROW
DECLARE
    v_action     VARCHAR2(50);
    v_event_id   NUMBER;
BEGIN
    IF INSERTING THEN
        v_action   := 'INSERT';
        v_event_id := :NEW.event_id;
    ELSIF UPDATING THEN
        v_action   := 'UPDATE';
        v_event_id := :NEW.event_id;
    ELSE
        v_action   := 'DELETE';
        v_event_id := :OLD.event_id;
    END IF;

    INSERT INTO Audit_Log (log_id, event_id, action, log_timestamp)
    VALUES (seq_audit.NEXTVAL, v_event_id, v_action, SYSDATE);
END trg_audit_event;
/

-- ============================================================
-- Demo: Run procedures with SET SERVEROUTPUT ON first
-- ============================================================
SET SERVEROUTPUT ON;

-- Recompute eco scores for all events (in case triggers didn't fire)
BEGIN
    FOR i IN 1..8 LOOP
        Update_Eco_Score(i);
    END LOOP;
    COMMIT;
END;
/

-- Print report for event 1
EXEC Generate_Event_Report(1);

-- Print full ranking
EXEC Rank_Events_By_Eco_Score;

-- Print annual summary for 2024
EXEC Annual_Sustainability_Summary(2024);

-- Print annual summary for 2025
EXEC Annual_Sustainability_Summary(2025);

-- Test waste index function
SELECT event_id, event_name,
       Calculate_Waste_Index(event_id) AS waste_per_person,
       Calculate_Eco_Score(event_id)   AS computed_score
FROM Event
ORDER BY event_id;
