import hashlib
import json
import os
import sqlite3
from pathlib import Path
from typing import Any

from dotenv import load_dotenv

load_dotenv(Path(__file__).parent / ".env")

DB_PATH = Path(__file__).parent / "ustaad.db"
RATES_PATH = Path(__file__).parent / "data" / "pakistan-rates.json"


def hash_password(raw: str) -> str:
    digest = hashlib.sha256(f"ustaadai-v1:{raw}".encode("utf-8")).hexdigest()
    return f"sha256:{digest}"


def verify_password(raw: str, stored: str) -> bool:
    if not stored:
        return True
    if stored.startswith("sha256:"):
        return hash_password(raw) == stored
    return raw == stored


def _use_postgres() -> bool:
    return bool(os.getenv("DATABASE_URL", "").strip())


class _PgCursorWrapper:
    def __init__(self, cur: Any) -> None:
        self._cur = cur

    def _rewrite(self, sql: str) -> str:
        return sql.replace("?", "%s")

    def execute(self, sql: str, params: Any = None) -> "_PgCursorWrapper":
        q = self._rewrite(sql)
        if params is None:
            self._cur.execute(q)
        else:
            self._cur.execute(q, params)
        return self

    def executemany(self, sql: str, seq: Any) -> "_PgCursorWrapper":
        self._cur.executemany(self._rewrite(sql), seq)
        return self

    def fetchone(self) -> Any:
        return self._cur.fetchone()

    def fetchall(self) -> list[Any]:
        return self._cur.fetchall()


class _PgConnWrapper:
    def __init__(self, conn: Any) -> None:
        self._conn = conn

    def cursor(self) -> _PgCursorWrapper:
        return _PgCursorWrapper(self._conn.cursor())

    def execute(self, sql: str, params: Any = None) -> _PgCursorWrapper:
        cur = self.cursor()
        cur.execute(sql, params)
        return cur

    def commit(self) -> None:
        self._conn.commit()

    def close(self) -> None:
        self._conn.close()


def get_conn() -> Any:
    db_url = os.getenv("DATABASE_URL", "").strip()
    if db_url:
        import psycopg
        from psycopg.rows import dict_row

        if db_url.startswith("postgres://"):
            db_url = db_url.replace("postgres://", "postgresql://", 1)
        conn = psycopg.connect(db_url, row_factory=dict_row)
        return _PgConnWrapper(conn)

    conn = sqlite3.connect(DB_PATH, check_same_thread=False)
    conn.row_factory = sqlite3.Row
    return conn


def load_rates() -> dict[str, Any]:
    with open(RATES_PATH, "r", encoding="utf-8") as f:
        return json.load(f)


def _scalar(row: Any) -> int:
    if row is None:
        return 0
    if isinstance(row, dict):
        return int(next(iter(row.values())))
    return int(row[0])


def _ensure_sqlite_column(cur: Any, table: str, col: str, definition: str) -> None:
    cols = [r[1] for r in cur.execute(f"PRAGMA table_info({table})").fetchall()]
    if col not in cols:
        cur.execute(f"ALTER TABLE {table} ADD COLUMN {col} {definition}")


def init_db() -> None:
    conn = get_conn()
    cur = conn.cursor()

    ddl_statements = [
        """
        CREATE TABLE IF NOT EXISTS customers (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL DEFAULT '',
            city TEXT NOT NULL DEFAULT 'Lahore',
            area TEXT NOT NULL DEFAULT 'Gulberg III',
            wallet_balance_pkr INTEGER NOT NULL DEFAULT 5000,
            created_at TEXT NOT NULL DEFAULT ''
        )
        """,
        """
        CREATE TABLE IF NOT EXISTS karigars (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            urdu_name TEXT NOT NULL,
            trade TEXT NOT NULL,
            tier TEXT NOT NULL DEFAULT 'moderate',
            skills_json TEXT NOT NULL,
            city TEXT NOT NULL,
            area TEXT NOT NULL,
            phone TEXT NOT NULL UNIQUE,
            password_hash TEXT NOT NULL DEFAULT '',
            rating REAL NOT NULL DEFAULT 4.8,
            verified_fixes INTEGER NOT NULL DEFAULT 12,
            has_spare_parts INTEGER NOT NULL DEFAULT 1,
            is_online INTEGER NOT NULL DEFAULT 1,
            distance_km REAL NOT NULL DEFAULT 2.4,
            eta_minutes INTEGER NOT NULL DEFAULT 15,
            lat REAL NOT NULL DEFAULT 31.5204,
            lng REAL NOT NULL DEFAULT 74.3587,
            wallet_balance_pkr INTEGER NOT NULL DEFAULT 3500,
            coins INTEGER NOT NULL DEFAULT 150,
            portfolio_json TEXT NOT NULL DEFAULT '[]'
        )
        """,
        """
        CREATE TABLE IF NOT EXISTS jobs (
            id TEXT PRIMARY KEY,
            customer_id TEXT NOT NULL DEFAULT 'c-demo',
            customer_name TEXT NOT NULL DEFAULT 'Ayesha Khan',
            title TEXT NOT NULL,
            trade TEXT NOT NULL,
            service_tier TEXT NOT NULL DEFAULT 'moderate',
            city TEXT NOT NULL,
            area TEXT NOT NULL,
            description TEXT NOT NULL,
            customer_offer_pkr INTEGER NOT NULL,
            ai_min_pkr INTEGER NOT NULL,
            ai_max_pkr INTEGER NOT NULL,
            danger_level TEXT NOT NULL,
            danger_alert TEXT NOT NULL,
            shutoff_steps_json TEXT NOT NULL,
            required_tools_json TEXT NOT NULL,
            requested_items_json TEXT NOT NULL DEFAULT '[]',
            status TEXT NOT NULL DEFAULT 'bidding',
            accepted_bid_id TEXT,
            accepted_karigar_id TEXT,
            karigar_progress REAL NOT NULL DEFAULT 0.0,
            customer_lat REAL NOT NULL DEFAULT 31.5105,
            customer_lng REAL NOT NULL DEFAULT 74.3441,
            karigar_lat REAL NOT NULL DEFAULT 31.5240,
            karigar_lng REAL NOT NULL DEFAULT 74.3610,
            before_image_b64 TEXT,
            after_image_b64 TEXT,
            warranty_json TEXT,
            created_at TEXT NOT NULL
        )
        """,
        """
        CREATE TABLE IF NOT EXISTS bids (
            id TEXT PRIMARY KEY,
            job_id TEXT NOT NULL,
            karigar_id TEXT NOT NULL,
            karigar_name TEXT NOT NULL,
            trade TEXT NOT NULL,
            tier TEXT NOT NULL DEFAULT 'moderate',
            quoted_pkr INTEGER NOT NULL,
            counter_offer_pkr INTEGER,
            eta_minutes INTEGER NOT NULL,
            distance_km REAL NOT NULL,
            brings_parts INTEGER NOT NULL DEFAULT 1,
            items_to_bring_json TEXT NOT NULL DEFAULT '[]',
            rating REAL NOT NULL,
            verified_fixes INTEGER NOT NULL,
            note_urdu TEXT NOT NULL,
            note_english TEXT NOT NULL,
            badge TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'pending',
            created_at TEXT NOT NULL
        )
        """,
        """
        CREATE TABLE IF NOT EXISTS messages (
            id TEXT PRIMARY KEY,
            job_id TEXT NOT NULL,
            sender_role TEXT NOT NULL,
            sender_name TEXT NOT NULL,
            original_text TEXT NOT NULL,
            translated_text TEXT NOT NULL,
            language TEXT NOT NULL,
            created_at TEXT NOT NULL
        )
        """,
        """
        CREATE TABLE IF NOT EXISTS audit_logs (
            id TEXT PRIMARY KEY,
            job_id TEXT NOT NULL,
            audit_type TEXT NOT NULL,
            summary TEXT NOT NULL,
            verdict TEXT NOT NULL,
            flagged_overcharge_pkr INTEGER NOT NULL DEFAULT 0,
            details_json TEXT NOT NULL,
            created_at TEXT NOT NULL
        )
        """,
    ]

    for stmt in ddl_statements:
        cur.execute(stmt)

    if not _use_postgres():
        _ensure_sqlite_column(cur, "customers", "wallet_balance_pkr", "INTEGER NOT NULL DEFAULT 5000")
        _ensure_sqlite_column(cur, "karigars", "tier", "TEXT NOT NULL DEFAULT 'moderate'")
        _ensure_sqlite_column(cur, "karigars", "password_hash", "TEXT NOT NULL DEFAULT ''")
        _ensure_sqlite_column(cur, "karigars", "lat", "REAL NOT NULL DEFAULT 31.5204")
        _ensure_sqlite_column(cur, "karigars", "lng", "REAL NOT NULL DEFAULT 74.3587")
        _ensure_sqlite_column(cur, "karigars", "wallet_balance_pkr", "INTEGER NOT NULL DEFAULT 3500")
        _ensure_sqlite_column(cur, "karigars", "coins", "INTEGER NOT NULL DEFAULT 150")
        _ensure_sqlite_column(cur, "jobs", "customer_id", "TEXT NOT NULL DEFAULT 'c-demo'")
        _ensure_sqlite_column(cur, "jobs", "customer_name", "TEXT NOT NULL DEFAULT 'Ayesha Khan'")
        _ensure_sqlite_column(cur, "jobs", "service_tier", "TEXT NOT NULL DEFAULT 'moderate'")
        _ensure_sqlite_column(cur, "jobs", "requested_items_json", "TEXT NOT NULL DEFAULT '[]'")
        _ensure_sqlite_column(cur, "jobs", "karigar_progress", "REAL NOT NULL DEFAULT 0.0")
        _ensure_sqlite_column(cur, "jobs", "customer_lat", "REAL NOT NULL DEFAULT 31.5105")
        _ensure_sqlite_column(cur, "jobs", "customer_lng", "REAL NOT NULL DEFAULT 74.3441")
        _ensure_sqlite_column(cur, "jobs", "karigar_lat", "REAL NOT NULL DEFAULT 31.5240")
        _ensure_sqlite_column(cur, "jobs", "karigar_lng", "REAL NOT NULL DEFAULT 74.3610")
        _ensure_sqlite_column(cur, "bids", "tier", "TEXT NOT NULL DEFAULT 'moderate'")
        _ensure_sqlite_column(cur, "bids", "counter_offer_pkr", "INTEGER")
        _ensure_sqlite_column(cur, "bids", "items_to_bring_json", "TEXT NOT NULL DEFAULT '[]'")

    demo_pw = hash_password("demo123")

    if _scalar(cur.execute("SELECT COUNT(*) FROM customers").fetchone()) == 0:
        cur.execute(
            """
            INSERT INTO customers (id, name, phone, password_hash, city, area, wallet_balance_pkr, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """,
            ("c-demo", "Ayesha Khan", "0300-1112233", demo_pw, "Lahore", "Gulberg III", 5000, "2026-12-04T00:00:00Z"),
        )

    if _scalar(cur.execute("SELECT COUNT(*) FROM karigars").fetchone()) == 0:
        seed_karigars = [
            (
                "k-tariq", "Ustaad Tariq Mehmood", "استاد طارق محمود", "electrical", "master",
                json.dumps(["DB Breaker", "Short Circuit"]), "Karachi", "DHA Phase 5", "0300-2194812", demo_pw,
                4.9, 47, 1, 1, 1.8, 12, 24.8138, 67.0645, 3500, 150,
                json.dumps([{"title": "32A Schneider DB Breaker Fix", "area": "Clifton Block 4", "verified": True}]),
            ),
            (
                "k-aslam", "Ustaad Aslam Plumber", "استاد اسلم پلمبر", "plumbing", "master",
                json.dumps(["PPR Pipe", "Tap & Valve"]), "Lahore", "Gulberg III", "0321-4489102", demo_pw,
                4.9, 63, 1, 1, 1.4, 10, 31.5194, 74.3547, 4200, 200,
                json.dumps([{"title": "Popular 25mm PPR Joint Leak Fix", "area": "Model Town", "verified": True}]),
            ),
            (
                "k-kamran", "Kamran Budget Plumber", "کامران پلمبر", "plumbing", "economy",
                json.dumps(["PPR Pipe", "Tap & Valve"]), "Lahore", "Model Town", "0322-7741209", demo_pw,
                4.5, 19, 1, 1, 2.2, 16, 31.4839, 74.3257, 2500, 100,
                json.dumps([{"title": "Kitchen Sink Trap Fix", "area": "Garden Town", "verified": True}]),
            ),
            (
                "k-bilal", "Bilal Carpenter", "بلال کارپینٹر", "carpentry", "moderate",
                json.dumps(["Door Hinge", "Termite Fix"]), "Rawalpindi", "Chaklala Scheme III", "0333-5129044", demo_pw,
                4.7, 31, 1, 1, 2.6, 18, 33.5914, 73.0819, 3100, 120,
                json.dumps([{"title": "Sheesham Door Hinge Re-alignment", "area": "Bahria Phase 4", "verified": True}]),
            ),
            (
                "k-imran", "Imran Technical (Electric)", "عمران ٹیکنیکل", "electrical", "economy",
                json.dumps(["DB Breaker", "UPS Wiring"]), "Lahore", "Johar Town", "0345-8823190", demo_pw,
                4.6, 28, 1, 1, 3.1, 20, 31.4697, 74.2728, 2800, 110,
                json.dumps([{"title": "Burnt Switchboard Replacement", "area": "Wapda Town", "verified": True}]),
            ),
            (
                "k-naveed", "Naveed Cooling & AC", "نوید اے سی", "ac_appliance", "moderate",
                json.dumps(["Inverter AC", "Gas Refill"]), "Islamabad", "F-10 Markaz", "0312-9910421", demo_pw,
                4.8, 52, 1, 1, 2.0, 15, 33.6938, 73.0126, 4800, 180,
                json.dumps([{"title": "1.5 Ton Inverter AC Master Service", "area": "G-11", "verified": True}]),
            ),
        ]
        cur.executemany(
            """
            INSERT INTO karigars (
                id, name, urdu_name, trade, tier, skills_json, city, area, phone, password_hash,
                rating, verified_fixes, has_spare_parts, is_online,
                distance_km, eta_minutes, lat, lng, wallet_balance_pkr, coins, portfolio_json
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            seed_karigars,
        )

    if _scalar(cur.execute("SELECT COUNT(*) FROM jobs").fetchone()) == 0:
        seed_jobs = [
            (
                "job-seed-pipe", "c-demo", "Ayesha Khan", "Burst 25mm PPR Pipe Elbow Leak",
                "plumbing", "moderate", "Lahore", "Gulberg III",
                "Bathroom 25mm PPR elbow joint is leaking behind the sink.",
                1200, 900, 1600, "MEDIUM", "Medium Risk: Shut off rooftop tank gate valve.",
                json.dumps(["Close main bathroom gate valve", "Switch off water motor"]),
                json.dumps(["25mm Popular PPR Elbow", "PPR Welding Machine", "Teflon Tape"]),
                json.dumps([{"name": "25mm Popular PPR Elbow", "price_pkr": 120}]),
                "bidding", 0.0, 31.5105, 74.3441, 31.5194, 74.3547, "2026-12-04T10:00:00Z",
            ),
            (
                "job-seed-breaker", "c-demo", "Hassan Raza", "Scorched 32A DB Breaker Replacement",
                "electrical", "master", "Karachi", "DHA Phase 5",
                "Main 32A MCB breaker sparked and tripped in DB box.",
                1800, 1200, 2200, "HIGH", "High Risk: Exposed 220V wire — keep main DP switch OFF.",
                json.dumps(["Turn OFF Main DP Breaker", "Avoid touching burnt plastic"]),
                json.dumps(["Schneider 32A MCB Breaker", "Pakistan Cables 7/29 Wire"]),
                json.dumps([{"name": "Schneider 32A MCB Breaker", "price_pkr": 1450}]),
                "bidding", 0.0, 24.8051, 67.0588, 24.8138, 67.0645, "2026-12-04T10:30:00Z",
            ),
            (
                "job-seed-door", "c-demo", "Sana Tariq", "Termite-Damaged Wooden Door Hinge",
                "carpentry", "economy", "Rawalpindi", "Chaklala Scheme III",
                "Bedroom door top hinge loose and termite marks on frame.",
                1400, 1100, 2400, "LOW", "Low Risk: Prop wedge under door until repaired.",
                json.dumps(["Place wooden wedge under door"]),
                json.dumps(["4-inch SS Hinges Pair", "Anti-Termite Spray"]),
                json.dumps([{"name": "4-inch SS Hinges Pair", "price_pkr": 500}]),
                "bidding", 0.0, 33.5889, 73.0772, 33.5914, 73.0819, "2026-12-04T11:00:00Z",
            ),
        ]
        cur.executemany(
            """
            INSERT INTO jobs (
                id, customer_id, customer_name, title, trade, service_tier, city, area, description,
                customer_offer_pkr, ai_min_pkr, ai_max_pkr, danger_level, danger_alert,
                shutoff_steps_json, required_tools_json, requested_items_json, status,
                karigar_progress, customer_lat, customer_lng, karigar_lat, karigar_lng, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            seed_jobs,
        )

    conn.commit()
    conn.close()
