-- ============================================================
-- Sustainable Event Management & Eco-Funding Database System
-- 01_schema.sql — DDL: Table Creation
-- Run this first in Oracle SQL Developer
-- ============================================================

-- Drop tables in reverse dependency order (safe re-run)
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Audit_Log CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Eco_Score CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Energy_Log CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Waste_Log CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Event_Resource CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Resource_Type CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Event CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP TABLE Organizer CASCADE CONSTRAINTS';
EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- Drop sequences
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_organizer'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_event'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_resource_type'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_resource'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_waste'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_energy'; EXCEPTION WHEN OTHERS THEN NULL; END;
/
BEGIN EXECUTE IMMEDIATE 'DROP SEQUENCE seq_audit'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- ============================================================
-- SEQUENCES (auto-increment PKs)
-- ============================================================
CREATE SEQUENCE seq_organizer    START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_event        START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_resource_type START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_resource     START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_waste        START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_energy       START WITH 1 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE seq_audit        START WITH 1 INCREMENT BY 1 NOCACHE;

-- ============================================================
-- TABLE 1: Organizer
-- ============================================================
CREATE TABLE Organizer (
    organizer_id  NUMBER         PRIMARY KEY,
    name          VARCHAR2(100)  NOT NULL,
    contact       VARCHAR2(100)  NOT NULL UNIQUE
);

-- ============================================================
-- TABLE 2: Event
-- ============================================================
CREATE TABLE Event (
    event_id          NUMBER        PRIMARY KEY,
    event_name        VARCHAR2(150) NOT NULL,
    event_date        DATE          NOT NULL,
    participant_count NUMBER        NOT NULL CHECK (participant_count > 0),
    organizer_id      NUMBER        NOT NULL,
    CONSTRAINT fk_event_organizer FOREIGN KEY (organizer_id) REFERENCES Organizer(organizer_id)
);

-- ============================================================
-- TABLE 3: Resource_Type
-- ============================================================
CREATE TABLE Resource_Type (
    type_id    NUMBER        PRIMARY KEY,
    type_name  VARCHAR2(100) NOT NULL UNIQUE,
    eco_flag   CHAR(1)       DEFAULT 'N' NOT NULL CHECK (eco_flag IN ('Y', 'N'))
);

-- ============================================================
-- TABLE 4: Event_Resource
-- ============================================================
CREATE TABLE Event_Resource (
    resource_id        NUMBER  PRIMARY KEY,
    event_id           NUMBER  NOT NULL,
    type_id            NUMBER  NOT NULL,
    quantity_expected  NUMBER  NOT NULL CHECK (quantity_expected >= 0),
    quantity_actual    NUMBER  CHECK (quantity_actual >= 0),
    CONSTRAINT fk_eresource_event FOREIGN KEY (event_id) REFERENCES Event(event_id),
    CONSTRAINT fk_eresource_type  FOREIGN KEY (type_id)  REFERENCES Resource_Type(type_id)
);

-- ============================================================
-- TABLE 5: Waste_Log
-- ============================================================
CREATE TABLE Waste_Log (
    waste_id    NUMBER        PRIMARY KEY,
    event_id    NUMBER        NOT NULL,
    waste_type  VARCHAR2(50)  NOT NULL,
    weight      NUMBER(10,2)  NOT NULL CHECK (weight > 0),
    CONSTRAINT fk_waste_event FOREIGN KEY (event_id) REFERENCES Event(event_id)
);

-- ============================================================
-- TABLE 6: Energy_Log
-- ============================================================
CREATE TABLE Energy_Log (
    energy_id       NUMBER       PRIMARY KEY,
    event_id        NUMBER       NOT NULL,
    units_consumed  NUMBER(10,2) NOT NULL CHECK (units_consumed >= 0),
    CONSTRAINT fk_energy_event FOREIGN KEY (event_id) REFERENCES Event(event_id)
);

-- ============================================================
-- TABLE 7: Eco_Score
-- ============================================================
CREATE TABLE Eco_Score (
    event_id  NUMBER       PRIMARY KEY,
    score     NUMBER(5,2)  NOT NULL CHECK (score >= 0 AND score <= 100),
    category  VARCHAR2(10) NOT NULL CHECK (category IN ('Green', 'Yellow', 'Red')),
    CONSTRAINT fk_ecoscore_event FOREIGN KEY (event_id) REFERENCES Event(event_id)
);

-- ============================================================
-- TABLE 8: Audit_Log
-- ============================================================
CREATE TABLE Audit_Log (
    log_id        NUMBER        PRIMARY KEY,
    event_id      NUMBER,
    action        VARCHAR2(50)  NOT NULL,
    log_timestamp DATE          DEFAULT SYSDATE NOT NULL,
    CONSTRAINT fk_audit_event FOREIGN KEY (event_id) REFERENCES Event(event_id)
);

-- Verify
SELECT table_name FROM user_tables
WHERE table_name IN ('ORGANIZER','EVENT','RESOURCE_TYPE','RESOURCE',
                     'WASTE_LOG','ENERGY_LOG','ECO_SCORE','AUDIT_LOG')
ORDER BY table_name;
