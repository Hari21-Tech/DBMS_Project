-- ============================================================
-- 05_transactions.sql — Transaction Management Demo
-- Demonstrates COMMIT, ROLLBACK, SAVEPOINT, and ACID properties
-- Run after 04_plsql.sql
-- ============================================================

SET SERVEROUTPUT ON;

-- ============================================================
-- DEMO 1: Successful transaction with COMMIT
-- Adds a new event and its waste/energy data atomically
-- ============================================================
DECLARE
    v_new_event_id  NUMBER := 9;
BEGIN
    DBMS_OUTPUT.PUT_LINE('=== DEMO 1: Successful Transaction ===');

    -- Insert a new event
    INSERT INTO Event (event_id, event_name, event_date, participant_count, organizer_id)
    VALUES (v_new_event_id, 'Demo Event 2025', DATE '2025-06-01', 100, 1);

    SAVEPOINT after_event_insert;

    -- Insert waste log (triggers auto-update eco score)
    INSERT INTO Waste_Log (waste_id, event_id, waste_type, weight)
    VALUES (seq_waste.NEXTVAL, v_new_event_id, 'Food', 25.0);

    SAVEPOINT after_waste_insert;

    -- Insert energy log
    INSERT INTO Energy_Log (energy_id, event_id, units_consumed)
    VALUES (seq_energy.NEXTVAL, v_new_event_id, 80.0);

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Transaction committed successfully.');
    DBMS_OUTPUT.PUT_LINE('New event ID ' || v_new_event_id || ' created with waste and energy logs.');

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Transaction failed. Full rollback performed. Error: ' || SQLERRM);
END;
/

-- ============================================================
-- DEMO 2: Partial Rollback using SAVEPOINT
-- Shows rolling back to a savepoint, keeping earlier changes
-- ============================================================
DECLARE
    v_new_event_id  NUMBER := 10;
BEGIN
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== DEMO 2: Partial Rollback with SAVEPOINT ===');

    -- Step 1: Insert event (we want to keep this)
    INSERT INTO Event (event_id, event_name, event_date, participant_count, organizer_id)
    VALUES (v_new_event_id, 'Partial Rollback Demo', DATE '2025-07-10', 200, 2);

    SAVEPOINT sp_event_done;
    DBMS_OUTPUT.PUT_LINE('Event inserted. SAVEPOINT sp_event_done created.');

    -- Step 2: Insert waste (intentionally bad value to simulate error)
    BEGIN
        INSERT INTO Waste_Log (waste_id, event_id, waste_type, weight)
        VALUES (seq_waste.NEXTVAL, v_new_event_id, 'Plastic', 99999); -- exceeds trigger limit

        SAVEPOINT sp_waste_done;
    EXCEPTION
        WHEN OTHERS THEN
            DBMS_OUTPUT.PUT_LINE('Waste insert failed (trigger blocked it): ' || SQLERRM);
            ROLLBACK TO sp_event_done;
            DBMS_OUTPUT.PUT_LINE('Rolled back to sp_event_done. Event row still intact.');
    END;

    -- Step 3: Insert valid waste after rollback to savepoint
    INSERT INTO Waste_Log (waste_id, event_id, waste_type, weight)
    VALUES (seq_waste.NEXTVAL, v_new_event_id, 'Plastic', 50.0);
    DBMS_OUTPUT.PUT_LINE('Valid waste inserted after partial rollback.');

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Transaction committed with corrected data.');

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Outer transaction failed. Full rollback. Error: ' || SQLERRM);
END;
/

-- ============================================================
-- DEMO 3: Full Rollback on Constraint Violation
-- Attempts to insert an event with invalid participant_count
-- ============================================================
BEGIN
    DBMS_OUTPUT.PUT_LINE('');
    DBMS_OUTPUT.PUT_LINE('=== DEMO 3: Full Rollback on Constraint Violation ===');

    INSERT INTO Event (event_id, event_name, event_date, participant_count, organizer_id)
    VALUES (99, 'Invalid Event', DATE '2025-08-01', -50, 1); -- CHECK violation

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('This line should not print.');

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('INSERT rejected by CHECK constraint. Rolled back.');
        DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

-- ============================================================
-- Verify final state
-- ============================================================
SELECT event_id, event_name, participant_count
FROM Event
WHERE event_id IN (9, 10, 99)
ORDER BY event_id;

SELECT e.event_name, es.score, es.category
FROM Event e
JOIN Eco_Score es ON e.event_id = es.event_id
WHERE e.event_id IN (9, 10)
ORDER BY e.event_id;
