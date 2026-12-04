import asyncio
import json
import os
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any

from fastapi import FastAPI, HTTPException, Response
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel

from db import get_conn, hash_password, init_db, load_rates, verify_password
from gemini_agent import (
    analyze_items_internet_prices,
    audit_kacha_parchi,
    audit_midjob_upsell,
    diagnose_fault,
    parse_karigar_voice_bid,
    synthesize_urdu_tts,
    translate_chat_message,
    verify_before_after,
)

init_db()

app = FastAPI(
    title="UstaadAI Backend",
    version="2.0.0",
    telemetry={"tracing": False, "metrics": False, "logs": False},
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

_subscribers: dict[str, list[asyncio.Queue[str]]] = {}


def _now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


async def _broadcast(job_id: str, event_type: str, payload: dict[str, Any]) -> None:
    queues = _subscribers.get(job_id, [])
    msg = json.dumps({"type": event_type, "data": payload})
    for q in list(queues):
        await q.put(msg)


# --- Auth Models ---
class CustomerRegisterRequest(BaseModel):
    name: str
    phone: str
    password: str = "demo123"
    city: str = "Lahore"
    area: str = "Gulberg III"


class CustomerLoginRequest(BaseModel):
    phone: str
    password: str = "demo123"


class KarigarRegisterRequest(BaseModel):
    name: str
    phone: str
    password: str = "demo123"
    trade: str  # plumbing | electrical | carpentry | ac_appliance
    tier: str = "moderate"  # economy | moderate | master
    city: str = "Lahore"
    area: str = "Gulberg III"
    skills: list[str] = []


class KarigarLoginAuthRequest(BaseModel):
    phone: str
    password: str = "demo123"


# --- Job / Bid Models ---
class DiagnoseRequest(BaseModel):
    trade_hint: str = ""
    description: str
    city: str = "Lahore"
    area: str = "Gulberg III"
    image_b64: str | None = None
    image_mime: str = "image/jpeg"
    audio_b64: str | None = None
    audio_mime: str = "audio/wav"


class CreateJobRequest(BaseModel):
    customer_id: str = "c-demo"
    customer_name: str = "Ayesha Khan"
    title: str
    trade: str
    service_tier: str = "moderate"  # economy | moderate | master
    city: str
    area: str
    description: str
    customer_offer_pkr: int
    ai_min_pkr: int
    ai_max_pkr: int
    danger_level: str
    danger_alert: str
    shutoff_steps: list[str]
    required_tools: list[str]
    before_image_b64: str | None = None


class BidRequest(BaseModel):
    karigar_id: str
    transcript_or_text: str = ""
    quoted_pkr: int | None = None
    eta_minutes: int | None = None
    brings_parts: bool = True
    items_to_bring: list[dict[str, Any]] = []
    audio_b64: str | None = None
    audio_mime: str = "audio/wav"


class CounterOfferRequest(BaseModel):
    counter_pkr: int


class ChatRequest(BaseModel):
    sender_role: str
    sender_name: str
    text: str


class ItemsCheckRequest(BaseModel):
    items: list[dict[str, Any]]


class ProgressUpdateRequest(BaseModel):
    progress: float  # 0.0 to 1.0


class ParchiAuditRequest(BaseModel):
    notes: str = ""
    image_b64: str | None = None
    image_mime: str = "image/jpeg"


class UpsellAuditRequest(BaseModel):
    claim_text: str
    image_b64: str | None = None
    image_mime: str = "image/jpeg"


class VerifyCompletionRequest(BaseModel):
    after_image_b64: str | None = None


class TtsRequest(BaseModel):
    text: str


class KarigarProfileUpdateRequest(BaseModel):
    skills: list[str] | None = None
    tier: str | None = None


class WalletTransactionRequest(BaseModel):
    action: str  # deposit | withdraw
    amount_pkr: int


class RedeemCoinsRequest(BaseModel):
    cost_coins: int
    reward_name: str


def _hydrate_karigar(row: Any) -> dict[str, Any]:
    item = dict(row)
    item.pop("password_hash", None)
    item["skills"] = json.loads(item.pop("skills_json"))
    item["portfolio"] = json.loads(item.pop("portfolio_json"))
    item["has_spare_parts"] = bool(item["has_spare_parts"])
    item["is_online"] = bool(item["is_online"])
    return item


@app.get("/api/health")
def health() -> dict[str, Any]:
    return {
        "status": "ok",
        "service": "ustaadai-backend",
        "gemini_connected": bool(os.getenv("GEMINI_API_KEY", "").strip()),
        "database": "postgres" if os.getenv("DATABASE_URL", "").strip() else "sqlite",
    }


@app.get("/api/rates")
def get_rates() -> dict[str, Any]:
    return load_rates()


# --- Separate Customer Auth ---
@app.post("/api/auth/customer/register")
def customer_register(req: CustomerRegisterRequest) -> dict[str, Any]:
    conn = get_conn()
    existing = conn.execute("SELECT * FROM customers WHERE phone = ?", (req.phone.strip(),)).fetchone()
    if existing:
        conn.close()
        raise HTTPException(status_code=409, detail="Account with this mobile number already exists. Please Sign In.")
    cid = f"c-{uuid.uuid4().hex[:6]}"
    conn.execute(
        """
        INSERT INTO customers (id, name, phone, password_hash, city, area, wallet_balance_pkr, created_at)
        VALUES (?, ?, ?, ?, ?, ?, 5000, ?)
        """,
        (cid, req.name.strip(), req.phone.strip(), hash_password(req.password), req.city, req.area, _now_iso()),
    )
    conn.commit()
    row = conn.execute("SELECT * FROM customers WHERE id = ?", (cid,)).fetchone()
    conn.close()
    res = dict(row)
    res.pop("password_hash", None)
    res["role"] = "customer"
    return res


@app.post("/api/auth/customer/login")
def customer_login(req: CustomerLoginRequest) -> dict[str, Any]:
    conn = get_conn()
    row = conn.execute("SELECT * FROM customers WHERE phone = ?", (req.phone.strip(),)).fetchone()
    conn.close()
    if not row:
        raise HTTPException(status_code=404, detail="Customer account not found. Please sign up first.")
    if not verify_password(req.password, row["password_hash"]):
        raise HTTPException(status_code=401, detail="Incorrect password")
    res = dict(row)
    res.pop("password_hash", None)
    res["role"] = "customer"
    return res


# --- Separate Skilled Person (Karigar) Auth ---
@app.post("/api/auth/karigar/register")
def karigar_register(req: KarigarRegisterRequest) -> dict[str, Any]:
    conn = get_conn()
    existing = conn.execute("SELECT * FROM karigars WHERE phone = ?", (req.phone.strip(),)).fetchone()
    if existing:
        conn.close()
        raise HTTPException(status_code=409, detail="Worker account with this mobile number already exists. Please Sign In.")

    kid = f"k-{uuid.uuid4().hex[:6]}"
    skills = (req.skills or [req.trade])[:2]
    tier = req.tier if req.tier in {"economy", "moderate", "master"} else "moderate"
    conn.execute(
        """
        INSERT INTO karigars (
            id, name, urdu_name, trade, tier, skills_json, city, area, phone, password_hash,
            rating, verified_fixes, has_spare_parts, is_online, distance_km, eta_minutes,
            lat, lng, wallet_balance_pkr, coins, portfolio_json
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 4.8, 5, 1, 1, 1.9, 14, 31.5204, 74.3587, 3500, 150, '[]')
        """,
        (kid, req.name.strip(), req.name.strip(), req.trade, tier, json.dumps(skills), req.city, req.area, req.phone.strip(), hash_password(req.password)),
    )
    conn.commit()
    row = conn.execute("SELECT * FROM karigars WHERE id = ?", (kid,)).fetchone()
    conn.close()
    res = _hydrate_karigar(row)
    res["role"] = "karigar"
    return res


@app.post("/api/auth/karigar/login")
def karigar_login_auth(req: KarigarLoginAuthRequest) -> dict[str, Any]:
    conn = get_conn()
    row = conn.execute("SELECT * FROM karigars WHERE phone = ?", (req.phone.strip(),)).fetchone()
    if not row:
        conn.close()
        raise HTTPException(status_code=404, detail="Karigar account not found. Please register with your profession.")
    if not verify_password(req.password, row["password_hash"]):
        conn.close()
        raise HTTPException(status_code=401, detail="Incorrect password")
    conn.execute("UPDATE karigars SET is_online = 1 WHERE id = ?", (row["id"],))
    conn.commit()
    res = _hydrate_karigar(row)
    conn.close()
    res["is_online"] = True
    res["role"] = "karigar"
    return res


@app.get("/api/auth/profile/{role}/{user_id}")
def get_synced_profile(role: str, user_id: str) -> dict[str, Any]:
    """Fetch latest synced profile (wallet, coins, skills, tier) on app reopen."""
    conn = get_conn()
    if role == "customer":
        row = conn.execute("SELECT * FROM customers WHERE id = ?", (user_id,)).fetchone()
        conn.close()
        if not row:
            raise HTTPException(status_code=404, detail="Customer not found")
        res = dict(row)
        res.pop("password_hash", None)
        res["role"] = "customer"
        return res
    row = conn.execute("SELECT * FROM karigars WHERE id = ?", (user_id,)).fetchone()
    conn.close()
    if not row:
        raise HTTPException(status_code=404, detail="Karigar not found")
    res = _hydrate_karigar(row)
    res["role"] = "karigar"
    return res


@app.get("/api/karigars")
def list_karigars(trade: str = "", tier: str = "", q: str = "") -> list[dict[str, Any]]:
    conn = get_conn()
    rows = conn.execute("SELECT * FROM karigars ORDER BY rating DESC").fetchall()
    conn.close()
    result = []
    query = q.lower().strip()
    for r in rows:
        item = _hydrate_karigar(r)
        if trade and item["trade"] != trade:
            continue
        if tier and item["tier"] != tier:
            continue
        if query:
            hay = f"{item['name']} {item['trade']} {item['tier']} {item['city']} {item['area']} {' '.join(item['skills'])}".lower()
            if query not in hay:
                continue
        result.append(item)
    return result


@app.post("/api/karigars/{karigar_id}/toggle-online")
def toggle_online(karigar_id: str) -> dict[str, Any]:
    conn = get_conn()
    row = conn.execute("SELECT is_online FROM karigars WHERE id = ?", (karigar_id,)).fetchone()
    if not row:
        conn.close()
        raise HTTPException(status_code=404, detail="Karigar not found")
    new_val = 0 if row["is_online"] else 1
    conn.execute("UPDATE karigars SET is_online = ? WHERE id = ?", (new_val, karigar_id))
    conn.commit()
    conn.close()
    return {"id": karigar_id, "is_online": bool(new_val)}


@app.patch("/api/karigars/{karigar_id}/profile")
def update_karigar_profile(karigar_id: str, req: KarigarProfileUpdateRequest) -> dict[str, Any]:
    conn = get_conn()
    row = conn.execute("SELECT * FROM karigars WHERE id = ?", (karigar_id,)).fetchone()
    if not row:
        conn.close()
        raise HTTPException(status_code=404, detail="Karigar not found")
    if req.skills is not None:
        conn.execute("UPDATE karigars SET skills_json = ? WHERE id = ?", (json.dumps(req.skills), karigar_id))
    if req.tier in {"economy", "moderate", "master"}:
        conn.execute("UPDATE karigars SET tier = ? WHERE id = ?", (req.tier, karigar_id))
    conn.commit()
    updated = _hydrate_karigar(conn.execute("SELECT * FROM karigars WHERE id = ?", (karigar_id,)).fetchone())
    conn.close()
    return updated


@app.post("/api/wallet/{role}/{user_id}/transaction")
def wallet_transaction(role: str, user_id: str, req: WalletTransactionRequest) -> dict[str, Any]:
    if req.amount_pkr <= 0:
        raise HTTPException(status_code=400, detail="Amount must be positive")
    table = "customers" if role == "customer" else "karigars"
    conn = get_conn()
    row = conn.execute(f"SELECT wallet_balance_pkr FROM {table} WHERE id = ?", (user_id,)).fetchone()
    if not row:
        conn.close()
        raise HTTPException(status_code=404, detail="Account not found")
    bal = int(row["wallet_balance_pkr"] or 0)
    if req.action == "deposit":
        bal += req.amount_pkr
    elif req.action == "withdraw":
        if req.amount_pkr > bal:
            conn.close()
            raise HTTPException(status_code=400, detail="Insufficient wallet balance")
        bal -= req.amount_pkr
    else:
        conn.close()
        raise HTTPException(status_code=400, detail="Invalid action")
    conn.execute(f"UPDATE {table} SET wallet_balance_pkr = ? WHERE id = ?", (bal, user_id))
    conn.commit()
    conn.close()
    return {"id": user_id, "role": role, "wallet_balance_pkr": bal}


@app.post("/api/karigars/{karigar_id}/redeem-coins")
def redeem_coins(karigar_id: str, req: RedeemCoinsRequest) -> dict[str, Any]:
    conn = get_conn()
    row = conn.execute("SELECT coins FROM karigars WHERE id = ?", (karigar_id,)).fetchone()
    if not row:
        conn.close()
        raise HTTPException(status_code=404, detail="Karigar not found")
    coins = int(row["coins"] or 0)
    if req.cost_coins > coins:
        conn.close()
        raise HTTPException(status_code=400, detail="Not enough Ustaad Coins yet")
    new_coins = coins - req.cost_coins
    conn.execute("UPDATE karigars SET coins = ? WHERE id = ?", (new_coins, karigar_id))
    conn.commit()
    conn.close()
    return {"id": karigar_id, "coins": new_coins, "redeemed": req.reward_name}


@app.post("/api/agent/diagnose")
def api_diagnose(req: DiagnoseRequest) -> dict[str, Any]:
    return diagnose_fault(
        trade_hint=req.trade_hint,
        description=req.description,
        city=req.city,
        image_b64=req.image_b64,
        image_mime=req.image_mime,
        audio_b64=req.audio_b64,
        audio_mime=req.audio_mime,
    )


def _assign_bid_badges(bids: list[dict[str, Any]]) -> list[dict[str, Any]]:
    if not bids:
        return bids
    min_price = min(b["quoted_pkr"] for b in bids)
    min_eta = min(b["eta_minutes"] for b in bids)
    max_fixes = max(b["verified_fixes"] for b in bids)
    for b in bids:
        if b["quoted_pkr"] == min_price:
            b["badge"] = "Best Value"
        elif b["eta_minutes"] == min_eta:
            b["badge"] = "Fastest Arrival"
        elif b["verified_fixes"] == max_fixes:
            b["badge"] = "Master Specialist"
        else:
            b["badge"] = "Verified Karigar"
    return bids


def _hydrate_job(conn: Any, row: Any) -> dict[str, Any]:
    j = dict(row)
    j["shutoff_steps"] = json.loads(j.pop("shutoff_steps_json"))
    j["required_tools"] = json.loads(j.pop("required_tools_json"))
    j["requested_items"] = json.loads(j.pop("requested_items_json") or "[]")
    w = j.pop("warranty_json")
    j["warranty"] = json.loads(w) if w else None
    bids = []
    for b in conn.execute("SELECT * FROM bids WHERE job_id = ? ORDER BY quoted_pkr ASC", (j["id"],)).fetchall():
        bd = dict(b)
        bd["brings_parts"] = bool(bd["brings_parts"])
        bd["items_to_bring"] = json.loads(bd.pop("items_to_bring_json") or "[]")
        bids.append(bd)
    j["bids"] = _assign_bid_badges(bids)
    j["messages"] = [
        dict(m)
        for m in conn.execute("SELECT * FROM messages WHERE job_id = ? ORDER BY created_at ASC", (j["id"],)).fetchall()
    ]
    audits = []
    for a in conn.execute("SELECT * FROM audit_logs WHERE job_id = ? ORDER BY created_at DESC", (j["id"],)).fetchall():
        ad = dict(a)
        ad["details"] = json.loads(ad.pop("details_json"))
        audits.append(ad)
    j["audits"] = audits
    return j


@app.get("/api/jobs")
def list_jobs(trade: str = "", tier: str = "") -> list[dict[str, Any]]:
    conn = get_conn()
    rows = conn.execute("SELECT * FROM jobs ORDER BY created_at DESC").fetchall()
    jobs = []
    for r in rows:
        if trade and r["trade"] != trade:
            continue
        if tier and r["service_tier"] != tier:
            continue
        jobs.append(_hydrate_job(conn, r))
    conn.close()
    return jobs


@app.get("/api/jobs/{job_id}")
def get_job(job_id: str) -> dict[str, Any]:
    conn = get_conn()
    row = conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone()
    if not row:
        conn.close()
        raise HTTPException(status_code=404, detail="Job not found")
    job = _hydrate_job(conn, row)
    conn.close()
    return job


@app.post("/api/jobs")
async def create_job(req: CreateJobRequest) -> dict[str, Any]:
    conn = get_conn()
    job_id = f"job-{uuid.uuid4().hex[:6]}"
    now = _now_iso()
    tier = req.service_tier if req.service_tier in {"economy", "moderate", "master"} else "moderate"

    default_items = [
        {"name": t, "price_pkr": 450 if i == 0 else 250}
        for i, t in enumerate(req.required_tools[:2])
    ]

    conn.execute(
        """
        INSERT INTO jobs (
            id, customer_id, customer_name, title, trade, service_tier, city, area, description,
            customer_offer_pkr, ai_min_pkr, ai_max_pkr, danger_level, danger_alert,
            shutoff_steps_json, required_tools_json, requested_items_json, status,
            karigar_progress, before_image_b64, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'bidding', 0.0, ?, ?)
        """,
        (
            job_id,
            req.customer_id,
            req.customer_name,
            req.title,
            req.trade,
            tier,
            req.city,
            req.area,
            req.description,
            req.customer_offer_pkr,
            req.ai_min_pkr,
            req.ai_max_pkr,
            req.danger_level,
            req.danger_alert,
            json.dumps(req.shutoff_steps),
            json.dumps(req.required_tools),
            json.dumps(default_items),
            req.before_image_b64,
            now,
        ),
    )

    # Seed realistic nearby Karigar bids in this profession (inDrive radar)
    matching = conn.execute(
        "SELECT * FROM karigars WHERE trade = ? AND is_online = 1 LIMIT 3",
        (req.trade,),
    ).fetchall()
    for idx, k in enumerate(matching):
        bid_id = f"bid-{uuid.uuid4().hex[:6]}"
        tier_mult = 0.85 if k["tier"] == "economy" else (1.15 if k["tier"] == "master" else 1.0)
        quoted = int(round((req.customer_offer_pkr * tier_mult) / 50) * 50)
        eta = k["eta_minutes"] + (idx * 4)
        conn.execute(
            """
            INSERT INTO bids (
                id, job_id, karigar_id, karigar_name, trade, tier, quoted_pkr,
                eta_minutes, distance_km, brings_parts, items_to_bring_json, rating, verified_fixes,
                note_urdu, note_english, status, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?)
            """,
            (
                bid_id,
                job_id,
                k["id"],
                k["name"],
                k["trade"],
                k["tier"],
                quoted,
                eta,
                k["distance_km"],
                k["has_spare_parts"],
                json.dumps(default_items),
                k["rating"],
                k["verified_fixes"],
                f"میں {eta} منٹ میں پہنچ سکتا ہوں، ضروری سامان ساتھ لاؤں گا۔",
                f"Available in {eta} mins ({k['tier'].title()} tier). Can bring necessary hardware parts.",
                now,
            ),
        )

    conn.commit()
    row = conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone()
    job = _hydrate_job(conn, row)
    conn.close()
    return job


@app.post("/api/jobs/{job_id}/bids")
async def submit_bid(job_id: str, req: BidRequest) -> dict[str, Any]:
    conn = get_conn()
    job_row = conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone()
    k_row = conn.execute("SELECT * FROM karigars WHERE id = ?", (req.karigar_id,)).fetchone()
    if not job_row or not k_row:
        conn.close()
        raise HTTPException(status_code=404, detail="Job or Karigar not found")

    parsed = parse_karigar_voice_bid(req.transcript_or_text, req.audio_b64, req.audio_mime)
    quoted = req.quoted_pkr or parsed.get("quoted_pkr", job_row["customer_offer_pkr"])
    eta = req.eta_minutes or parsed.get("eta_minutes", 15)
    bid_id = f"bid-{uuid.uuid4().hex[:6]}"
    now = _now_iso()
    conn.execute(
        """
        INSERT INTO bids (
            id, job_id, karigar_id, karigar_name, trade, tier, quoted_pkr,
            eta_minutes, distance_km, brings_parts, items_to_bring_json, rating, verified_fixes,
            note_urdu, note_english, status, created_at
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?)
        """,
        (
            bid_id,
            job_id,
            k_row["id"],
            k_row["name"],
            k_row["trade"],
            k_row["tier"],
            quoted,
            eta,
            k_row["distance_km"],
            1 if req.brings_parts else 0,
            json.dumps(req.items_to_bring),
            k_row["rating"],
            k_row["verified_fixes"],
            parsed.get("note_urdu", req.transcript_or_text),
            parsed.get("note_english", f"Quoted PKR {quoted}, ETA {eta} mins."),
            now,
        ),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return {"job": updated, "parsed_voice": parsed}


@app.post("/api/jobs/{job_id}/bids/{bid_id}/counter")
async def counter_bid(job_id: str, bid_id: str, req: CounterOfferRequest) -> dict[str, Any]:
    """inDrive-style bargaining: customer counters a Karigar's quoted price."""
    conn = get_conn()
    conn.execute(
        "UPDATE bids SET counter_offer_pkr = ?, quoted_pkr = ? WHERE id = ? AND job_id = ?",
        (req.counter_pkr, req.counter_pkr, bid_id, job_id),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return updated


@app.post("/api/jobs/{job_id}/bids/{bid_id}/accept")
async def accept_bid(job_id: str, bid_id: str) -> dict[str, Any]:
    conn = get_conn()
    bid = conn.execute("SELECT * FROM bids WHERE id = ? AND job_id = ?", (bid_id, job_id)).fetchone()
    if not bid:
        conn.close()
        raise HTTPException(status_code=404, detail="Bid not found")
    conn.execute("UPDATE bids SET status = 'declined' WHERE job_id = ?", (job_id,))
    conn.execute("UPDATE bids SET status = 'accepted' WHERE id = ?", (bid_id,))
    conn.execute(
        "UPDATE jobs SET status = 'en_route', accepted_bid_id = ?, accepted_karigar_id = ?, karigar_progress = 0.25 WHERE id = ?",
        (bid_id, bid["karigar_id"], job_id),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return updated


@app.post("/api/jobs/{job_id}/bids/{bid_id}/decline")
async def decline_bid(job_id: str, bid_id: str) -> dict[str, Any]:
    conn = get_conn()
    conn.execute("UPDATE bids SET status = 'declined' WHERE id = ? AND job_id = ?", (bid_id, job_id))
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return updated


@app.post("/api/jobs/{job_id}/progress")
async def update_progress(job_id: str, req: ProgressUpdateRequest) -> dict[str, Any]:
    """Update live Google Maps route progression (0.0 -> 1.0)."""
    conn = get_conn()
    p = max(0.0, min(1.0, req.progress))
    new_status = "working" if p >= 1.0 else "en_route"
    conn.execute(
        "UPDATE jobs SET karigar_progress = ?, status = ? WHERE id = ?",
        (p, new_status, job_id),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return updated


@app.post("/api/jobs/{job_id}/status/{new_status}")
async def update_job_status(job_id: str, new_status: str) -> dict[str, Any]:
    if new_status not in {"bidding", "en_route", "working", "verified"}:
        raise HTTPException(status_code=400, detail="Invalid status")
    conn = get_conn()
    conn.execute("UPDATE jobs SET status = ? WHERE id = ?", (new_status, job_id))
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return updated


@app.post("/api/jobs/{job_id}/messages")
async def post_message(job_id: str, req: ChatRequest) -> dict[str, Any]:
    tr = translate_chat_message(req.text, req.sender_role)
    conn = get_conn()
    msg_id = f"msg-{uuid.uuid4().hex[:6]}"
    now = _now_iso()
    conn.execute(
        """
        INSERT INTO messages (id, job_id, sender_role, sender_name, original_text, translated_text, language, created_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """,
        (msg_id, job_id, req.sender_role, req.sender_name, req.text, tr["translated_text"], tr["language"], now),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return updated


@app.post("/api/jobs/{job_id}/check-items")
async def check_items_internet(job_id: str, req: ItemsCheckRequest) -> dict[str, Any]:
    """AI analyzes requested hardware item prices from the internet & local PKR market."""
    conn = get_conn()
    job_row = conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone()
    if not job_row:
        conn.close()
        raise HTTPException(status_code=404, detail="Job not found")

    result = analyze_items_internet_prices(job_row["trade"], req.items, job_row["city"])
    aid = f"aud-{uuid.uuid4().hex[:6]}"
    conn.execute(
        "UPDATE jobs SET requested_items_json = ? WHERE id = ?",
        (json.dumps(req.items), job_id),
    )
    conn.execute(
        """
        INSERT INTO audit_logs (id, job_id, audit_type, summary, verdict, flagged_overcharge_pkr, details_json, created_at)
        VALUES (?, ?, 'internet_item_check', ?, ?, ?, ?, ?)
        """,
        (
            aid,
            job_id,
            result.get("summary", ""),
            result.get("verdict", "FAIR"),
            int(result.get("flagged_overcharge_pkr", 0)),
            json.dumps(result),
            _now_iso(),
        ),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return {"audit": result, "job": updated}


@app.post("/api/jobs/{job_id}/audit-parchi")
async def api_audit_parchi(job_id: str, req: ParchiAuditRequest) -> dict[str, Any]:
    conn = get_conn()
    job_row = conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone()
    if not job_row:
        conn.close()
        raise HTTPException(status_code=404, detail="Job not found")
    result = audit_kacha_parchi(job_row["trade"], req.notes, req.image_b64, req.image_mime)
    aid = f"aud-{uuid.uuid4().hex[:6]}"
    conn.execute(
        """
        INSERT INTO audit_logs (id, job_id, audit_type, summary, verdict, flagged_overcharge_pkr, details_json, created_at)
        VALUES (?, ?, 'kacha_parchi', ?, ?, ?, ?, ?)
        """,
        (
            aid,
            job_id,
            result.get("summary", ""),
            result.get("verdict", "FAIR"),
            int(result.get("flagged_overcharge_pkr", 0)),
            json.dumps(result),
            _now_iso(),
        ),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return {"audit": result, "job": updated}


@app.post("/api/jobs/{job_id}/audit-upsell")
async def api_audit_upsell(job_id: str, req: UpsellAuditRequest) -> dict[str, Any]:
    conn = get_conn()
    job_row = conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone()
    if not job_row:
        conn.close()
        raise HTTPException(status_code=404, detail="Job not found")
    result = audit_midjob_upsell(req.claim_text, job_row["description"], req.image_b64, req.image_mime)
    aid = f"aud-{uuid.uuid4().hex[:6]}"
    conn.execute(
        """
        INSERT INTO audit_logs (id, job_id, audit_type, summary, verdict, flagged_overcharge_pkr, details_json, created_at)
        VALUES (?, ?, 'anti_upsell', ?, ?, ?, ?, ?)
        """,
        (
            aid,
            job_id,
            result.get("summary", ""),
            result.get("verdict", "NEEDS_INSPECTION"),
            int(result.get("flagged_overcharge_pkr", 0)),
            json.dumps(result),
            _now_iso(),
        ),
    )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return {"audit": result, "job": updated}


@app.post("/api/jobs/{job_id}/verify-complete")
async def api_verify_complete(job_id: str, req: VerifyCompletionRequest) -> dict[str, Any]:
    conn = get_conn()
    job_row = conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone()
    if not job_row:
        conn.close()
        raise HTTPException(status_code=404, detail="Job not found")

    result = verify_before_after(job_row["title"], job_row["before_image_b64"], req.after_image_b64)
    expires = (datetime.now(timezone.utc) + timedelta(days=7)).strftime("%d %b %Y")
    warranty = {
        "warranty_id": f"UST-{uuid.uuid4().hex[:8].upper()}",
        "job_title": job_row["title"],
        "trade": job_row["trade"],
        "valid_until": expires,
        "quality_score": result.get("quality_score", 9.3),
        "notes": result.get("notes", ""),
        "verified": bool(result.get("verified", True)),
    }
    conn.execute(
        "UPDATE jobs SET status = 'verified', karigar_progress = 1.0, after_image_b64 = ?, warranty_json = ? WHERE id = ?",
        (req.after_image_b64, json.dumps(warranty), job_id),
    )
    if job_row["accepted_karigar_id"]:
        conn.execute(
            "UPDATE karigars SET verified_fixes = verified_fixes + 1, coins = coins + 50 WHERE id = ?",
            (job_row["accepted_karigar_id"],),
        )
    conn.commit()
    updated = _hydrate_job(conn, conn.execute("SELECT * FROM jobs WHERE id = ?", (job_id,)).fetchone())
    conn.close()
    await _broadcast(job_id, "job_updated", updated)
    return {"verification": result, "job": updated}


@app.post("/api/tts")
def api_tts(req: TtsRequest) -> Response:
    wav_bytes, mode = synthesize_urdu_tts(req.text)
    if wav_bytes is None:
        return Response(
            content=json.dumps({"audio": False, "mode": mode, "text": req.text}),
            media_type="application/json",
            status_code=200,
        )
    return Response(content=wav_bytes, media_type="audio/wav", headers={"X-TTS-Mode": mode})


@app.get("/api/jobs/{job_id}/stream")
async def stream_job(job_id: str) -> StreamingResponse:
    q: asyncio.Queue[str] = asyncio.Queue()
    _subscribers.setdefault(job_id, []).append(q)

    async def event_gen():
        try:
            yield f"data: {json.dumps({'type': 'connected', 'job_id': job_id})}\n\n"
            while True:
                try:
                    msg = await asyncio.wait_for(q.get(), timeout=20.0)
                    yield f"data: {msg}\n\n"
                except asyncio.TimeoutError:
                    yield ": keepalive\n\n"
        finally:
            if job_id in _subscribers and q in _subscribers[job_id]:
                _subscribers[job_id].remove(q)

    return StreamingResponse(event_gen(), media_type="text/event-stream")
