from __future__ import annotations

import json
import os
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional

DEFAULT_DB = Path(__file__).resolve().parent / "jobmate.db"


def get_db_path() -> Path:
    custom = os.getenv("JOBMATE_DB_PATH")
    if custom:
        p = Path(custom)
        if not p.is_absolute():
            p = Path(__file__).resolve().parent.parent / p
        p.parent.mkdir(parents=True, exist_ok=True)
        return p
    DEFAULT_DB.parent.mkdir(parents=True, exist_ok=True)
    return DEFAULT_DB


def connect() -> sqlite3.Connection:
    conn = sqlite3.connect(str(get_db_path()))
    conn.row_factory = sqlite3.Row
    return conn


def utc_now() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat()


def init_db(default_profile: Dict[str, Any], default_policy: Dict[str, Any], seed_apps: List[Dict[str, Any]]) -> None:
    conn = connect()
    try:
        conn.executescript(
            """
            CREATE TABLE IF NOT EXISTS kv_state (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS applications (
                id TEXT PRIMARY KEY,
                job_id TEXT UNIQUE NOT NULL,
                job_title TEXT NOT NULL,
                company TEXT NOT NULL,
                source TEXT NOT NULL,
                match_score INTEGER NOT NULL,
                salary_label TEXT NOT NULL,
                location TEXT NOT NULL,
                status TEXT NOT NULL,
                mode TEXT NOT NULL,
                confirmation_id TEXT,
                tailored_summary TEXT,
                cover_letter TEXT,
                qa_json TEXT,
                missing_fields_json TEXT,
                notes_json TEXT,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS followups (
                id TEXT PRIMARY KEY,
                application_id TEXT NOT NULL,
                company TEXT NOT NULL,
                job_title TEXT NOT NULL,
                kind TEXT NOT NULL,
                due_date TEXT NOT NULL,
                status TEXT NOT NULL,
                subject TEXT NOT NULL,
                body TEXT NOT NULL,
                created_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS activity_log (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                agent TEXT NOT NULL,
                action TEXT NOT NULL,
                detail TEXT NOT NULL,
                created_at TEXT NOT NULL
            );
            """
        )

        if not _get_kv(conn, "profile"):
            _set_kv(conn, "profile", default_profile)
        if not _get_kv(conn, "policy"):
            _set_kv(conn, "policy", default_policy)

        count = conn.execute("SELECT COUNT(*) FROM applications").fetchone()[0]
        if count == 0 and seed_apps:
            for item in seed_apps:
                upsert_application(conn, item)
            log_event(conn, "System", "Seeded demo workspace", "Loaded illustrative QA Engineer profile, jobs, and tracker.")

        conn.commit()
    finally:
        conn.close()


def _get_kv(conn: sqlite3.Connection, key: str) -> Optional[Dict[str, Any]]:
    row = conn.execute("SELECT value FROM kv_state WHERE key = ?", (key,)).fetchone()
    return json.loads(row["value"]) if row else None


def _set_kv(conn: sqlite3.Connection, key: str, value: Dict[str, Any]) -> None:
    conn.execute(
        """
        INSERT INTO kv_state(key, value, updated_at)
        VALUES(?, ?, ?)
        ON CONFLICT(key) DO UPDATE SET value=excluded.value, updated_at=excluded.updated_at
        """,
        (key, json.dumps(value), utc_now()),
    )


def get_profile() -> Dict[str, Any]:
    conn = connect()
    try:
        return _get_kv(conn, "profile") or {}
    finally:
        conn.close()


def save_profile(profile: Dict[str, Any]) -> Dict[str, Any]:
    conn = connect()
    try:
        _set_kv(conn, "profile", profile)
        conn.commit()
        return profile
    finally:
        conn.close()


def get_policy() -> Dict[str, Any]:
    conn = connect()
    try:
        return _get_kv(conn, "policy") or {}
    finally:
        conn.close()


def save_policy(policy: Dict[str, Any]) -> Dict[str, Any]:
    conn = connect()
    try:
        _set_kv(conn, "policy", policy)
        conn.commit()
        return policy
    finally:
        conn.close()


def upsert_application(conn: sqlite3.Connection, app: Dict[str, Any]) -> Dict[str, Any]:
    now = utc_now()
    created = app.get("created_at") or now
    conn.execute(
        """
        INSERT INTO applications(
            id, job_id, job_title, company, source, match_score, salary_label, location,
            status, mode, confirmation_id, tailored_summary, cover_letter, qa_json,
            missing_fields_json, notes_json, created_at, updated_at
        )
        VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(job_id) DO UPDATE SET
            status=excluded.status,
            mode=excluded.mode,
            confirmation_id=COALESCE(excluded.confirmation_id, applications.confirmation_id),
            tailored_summary=COALESCE(excluded.tailored_summary, applications.tailored_summary),
            cover_letter=COALESCE(excluded.cover_letter, applications.cover_letter),
            qa_json=COALESCE(excluded.qa_json, applications.qa_json),
            missing_fields_json=COALESCE(excluded.missing_fields_json, applications.missing_fields_json),
            notes_json=excluded.notes_json,
            updated_at=excluded.updated_at
        """,
        (
            app["id"],
            app["job_id"],
            app["job_title"],
            app["company"],
            app["source"],
            int(app["match_score"]),
            app["salary_label"],
            app["location"],
            app["status"],
            app.get("mode", "approval"),
            app.get("confirmation_id"),
            app.get("tailored_summary"),
            app.get("cover_letter"),
            json.dumps(app.get("qa", [])),
            json.dumps(app.get("missing_fields", [])),
            json.dumps(app.get("notes", [])),
            created,
            now,
        ),
    )
    row = conn.execute("SELECT * FROM applications WHERE job_id = ?", (app["job_id"],)).fetchone()
    return _row_to_app(row)


def _row_to_app(row: sqlite3.Row) -> Dict[str, Any]:
    return {
        "id": row["id"],
        "job_id": row["job_id"],
        "job_title": row["job_title"],
        "company": row["company"],
        "source": row["source"],
        "match_score": row["match_score"],
        "salary_label": row["salary_label"],
        "location": row["location"],
        "status": row["status"],
        "mode": row["mode"],
        "confirmation_id": row["confirmation_id"],
        "tailored_summary": row["tailored_summary"],
        "cover_letter": row["cover_letter"],
        "qa": json.loads(row["qa_json"] or "[]"),
        "missing_fields": json.loads(row["missing_fields_json"] or "[]"),
        "notes": json.loads(row["notes_json"] or "[]"),
        "created_at": row["created_at"],
        "updated_at": row["updated_at"],
    }


def list_applications() -> List[Dict[str, Any]]:
    conn = connect()
    try:
        rows = conn.execute("SELECT * FROM applications ORDER BY updated_at DESC").fetchall()
        return [_row_to_app(r) for r in rows]
    finally:
        conn.close()


def get_application_by_job(job_id: str) -> Optional[Dict[str, Any]]:
    conn = connect()
    try:
        row = conn.execute("SELECT * FROM applications WHERE job_id = ?", (job_id,)).fetchone()
        return _row_to_app(row) if row else None
    finally:
        conn.close()


def get_application_by_id(app_id: str) -> Optional[Dict[str, Any]]:
    conn = connect()
    try:
        row = conn.execute("SELECT * FROM applications WHERE id = ?", (app_id,)).fetchone()
        return _row_to_app(row) if row else None
    finally:
        conn.close()


def save_application(app: Dict[str, Any]) -> Dict[str, Any]:
    conn = connect()
    try:
        saved = upsert_application(conn, app)
        conn.commit()
        return saved
    finally:
        conn.close()


def count_applied_today() -> int:
    today_prefix = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    conn = connect()
    try:
        row = conn.execute(
            """
            SELECT COUNT(*) FROM applications
            WHERE status IN ('Applied', 'Interview', 'Offer')
              AND confirmation_id IS NOT NULL
              AND updated_at LIKE ?
            """,
            (f"{today_prefix}%",),
        ).fetchone()
        return int(row[0]) if row else 0
    finally:
        conn.close()


def list_followups() -> List[Dict[str, Any]]:
    conn = connect()
    try:
        rows = conn.execute("SELECT * FROM followups ORDER BY created_at DESC").fetchall()
        return [dict(r) for r in rows]
    finally:
        conn.close()


def save_followup(item: Dict[str, Any]) -> Dict[str, Any]:
    conn = connect()
    try:
        conn.execute(
            """
            INSERT INTO followups(id, application_id, company, job_title, kind, due_date, status, subject, body, created_at)
            VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                item["id"],
                item["application_id"],
                item["company"],
                item["job_title"],
                item["kind"],
                item["due_date"],
                item["status"],
                item["subject"],
                item["body"],
                item.get("created_at") or utc_now(),
            ),
        )
        conn.commit()
        return item
    finally:
        conn.close()


def log_event(conn: sqlite3.Connection, agent: str, action: str, detail: str) -> None:
    conn.execute(
        "INSERT INTO activity_log(agent, action, detail, created_at) VALUES(?, ?, ?, ?)",
        (agent, action, detail, utc_now()),
    )


def record_activity(agent: str, action: str, detail: str) -> None:
    conn = connect()
    try:
        log_event(conn, agent, action, detail)
        conn.commit()
    finally:
        conn.close()


def list_activity(limit: int = 30) -> List[Dict[str, Any]]:
    conn = connect()
    try:
        rows = conn.execute(
            "SELECT id, agent, action, detail, created_at FROM activity_log ORDER BY id DESC LIMIT ?",
            (limit,),
        ).fetchall()
        return [dict(r) for r in rows]
    finally:
        conn.close()
