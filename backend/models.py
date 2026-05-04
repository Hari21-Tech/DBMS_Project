from datetime import date
from typing import Optional

from pydantic import BaseModel, Field


# ── Organizer ────────────────────────────────────────────────
class OrganizerOut(BaseModel):
    organizer_id: int
    name: str
    contact: str


# ── Event ────────────────────────────────────────────────────
class EventCreate(BaseModel):
    event_name: str = Field(..., min_length=1, max_length=150)
    event_date: date
    participant_count: int = Field(..., gt=0)
    organizer_id: int


class EventOut(BaseModel):
    event_id: int
    event_name: str
    event_date: date
    participant_count: int
    organizer_id: int
    organizer_name: Optional[str] = None
    eco_score: Optional[float] = None
    eco_category: Optional[str] = None


# ── Waste Log ────────────────────────────────────────────────
class WasteLogCreate(BaseModel):
    event_id: int
    waste_type: str = Field(..., min_length=1, max_length=50)
    weight: float = Field(..., gt=0, le=10000)


class WasteLogOut(BaseModel):
    waste_id: int
    event_id: int
    waste_type: str
    weight: float


# ── Energy Log ───────────────────────────────────────────────
class EnergyLogCreate(BaseModel):
    event_id: int
    units_consumed: float = Field(..., ge=0)


class EnergyLogOut(BaseModel):
    energy_id: int
    event_id: int
    units_consumed: float


# ── Eco Score ────────────────────────────────────────────────
class EcoScoreOut(BaseModel):
    event_id: int
    score: float
    category: str


# ── Event Detail (full breakdown) ────────────────────────────
class ResourceOut(BaseModel):
    resource_id: int
    type_name: str
    eco_flag: str
    quantity_expected: float
    quantity_actual: Optional[float] = None


class EventDetailOut(BaseModel):
    event_id: int
    event_name: str
    event_date: date
    participant_count: int
    organizer_name: str
    resources: list[ResourceOut]
    waste_logs: list[WasteLogOut]
    energy_logs: list[EnergyLogOut]
    eco_score: Optional[EcoScoreOut] = None


# ── Rankings ─────────────────────────────────────────────────
class RankingOut(BaseModel):
    rank: int
    event_id: int
    event_name: str
    organizer_name: str
    participant_count: int
    total_waste_kg: float
    energy_kwh: float
    eco_score: Optional[float] = None
    eco_category: Optional[str] = None


# ── Audit Log ────────────────────────────────────────────────
class AuditLogOut(BaseModel):
    log_id: int
    event_id: Optional[int] = None
    event_name: Optional[str] = None
    action: str
    log_timestamp: str


# ── Annual Summary ───────────────────────────────────────────
class AnnualSummaryOut(BaseModel):
    year: int
    total_events: int
    total_waste_kg: float
    total_energy_kwh: float
    avg_eco_score: Optional[float] = None
    events: list[dict]
