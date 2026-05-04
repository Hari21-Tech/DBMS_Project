from datetime import date
from typing import Optional

import oracledb
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware

from database import get_connection
from models import (
    AnnualSummaryOut,
    AuditLogOut,
    EcoScoreOut,
    EnergyLogCreate,
    EnergyLogOut,
    EventCreate,
    EventDetailOut,
    EventOut,
    OrganizerOut,
    RankingOut,
    ResourceOut,
    WasteLogCreate,
    WasteLogOut,
)

app = FastAPI(
    title="Sustainable Event Management API",
    description="Backend for Eco-Funding DBMS Project — UCS310, Thapar Institute",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── Helpers ──────────────────────────────────────────────────

def _next_id(cursor, sequence: str) -> int:
    cursor.execute(f"SELECT {sequence}.NEXTVAL FROM DUAL")
    return cursor.fetchone()[0]


def _to_date(d) -> Optional[date]:
    if d is None:
        return None
    if isinstance(d, date):
        return d
    return d.date() if hasattr(d, "date") else d


# ── Organizers ───────────────────────────────────────────────

@app.get("/organizers", response_model=list[OrganizerOut], tags=["Organizers"])
def list_organizers():
    with get_connection() as conn:
        cur = conn.cursor()
        cur.execute("SELECT organizer_id, name, contact FROM Organizer ORDER BY name")
        rows = cur.fetchall()
    return [OrganizerOut(organizer_id=r[0], name=r[1], contact=r[2]) for r in rows]


# ── Events ───────────────────────────────────────────────────

@app.get("/events", response_model=list[EventOut], tags=["Events"])
def list_events():
    sql = """
        SELECT e.event_id, e.event_name, e.event_date, e.participant_count,
               e.organizer_id, o.name, es.score, es.category
        FROM Event e
        JOIN Organizer o        ON e.organizer_id = o.organizer_id
        LEFT JOIN Eco_Score es  ON e.event_id = es.event_id
        ORDER BY e.event_date DESC
    """
    with get_connection() as conn:
        cur = conn.cursor()
        cur.execute(sql)
        rows = cur.fetchall()
    return [
        EventOut(
            event_id=r[0], event_name=r[1], event_date=_to_date(r[2]),
            participant_count=r[3], organizer_id=r[4],
            organizer_name=r[5], eco_score=r[6], eco_category=r[7],
        )
        for r in rows
    ]


@app.get("/events/{event_id}", response_model=EventDetailOut, tags=["Events"])
def get_event(event_id: int):
    with get_connection() as conn:
        cur = conn.cursor()

        cur.execute("""
            SELECT e.event_id, e.event_name, e.event_date, e.participant_count, o.name
            FROM Event e JOIN Organizer o ON e.organizer_id = o.organizer_id
            WHERE e.event_id = :1
        """, [event_id])
        row = cur.fetchone()
        if not row:
            raise HTTPException(status_code=404, detail="Event not found")

        event_id_, name, ev_date, participants, organizer = row

        cur.execute("""
            SELECT r.resource_id, rt.type_name, rt.eco_flag,
                   r.quantity_expected, r.quantity_actual
            FROM Event_Resource r JOIN Resource_Type rt ON r.type_id = rt.type_id
            WHERE r.event_id = :1
        """, [event_id])
        resources = [
            ResourceOut(resource_id=r[0], type_name=r[1], eco_flag=r[2],
                        quantity_expected=r[3], quantity_actual=r[4])
            for r in cur.fetchall()
        ]

        cur.execute("""
            SELECT waste_id, event_id, waste_type, weight
            FROM Waste_Log WHERE event_id = :1
        """, [event_id])
        waste_logs = [
            WasteLogOut(waste_id=r[0], event_id=r[1], waste_type=r[2], weight=r[3])
            for r in cur.fetchall()
        ]

        cur.execute("""
            SELECT energy_id, event_id, units_consumed
            FROM Energy_Log WHERE event_id = :1
        """, [event_id])
        energy_logs = [
            EnergyLogOut(energy_id=r[0], event_id=r[1], units_consumed=r[2])
            for r in cur.fetchall()
        ]

        cur.execute("""
            SELECT event_id, score, category FROM Eco_Score WHERE event_id = :1
        """, [event_id])
        es_row = cur.fetchone()
        eco_score = EcoScoreOut(event_id=es_row[0], score=es_row[1], category=es_row[2]) if es_row else None

    return EventDetailOut(
        event_id=event_id_, event_name=name, event_date=_to_date(ev_date),
        participant_count=participants, organizer_name=organizer,
        resources=resources, waste_logs=waste_logs,
        energy_logs=energy_logs, eco_score=eco_score,
    )


@app.post("/events", response_model=EventOut, status_code=201, tags=["Events"])
def create_event(payload: EventCreate):
    with get_connection() as conn:
        cur = conn.cursor()
        new_id = _next_id(cur, "seq_event")
        cur.execute("""
            INSERT INTO Event (event_id, event_name, event_date, participant_count, organizer_id)
            VALUES (:1, :2, :3, :4, :5)
        """, [new_id, payload.event_name, payload.event_date,
              payload.participant_count, payload.organizer_id])
        conn.commit()

        cur.execute("""
            SELECT e.event_id, e.event_name, e.event_date, e.participant_count,
                   e.organizer_id, o.name, NULL, NULL
            FROM Event e JOIN Organizer o ON e.organizer_id = o.organizer_id
            WHERE e.event_id = :1
        """, [new_id])
        r = cur.fetchone()

    return EventOut(
        event_id=r[0], event_name=r[1], event_date=_to_date(r[2]),
        participant_count=r[3], organizer_id=r[4], organizer_name=r[5],
    )


# ── Waste Log ────────────────────────────────────────────────

@app.post("/waste-log", response_model=WasteLogOut, status_code=201, tags=["Logs"])
def add_waste_log(payload: WasteLogCreate):
    try:
        with get_connection() as conn:
            cur = conn.cursor()
            new_id = _next_id(cur, "seq_waste")
            cur.execute("""
                INSERT INTO Waste_Log (waste_id, event_id, waste_type, weight)
                VALUES (:1, :2, :3, :4)
            """, [new_id, payload.event_id, payload.waste_type, payload.weight])
            conn.commit()
    except oracledb.DatabaseError as e:
        raise HTTPException(status_code=400, detail=str(e))

    return WasteLogOut(waste_id=new_id, event_id=payload.event_id,
                       waste_type=payload.waste_type, weight=payload.weight)


# ── Energy Log ───────────────────────────────────────────────

@app.post("/energy-log", response_model=EnergyLogOut, status_code=201, tags=["Logs"])
def add_energy_log(payload: EnergyLogCreate):
    try:
        with get_connection() as conn:
            cur = conn.cursor()
            new_id = _next_id(cur, "seq_energy")
            cur.execute("""
                INSERT INTO Energy_Log (energy_id, event_id, units_consumed)
                VALUES (:1, :2, :3)
            """, [new_id, payload.event_id, payload.units_consumed])
            conn.commit()
    except oracledb.DatabaseError as e:
        raise HTTPException(status_code=400, detail=str(e))

    return EnergyLogOut(energy_id=new_id, event_id=payload.event_id,
                        units_consumed=payload.units_consumed)


# ── Reports ──────────────────────────────────────────────────

@app.get("/reports/rankings", response_model=list[RankingOut], tags=["Reports"])
def get_rankings():
    sql = """
        SELECT
            ROWNUM AS rank_pos,
            event_id, event_name, organizer_name,
            participant_count, total_waste_kg, energy_kwh,
            eco_score, eco_category
        FROM Event_Sustainability_Report
        ORDER BY eco_score DESC NULLS LAST
    """
    with get_connection() as conn:
        cur = conn.cursor()
        cur.execute(sql)
        rows = cur.fetchall()
    return [
        RankingOut(
            rank=i + 1, event_id=r[1], event_name=r[2], organizer_name=r[3],
            participant_count=r[4], total_waste_kg=float(r[5] or 0),
            energy_kwh=float(r[6] or 0), eco_score=r[7], eco_category=r[8],
        )
        for i, r in enumerate(rows)
    ]


@app.get("/reports/annual/{year}", response_model=AnnualSummaryOut, tags=["Reports"])
def get_annual_summary(year: int):
    sql = """
        SELECT e.event_id, e.event_name,
               NVL(SUM(w.weight), 0)      AS total_waste,
               NVL(el.units_consumed, 0)  AS energy_kwh,
               es.score, es.category
        FROM Event e
        LEFT JOIN Waste_Log w    ON e.event_id = w.event_id
        LEFT JOIN Energy_Log el  ON e.event_id = el.event_id
        LEFT JOIN Eco_Score es   ON e.event_id = es.event_id
        WHERE EXTRACT(YEAR FROM e.event_date) = :1
        GROUP BY e.event_id, e.event_name, el.units_consumed, es.score, es.category
        ORDER BY e.event_id
    """
    with get_connection() as conn:
        cur = conn.cursor()
        cur.execute(sql, [year])
        rows = cur.fetchall()

    if not rows:
        raise HTTPException(status_code=404, detail=f"No events found for year {year}")

    events = []
    total_waste = 0.0
    total_energy = 0.0
    scores = []
    for r in rows:
        total_waste += float(r[2] or 0)
        total_energy += float(r[3] or 0)
        if r[4] is not None:
            scores.append(float(r[4]))
        events.append({
            "event_id": r[0], "event_name": r[1],
            "total_waste_kg": float(r[2] or 0),
            "energy_kwh": float(r[3] or 0),
            "eco_score": r[4], "eco_category": r[5],
        })

    return AnnualSummaryOut(
        year=year,
        total_events=len(rows),
        total_waste_kg=round(total_waste, 2),
        total_energy_kwh=round(total_energy, 2),
        avg_eco_score=round(sum(scores) / len(scores), 2) if scores else None,
        events=events,
    )


# ── Audit Log ────────────────────────────────────────────────

@app.get("/audit-log", response_model=list[AuditLogOut], tags=["Audit"])
def get_audit_log(limit: int = 50):
    sql = """
        SELECT al.log_id, al.event_id, e.event_name, al.action,
               TO_CHAR(al.log_timestamp, 'DD-MON-YYYY HH24:MI:SS')
        FROM Audit_Log al
        LEFT JOIN Event e ON al.event_id = e.event_id
        ORDER BY al.log_timestamp DESC
        FETCH FIRST :1 ROWS ONLY
    """
    with get_connection() as conn:
        cur = conn.cursor()
        cur.execute(sql, [limit])
        rows = cur.fetchall()
    return [
        AuditLogOut(log_id=r[0], event_id=r[1], event_name=r[2],
                    action=r[3], log_timestamp=r[4])
        for r in rows
    ]


# ── Eco Score (force recalculate) ────────────────────────────

@app.post("/events/{event_id}/recalculate-score", response_model=EcoScoreOut, tags=["Events"])
def recalculate_score(event_id: int):
    with get_connection() as conn:
        cur = conn.cursor()
        cur.callproc("Update_Eco_Score", [event_id])
        conn.commit()
        cur.execute("SELECT event_id, score, category FROM Eco_Score WHERE event_id = :1",
                    [event_id])
        row = cur.fetchone()
    if not row:
        raise HTTPException(status_code=404, detail="Eco score not found after calculation")
    return EcoScoreOut(event_id=row[0], score=row[1], category=row[2])