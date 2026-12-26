from __future__ import annotations

import uuid
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any, Dict, List

from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

from backend import db
from backend.agents import (
    application_writer,
    auto_apply,
    career_intelligence,
    copilot,
    followup_agent,
    interview_coach,
    job_hunter,
    job_matcher,
    resume_intelligence,
)
from backend.sample_data import DEFAULT_POLICY, DEFAULT_PROFILE, RAW_JOB_LISTINGS, SEED_APPLICATIONS
from backend.schemas import (
    AutoApplyPolicy,
    CopilotChatRequest,
    FollowupDraftRequest,
    InterviewEvaluateRequest,
    InterviewStartRequest,
    PrepareApplicationRequest,
    ResumeAnalyzeRequest,
    SubmitApplicationRequest,
    UpdateApplicationStatusRequest,
)

FRONTEND_DIR = Path(__file__).resolve().parent.parent / "frontend"


@asynccontextmanager
async def lifespan(_: FastAPI):
    db.init_db(DEFAULT_PROFILE, DEFAULT_POLICY, SEED_APPLICATIONS)
    yield


app = FastAPI(
    title="JobMate AI (Job Buddy) API",
    description="8-agent AI career & job-search platform with ethical auto-apply guardrails.",
    version="0.1.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


def _get_scored_jobs() -> Dict[str, Any]:
    profile = db.get_profile()
    policy = db.get_policy()
    hunted = job_hunter.discover_jobs(RAW_JOB_LISTINGS, include_flagged=True)
    ranked = job_matcher.rank_jobs(hunted["jobs"], profile, policy.get("excluded_companies", []))
    existing = {a["job_id"]: a for a in db.list_applications()}
    for j in ranked:
        match_app = existing.get(j["id"])
        j["application_status"] = match_app["status"] if match_app else None
        j["confirmation_id"] = match_app.get("confirmation_id") if match_app else None
    return {
        "agent": hunted["agent"],
        "disclaimer": hunted["disclaimer"],
        "stats": hunted["stats"],
        "duplicates_removed": hunted["duplicates_removed"],
        "suspicious_flagged": hunted["suspicious_flagged"],
        "jobs": ranked,
    }


def _find_scored_job(job_id: str) -> Dict[str, Any]:
    data = _get_scored_jobs()
    for job in data["jobs"]:
        if job["id"] == job_id:
            return job
    raise HTTPException(status_code=404, detail=f"Job '{job_id}' not found.")


@app.get("/api/health")
def health() -> Dict[str, Any]:
    return {"status": "ok", "product": "JobMate AI", "agents_active": 8}


@app.get("/api/workspace")
def workspace_snapshot() -> Dict[str, Any]:
    profile = db.get_profile()
    policy = db.get_policy()
    jobs_payload = _get_scored_jobs()
    apps = db.list_applications()
    followups = db.list_followups()
    intel = career_intelligence.build_intelligence(profile, jobs_payload["jobs"])
    activity = db.list_activity(25)
    return {
        "profile": profile,
        "policy": policy,
        "applied_today": db.count_applied_today(),
        "jobs_data": jobs_payload,
        "applications": apps,
        "followups": followups,
        "intelligence": intel,
        "activity": activity,
    }


# ---------- Agent 1: Resume Intelligence ----------
@app.get("/api/profile")
def get_profile() -> Dict[str, Any]:
    return db.get_profile()


@app.post("/api/resume/analyze")
def analyze_resume(req: ResumeAnalyzeRequest) -> Dict[str, Any]:
    current = db.get_profile()
    overrides = req.model_dump(exclude={"resume_text"}, exclude_none=True)
    result = resume_intelligence.analyze_resume(req.resume_text, current, overrides)
    db.save_profile(result["profile"])
    db.record_activity(
        "Agent 1",
        "Resume analyzed",
        f"ATS {result['ats_score']}/100 · {len(result['extracted_skills'])} skills extracted",
    )
    return result


@app.post("/api/resume/upload")
async def upload_resume(file: UploadFile = File(...)) -> Dict[str, Any]:
    content = await file.read()
    if len(content) > 2 * 1024 * 1024:
        raise HTTPException(status_code=400, detail="File too large (max 2 MB for demo parser).")
    text = content.decode("utf-8", errors="ignore").strip()
    if not text:
        raise HTTPException(status_code=400, detail="Could not extract readable UTF-8 text. Try pasting resume text directly or uploading a .txt/.md file.")
    current = db.get_profile()
    result = resume_intelligence.analyze_resume(text, current)
    db.save_profile(result["profile"])
    db.record_activity("Agent 1", "Resume uploaded", f"Parsed {file.filename} · ATS {result['ats_score']}/100")
    return result


# ---------- Agent 2 & 3: Job Hunter & Job Matcher ----------
@app.get("/api/jobs")
def list_jobs(min_score: int = 0, include_suspicious: bool = True) -> Dict[str, Any]:
    data = _get_scored_jobs()
    jobs = [
        j for j in data["jobs"]
        if j["match_score"] >= min_score and (include_suspicious or not j.get("is_suspicious"))
    ]
    return {**data, "jobs": jobs}


# ---------- Policy (Agent 5 guardrails) ----------
@app.get("/api/policy")
def get_policy() -> Dict[str, Any]:
    return db.get_policy()


@app.put("/api/policy")
def update_policy(policy: AutoApplyPolicy) -> Dict[str, Any]:
    saved = db.save_policy(policy.model_dump())
    db.record_activity(
        "Agent 5",
        "Guardrails updated",
        f"mode={saved['mode']} · min={saved['min_match_score']}% · cap={saved['daily_cap']}/day",
    )
    return saved


# ---------- Agent 4: Application Writer ----------
@app.post("/api/applications/prepare")
def prepare_application(req: PrepareApplicationRequest) -> Dict[str, Any]:
    job = _find_scored_job(req.job_id)
    profile = db.get_profile()
    draft = application_writer.prepare_application(job, profile, req.role_variant)
    existing = db.get_application_by_job(job["id"])
    app_record = {
        "id": existing["id"] if existing else f"app-{uuid.uuid4().hex[:8]}",
        "job_id": job["id"],
        "job_title": job["title"],
        "company": job["company"],
        "source": job["source"],
        "match_score": job["match_score"],
        "salary_label": job["salary_label"],
        "location": job["location"],
        "status": existing["status"] if existing and existing.get("confirmation_id") else "Draft Ready",
        "mode": db.get_policy().get("mode", "approval"),
        "confirmation_id": existing.get("confirmation_id") if existing else None,
        "tailored_summary": draft["tailored_summary"],
        "cover_letter": draft["cover_letter"],
        "qa": draft["qa"],
        "missing_fields": draft["missing_fields"],
        "notes": (existing.get("notes", []) if existing else []) + ["Application kit drafted truthfully by Agent 4."],
    }
    saved = db.save_application(app_record)
    db.record_activity("Agent 4", "Prepared application kit", f"{job['title']} @ {job['company']}")
    return {"draft": draft, "application": saved}


# ---------- Agent 5: Auto Apply ----------
@app.post("/api/applications/apply")
def submit_application(req: SubmitApplicationRequest) -> Dict[str, Any]:
    job = _find_scored_job(req.job_id)
    profile = db.get_profile()
    policy = db.get_policy()
    draft = application_writer.prepare_application(job, profile)
    existing = db.get_application_by_job(job["id"])
    outcome = auto_apply.evaluate_and_submit(
        job=job,
        draft=draft,
        policy=policy,
        existing_app=existing,
        applied_today=db.count_applied_today(),
        approved_by_user=req.approved_by_user,
        manual_answers=req.manual_answers,
    )

    notes = list(existing.get("notes", [])) if existing else []
    notes.append(outcome["reason"])
    app_record = {
        "id": existing["id"] if existing else f"app-{uuid.uuid4().hex[:8]}",
        "job_id": job["id"],
        "job_title": job["title"],
        "company": job["company"],
        "source": job["source"],
        "match_score": job["match_score"],
        "salary_label": job["salary_label"],
        "location": job["location"],
        "status": outcome["status"],
        "mode": policy.get("mode", "approval"),
        "confirmation_id": outcome["confirmation_id"],
        "tailored_summary": draft["tailored_summary"],
        "cover_letter": draft["cover_letter"],
        "qa": outcome["qa"],
        "missing_fields": outcome["missing_fields"],
        "notes": notes[-6:],
    }
    saved = db.save_application(app_record)
    db.record_activity("Agent 5", outcome["decision"], f"{job['title']} @ {job['company']} — {outcome['reason']}")
    return {"outcome": outcome, "application": saved, "applied_today": db.count_applied_today()}


@app.post("/api/applications/auto-run")
def run_auto_apply_batch() -> Dict[str, Any]:
    policy = db.get_policy()
    jobs = _get_scored_jobs()["jobs"]
    results: List[Dict[str, Any]] = []
    for job in jobs:
        if job.get("application_status") in {"Applied", "Interview", "Offer"}:
            continue
        res = submit_application(SubmitApplicationRequest(job_id=job["id"], approved_by_user=False))
        results.append({
            "job_id": job["id"],
            "title": job["title"],
            "company": job["company"],
            "match_score": job["match_score"],
            "decision": res["outcome"]["decision"],
            "reason": res["outcome"]["reason"],
            "submitted": res["outcome"]["submitted"],
        })
    return {"policy": policy, "results": results, "applied_today": db.count_applied_today()}


@app.get("/api/applications")
def list_applications() -> Dict[str, Any]:
    return {"applications": db.list_applications(), "applied_today": db.count_applied_today()}


@app.patch("/api/applications/{app_id}")
def update_application(app_id: str, req: UpdateApplicationStatusRequest) -> Dict[str, Any]:
    allowed = {"Shortlisted", "Draft Ready", "Needs Approval", "Applied", "Interview", "Offer", "Declined", "Skipped", "Blocked"}
    if req.status not in allowed:
        raise HTTPException(status_code=400, detail=f"Invalid status '{req.status}'.")
    existing = db.get_application_by_id(app_id)
    if not existing:
        raise HTTPException(status_code=404, detail="Application not found.")
    existing["status"] = req.status
    if req.note:
        existing["notes"] = (existing.get("notes", []) + [req.note])[-8:]
    saved = db.save_application(existing)
    db.record_activity("Tracker", f"Moved to {req.status}", f"{existing['job_title']} @ {existing['company']}")
    return saved


# ---------- Agent 6: Interview Coach ----------
@app.post("/api/interview/start")
def start_interview(req: InterviewStartRequest) -> Dict[str, Any]:
    job = _find_scored_job(req.job_id) if req.job_id else None
    profile = db.get_profile()
    role = req.role or (job["title"] if job else profile.get("current_role", "QA Automation Engineer"))
    db.record_activity("Agent 6", "Started mock interview", f"{role} ({req.track})")
    return interview_coach.start_interview(role, req.track, job)


@app.post("/api/interview/evaluate")
def evaluate_interview(req: InterviewEvaluateRequest) -> Dict[str, Any]:
    result = interview_coach.evaluate_answer(req.question, req.answer, req.role, req.expected_topics)
    db.record_activity("Agent 6", "Evaluated mock answer", f"Score {result['score']}/100 ({result['verdict']})")
    return result


# ---------- Agent 7: Career Intelligence ----------
@app.get("/api/intelligence")
def get_intelligence() -> Dict[str, Any]:
    return career_intelligence.build_intelligence(db.get_profile(), _get_scored_jobs()["jobs"])


# ---------- Agent 8: Follow-up Agent ----------
@app.get("/api/followups")
def get_followups() -> Dict[str, Any]:
    return {"followups": db.list_followups()}


@app.post("/api/followups/draft")
def create_followup_draft(req: FollowupDraftRequest) -> Dict[str, Any]:
    app_rec = db.get_application_by_id(req.application_id)
    if not app_rec:
        raise HTTPException(status_code=404, detail="Application not found.")
    item = followup_agent.draft_followup(app_rec, db.get_profile(), req.kind)
    saved = db.save_followup(item)
    db.record_activity("Agent 8", "Drafted follow-up", f"{item['kind']} for {item['company']}")
    return saved


# ---------- Large AI Career Copilot ----------
@app.post("/api/assistant/chat")
def assistant_chat(req: CopilotChatRequest) -> Dict[str, Any]:
    profile = db.get_profile()
    policy = db.get_policy()
    jobs = _get_scored_jobs()["jobs"]
    apps = db.list_applications()
    intel = career_intelligence.build_intelligence(profile, jobs)
    response = copilot.answer_copilot(req.message, profile, jobs, apps, intel, policy)
    db.record_activity("Copilot", "Answered guidance prompt", req.message[:70])
    return response


# ---------- Frontend static assets ----------
if FRONTEND_DIR.exists():
    app.mount("/static", StaticFiles(directory=str(FRONTEND_DIR)), name="static")


@app.get("/")
def serve_index():
    index = FRONTEND_DIR / "index.html"
    if not index.exists():
        return {"message": "JobMate AI API running. Frontend not yet built."}
    return FileResponse(str(index))
