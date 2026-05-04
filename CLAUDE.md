# Sustainable Event Management & Eco-Funding Database System

**Course:** UCS310 — Database Management Systems
**Institute:** Thapar Institute of Engineering & Technology, Patiala
**Team:** Jidugu Sriharisesh (1024170114), Garvnoor Sandha (1024170189), Manya Gupta (1024170192)
**Submitted to:** Vibhuti Sharma

---

## What This Project Is

A full-stack database-driven system that tracks the **environmental sustainability of events** held at an institution. After an event ends, organizers record how much waste was generated, energy was consumed, and what resources were used. The system automatically computes an **Eco-Score (0–100)** for each event and classifies it as Green / Yellow / Red. Admins and auditors can view rankings, annual summaries, and a complete audit trail.

The project exists because institutions run many events annually with no systematic way to measure environmental impact. This system enforces accountability through a structured database with PL/SQL automation.

---

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Database | Oracle Database 23c Free (Docker container) |
| Procedural SQL | PL/SQL — procedures, functions, triggers, cursors |
| Backend | Python 3.12 + FastAPI + python-oracledb (raw SQL, no ORM) |
| Frontend | React 18 + Vite + TailwindCSS |

---

## How to Run

```bash
# 1. Start Oracle DB
docker compose up -d
# Wait for: "DATABASE IS READY TO USE!" in logs
docker logs -f oracle-xe

# 2. Run SQL files in order (via sqlplus or Oracle SQL Developer)
docker exec -i oracle-xe sqlplus -S system/EcoEvent123@//localhost:1521/FREEPDB1 < sql/01_schema.sql
docker exec -i oracle-xe sqlplus -S system/EcoEvent123@//localhost:1521/FREEPDB1 < sql/02_sample_data.sql
docker exec -i oracle-xe sqlplus -S system/EcoEvent123@//localhost:1521/FREEPDB1 < sql/03_views_queries.sql
docker exec -i oracle-xe sqlplus -S system/EcoEvent123@//localhost:1521/FREEPDB1 < sql/04_plsql.sql
docker exec -i oracle-xe sqlplus -S system/EcoEvent123@//localhost:1521/FREEPDB1 < sql/05_transactions.sql

# 3. Start backend
cd backend
cp .env.example .env      # already has correct credentials
pip install -r requirements.txt
uvicorn main:app --reload  # runs at http://localhost:8000

# 4. Start frontend
cd frontend
npm install
npm run dev               # runs at http://localhost:5173
```

**Oracle credentials:**
- Host: `localhost` · Port: `1521` · Service: `FREEPDB1`
- User: `system` · Password: `EcoEvent123`

---

## Database Design

### Entity–Relationship Overview

```
Organizer ──(1:M)── Event ──(1:M)── Waste_Log
                      │
                      ├──(1:M)── Energy_Log
                      │
                      ├──(1:M)── Event_Resource ──(M:1)── Resource_Type
                      │
                      ├──(1:1)── Eco_Score
                      │
                      └──(1:M)── Audit_Log
```

**Cardinalities:**
- One Organizer manages many Events
- One Event has many Waste_Log entries (food waste, plastic, paper, etc.)
- One Event has one Energy_Log entry (total kWh consumed)
- One Event uses many resources (Event_Resource), each resource belongs to a Resource_Type
- One Event has exactly one Eco_Score (computed automatically)
- Every INSERT/UPDATE/DELETE on Event writes one row to Audit_Log (via trigger)

---

### Table Schemas

#### `Organizer`
| Column | Type | Constraint |
|--------|------|-----------|
| organizer_id | NUMBER | PK |
| name | VARCHAR2(100) | NOT NULL |
| contact | VARCHAR2(100) | NOT NULL, UNIQUE |

Stores the person responsible for organizing events.

---

#### `Event`
| Column | Type | Constraint |
|--------|------|-----------|
| event_id | NUMBER | PK |
| event_name | VARCHAR2(150) | NOT NULL |
| event_date | DATE | NOT NULL |
| participant_count | NUMBER | NOT NULL, CHECK > 0 |
| organizer_id | NUMBER | FK → Organizer |

Core entity. `participant_count` drives all per-person sustainability calculations.

---

#### `Resource_Type`
| Column | Type | Constraint |
|--------|------|-----------|
| type_id | NUMBER | PK |
| type_name | VARCHAR2(100) | NOT NULL, UNIQUE |
| eco_flag | CHAR(1) | DEFAULT 'N', CHECK IN ('Y','N') |

Lookup table for resource categories. `eco_flag = 'Y'` means the resource is eco-friendly (e.g., Biodegradable Plates, Solar Lighting, Cloth Banners). `eco_flag = 'N'` means non-eco (e.g., Plastic Cups, Diesel Generator, Paper Flyers). The ratio of eco-friendly resources used affects the Eco-Score positively.

---

#### `Event_Resource`
| Column | Type | Constraint |
|--------|------|-----------|
| resource_id | NUMBER | PK |
| event_id | NUMBER | FK → Event |
| type_id | NUMBER | FK → Resource_Type |
| quantity_expected | NUMBER | NOT NULL, CHECK ≥ 0 |
| quantity_actual | NUMBER | CHECK ≥ 0 |

Tracks what resources were planned vs actually used for each event. Named `Event_Resource` (not `Resource`) because `RESOURCE` is a reserved keyword in Oracle SQL.

---

#### `Waste_Log`
| Column | Type | Constraint |
|--------|------|-----------|
| waste_id | NUMBER | PK |
| event_id | NUMBER | FK → Event |
| waste_type | VARCHAR2(50) | NOT NULL |
| weight | NUMBER(10,2) | NOT NULL, CHECK > 0 |

Each row is one category of waste (Food, Plastic, Paper, etc.) for an event. Multiple rows per event are summed for calculations. **Inserting into this table fires the compound trigger that auto-computes the Eco-Score.**

---

#### `Energy_Log`
| Column | Type | Constraint |
|--------|------|-----------|
| energy_id | NUMBER | PK |
| event_id | NUMBER | FK → Event |
| units_consumed | NUMBER(10,2) | NOT NULL, CHECK ≥ 0 |

Stores kWh of electricity consumed per event. Higher energy per participant reduces the Eco-Score.

---

#### `Eco_Score`
| Column | Type | Constraint |
|--------|------|-----------|
| event_id | NUMBER | PK, FK → Event |
| score | NUMBER(5,2) | NOT NULL, CHECK 0–100 |
| category | VARCHAR2(10) | NOT NULL, CHECK IN ('Green','Yellow','Red') |

One row per event, auto-populated by the `Update_Eco_Score` procedure. Uses MERGE (upsert) so re-running always gives the latest value.

---

#### `Audit_Log`
| Column | Type | Constraint |
|--------|------|-----------|
| log_id | NUMBER | PK |
| event_id | NUMBER | FK → Event |
| action | VARCHAR2(50) | NOT NULL |
| log_timestamp | DATE | DEFAULT SYSDATE |

Every INSERT, UPDATE, or DELETE on the `Event` table is automatically recorded here by `trg_audit_event`. Provides a full history of changes.

---

### Normalization

All tables satisfy **3NF**:
- **1NF:** All attributes are atomic, no repeating groups
- **2NF:** No partial dependencies — every non-key attribute depends on the full primary key
- **3NF:** No transitive dependencies — e.g., `type_name` and `eco_flag` are in `Resource_Type`, not in `Event_Resource`

---

## Eco-Score Calculation Formula

The score is computed by `Calculate_Eco_Score(p_event_id)`:

```
score = 100
      - (total_waste_kg / participant_count) × 5     ← waste penalty
      - (energy_kwh / participant_count) × 2          ← energy penalty
      + (eco_resource_ratio × 10)                     ← eco bonus
```

- `total_waste_kg` = SUM of all Waste_Log.weight for the event
- `energy_kwh` = SUM of Energy_Log.units_consumed for the event
- `eco_resource_ratio` = (count of Event_Resource rows with eco_flag='Y') / (total Event_Resource rows)
- Score is clamped between 0 and 100

**Category thresholds:**
- `score ≥ 75` → **Green** (sustainable)
- `score ≥ 50` → **Yellow** (needs improvement)
- `score < 50` → **Red** (poor sustainability)

`Calculate_Waste_Index(p_event_id)` is a separate function that returns just `total_waste / participants` (kg per person) — used as a standalone metric in reports.

---

## SQL Files

### `sql/01_schema.sql`
- Drops all tables/sequences safely (with `EXCEPTION WHEN OTHERS THEN NULL`)
- Creates 7 sequences (one per auto-increment PK)
- Creates all 8 tables in dependency order (parent tables first)
- Ends with a verification SELECT to confirm all tables exist

### `sql/02_sample_data.sql`
- Inserts 5 organizers, 6 resource types, 8 events (spanning 2024–2025)
- Inserts 22 resource entries across all events with varied eco/non-eco mixes
- Inserts 16 waste log entries across all events
- Inserts 8 energy log entries
- **Note:** Inserting waste logs fires `trg_auto_eco_score`, which auto-populates Eco_Score

### `sql/03_views_queries.sql`
Creates 2 views and 10 demonstration queries:

**Views:**
- `Event_Sustainability_Report` — master view joining Event + Organizer + Waste_Log + Energy_Log + Eco_Score
- `Resource_Eco_Compliance` — per-event % of eco-friendly resources used

**Queries demonstrated:**
1. Full sustainability report from view, ordered by eco-score
2. JOIN — events with organizer names and eco-scores
3. SUBQUERY — events with above-average total waste
4. Waste per participant efficiency index
5. GROUP BY + HAVING — events with plastic waste > 50 kg
6. Energy efficiency (kWh per participant)
7. Eco-score ranking using ROWNUM
8. Resource eco-compliance % per event
9. Recent audit trail with formatted timestamps
10. Events with no eco-score (using NOT IN subquery)

### `sql/04_plsql.sql`
All PL/SQL components — see PL/SQL section below.

### `sql/05_transactions.sql`
Three transaction demos:
1. **Demo 1 — Full commit:** Insert event + waste + energy atomically, COMMIT
2. **Demo 2 — SAVEPOINT:** Insert event (SAVEPOINT), attempt bad waste insert (trigger blocks it), catch exception, ROLLBACK TO savepoint, insert valid waste, COMMIT
3. **Demo 3 — Full rollback:** Attempt event with `participant_count = -50` (CHECK violation), catch exception, ROLLBACK

---

## PL/SQL Components

### Functions

**`Calculate_Waste_Index(p_event_id)`**
- Returns: NUMBER (kg of waste per participant)
- Formula: `SUM(Waste_Log.weight) / participant_count`
- Exception handling: `NO_DATA_FOUND` if event doesn't exist, `RAISE_APPLICATION_ERROR(-20001)` if participant count is zero

**`Calculate_Eco_Score(p_event_id)`**
- Returns: NUMBER (0–100 score)
- Queries Waste_Log, Energy_Log, Event_Resource, Resource_Type
- Applies eco-score formula (see above)
- Clamps output to [0, 100]

### Procedures

**`Update_Eco_Score(p_event_id)`**
- Calls `Calculate_Eco_Score`, determines category string
- Uses MERGE to upsert into Eco_Score table (INSERT if no row exists, UPDATE if it does)
- Called by the compound trigger automatically on waste inserts
- Also called manually via API endpoint `/events/{id}/recalculate-score`

**`Generate_Event_Report(p_event_id)`**
- Prints a formatted sustainability report to DBMS_OUTPUT
- Shows event metadata, total waste, waste per person, energy, kWh per person, eco-score and category

**`Rank_Events_By_Eco_Score`**
- Opens explicit cursor over `Event JOIN Eco_Score ORDER BY score DESC`
- Loops through cursor rows, prints rank + event name + score + category
- Demonstrates explicit cursor open/fetch/close lifecycle

**`Annual_Sustainability_Summary(p_year)`**
- Opens explicit cursor for all events in the given year
- For each event row fetched, queries Waste_Log and Energy_Log totals
- Accumulates grand totals and average eco-score across the year
- Demonstrates cursor with nested SELECT inside the loop

### Triggers

**`trg_validate_waste`** — BEFORE INSERT on Waste_Log (row-level)
- Raises `ORA-20010` if weight > 10,000 kg (sanity check)
- Raises `ORA-20011` if weight ≤ 0
- Fires before the row is written, so bad data never reaches the table

**`trg_auto_eco_score`** — Compound trigger FOR INSERT OR UPDATE on Waste_Log
- Implemented as a **compound trigger** (not a simple row trigger) to avoid `ORA-04091 mutating table error` — a simple row trigger would try to query Waste_Log while Waste_Log is being written
- `AFTER EACH ROW` phase: collects `:NEW.event_id` into a PL/SQL collection
- `AFTER STATEMENT` phase: loops through collected IDs and calls `Update_Eco_Score` for each
- Result: every time waste data is added or updated, the eco-score recalculates automatically

**`trg_audit_event`** — AFTER INSERT OR UPDATE OR DELETE on Event (row-level)
- Reads `:NEW.event_id` for INSERT/UPDATE, `:OLD.event_id` for DELETE
- Inserts one row into Audit_Log with the action type and current timestamp
- Provides a complete, tamper-evident history of all event modifications

---

## Backend API (FastAPI)

**Base URL:** `http://localhost:8000`
**Swagger docs:** `http://localhost:8000/docs`

No ORM is used — all queries are raw SQL executed via `python-oracledb` cursors. The connection pool is initialized once at startup in `database.py`.

| Method | Endpoint | What it does |
|--------|----------|-------------|
| GET | `/organizers` | List all organizers |
| GET | `/events` | List all events with eco-score and organizer name |
| GET | `/events/{id}` | Full event detail: resources, waste logs, energy logs, eco-score |
| POST | `/events` | Create a new event (fires `trg_audit_event` automatically) |
| POST | `/waste-log` | Add a waste entry (fires compound trigger → auto-computes eco-score) |
| POST | `/energy-log` | Add an energy entry |
| POST | `/events/{id}/recalculate-score` | Manually re-trigger `Update_Eco_Score` procedure |
| GET | `/reports/rankings` | All events ranked by eco-score (queries `Event_Sustainability_Report` view) |
| GET | `/reports/annual/{year}` | Annual summary — aggregates waste/energy/score for all events in that year |
| GET | `/audit-log` | Recent audit log entries (last 50 by default) |

---

## Frontend Pages & Flow

### Navbar
Always visible at the top. Links to all 4 pages. Active page highlighted in white on the green bar.

---

### Dashboard (`/`)
**Purpose:** High-level overview at a glance.

**What's on screen:**
- **4 stat cards (top row):** Total Events count, Average Eco-Score, Greenest Event (highest score + name), Largest Event (most participants + name)
- **3 category cards:** Count of Green / Yellow / Red events
- **Recent Events table:** Last 5 events with name, date, organizer, participant count, and eco-score badge

**Data source:** `GET /events` — all data comes from this single call; stats are computed in JavaScript from the response.

**EcoScoreBadge:** A small colored pill showing the category and score. Green = green pill, Yellow = yellow pill, Red = red pill, no score yet = gray "Pending" pill. Used throughout the app.

---

### Events (`/events` and `/events/:id`)
**Purpose:** Browse all events and inspect individual event details.

**Left panel — Event list:**
- All events as clickable cards showing name, date, and eco-score badge
- Selected event has a green border highlight
- Clicking navigates to `/events/{id}` which updates the right panel

**Right panel — Event detail (appears when an event is selected):**
- Header: event name, date, participant count, organizer, eco-score badge, "Recalculate Score" button
- **Waste Log table:** waste type + weight, with a total row summing all entries
- **Energy Log table:** each energy record with kWh
- **Resources table (full width):** resource type, whether eco-friendly (Yes/No), expected vs actual quantities used

**Recalculate Score button:** Calls `POST /events/{id}/recalculate-score` which triggers the `Update_Eco_Score` Oracle procedure, then refreshes the page data. Useful after adding new waste/energy entries.

---

### Add Event (`/add`)
**Purpose:** Create a new event and optionally add initial waste and energy data in one flow.

**Form sections:**
1. **Event Details:** Event name, event date (date picker), participant count, organizer (dropdown populated from `GET /organizers`)
2. **Waste Data (optional):** Waste type (Food/Plastic/Paper/Electronic/Other dropdown) and weight in kg
3. **Energy Data (optional):** kWh consumed

**On submit flow:**
1. `POST /events` — creates the event record
2. If waste weight was entered: `POST /waste-log` — adds waste entry (this fires the compound trigger in Oracle which auto-computes the eco-score)
3. If energy was entered: `POST /energy-log`
4. If any waste/energy was added: `POST /events/{id}/recalculate-score` to ensure score is fresh
5. Shows a success screen with the event name and the computed eco-score badge
6. Two buttons: "View Event" (navigates to the event detail page) and "Add Another" (resets the form)

**Validation:** All fields validated before submission. Participant count must be > 0. Required fields show red error messages inline.

---

### Reports (`/reports`)
**Purpose:** Analytics, rankings, and audit trail. Three tabs:

**Tab 1 — Eco Rankings:**
- Full ranked table of all events ordered by eco-score descending
- Columns: Rank (#1, #2...), Event Name (links to detail page), Organizer, Participants, Total Waste (kg), Energy (kWh), Eco Score badge
- Data from `GET /reports/rankings` which queries the `Event_Sustainability_Report` Oracle view

**Tab 2 — Annual Summary:**
- Year selector dropdown (2024 or 2025) + "Load Summary" button
- On load: calls `GET /reports/annual/{year}`
- Shows 4 summary cards: Total Events, Total Waste (kg), Total Energy (kWh), Avg Eco Score
- Below cards: table of individual events in that year with waste, energy, and eco-score
- Demonstrates the `Annual_Sustainability_Summary` cursor logic on the backend

**Tab 3 — Audit Log:**
- Table showing all Event INSERT/UPDATE/DELETE operations with their timestamps
- Action column uses colored badges: INSERT = blue, UPDATE = yellow, DELETE = red
- Data from `GET /audit-log`, populated automatically by `trg_audit_event` Oracle trigger

---

## Key Design Decisions

**Why compound trigger instead of simple row trigger for eco-score?**
A simple `AFTER INSERT FOR EACH ROW` trigger on Waste_Log would call `Calculate_Eco_Score`, which queries Waste_Log inside the same transaction. Oracle raises `ORA-04091 (mutating table)` because the table is being modified while being read. The compound trigger separates collection (row phase) from processing (statement phase), fully avoiding this issue.

**Why no COMMIT inside `Update_Eco_Score`?**
The procedure is called both from triggers (inside a larger transaction) and from standalone anonymous blocks. Putting COMMIT inside would cause `ORA-04092 (cannot COMMIT in a trigger)` when called from a trigger. Instead, COMMIT is placed in the calling code.

**Why `Event_Resource` instead of `Resource`?**
`RESOURCE` is a reserved keyword in Oracle SQL and cannot be used as a table name. All references in SQL files and the backend use `Event_Resource`.

**Why no ORM in the backend?**
Course requirement. All database access uses raw SQL strings passed to `oracledb` cursor objects. This also makes the SQL visible and auditable, which is appropriate for a DBMS course project.
