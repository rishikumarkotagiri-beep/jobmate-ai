# JobMate AI (Job Buddy)

> **Your career. Your AI. Your next opportunity.**

An AI-powered personal career & job-search platform built around **8 coordinated intelligent agents**, strict truthful-application guardrails, and an ethical monetization model.

## What's Included in This Repo

- **FastAPI Backend (`backend/`)** — SQLite-persisted REST API implementing all 8 agents plus a unified AI Career Copilot (runs offline with a deterministic grounded engine, or live with the Gemini API when `GEMINI_API_KEY` is configured).
- **Responsive Web App (`frontend/`)** — Clean, dependency-free HTML/CSS/JS workspace covering:
  1. **Overview & AI Copilot** — KPI strip, resume-grounded guidance chat, and live multi-agent activity feed.
  2. **Agent 1 — Resume Intelligence** — `.txt`/`.md` upload or paste, skill extraction, transparent 4-part ATS scoring, role-specific variants, prioritized upgrades, and AI follow-up questions.
  3. **Agents 2 & 3 — Job Hunter & Matcher** — Feed deduplication, suspicious/fee-requesting listing flags, and weighted 0–100 matching across skills, experience, ₹ LPA salary, location, and career growth.
  4. **Agents 4 & 5 — Application Writer & Auto-Apply Studio** — Tailored summaries, cover letters, verified Q&A answers, missing-question hold, Approval Mode vs Threshold Auto-Apply, daily caps, excluded companies, duplicate prevention, and simulated receipts.
  5. **Agent 6 — Interview Coach** — Role-aware technical & HR mock questions with scored feedback rubrics and structure tips.
  6. **Agent 7 — Career Intelligence** — Illustrative ₹ LPA salary benchmarking, skill-gap demand matrix, and 8-week growth roadmap.
  7. **Agent 8 — Tracker & Follow-ups** — Pipeline status tracking, confirmation receipts, and draft recruiter follow-ups/thank-you notes.
- **Automated Tests (`tests/test_api.py`)** — Verifies all 8 agents and every safety guardrail (anti-scam blocking, missing-info hold, duplicate prevention, approval mode).
- **Architecture & Roadmap (`docs/architecture.md`)** — Mermaid orchestration diagram, Phase 1–4 roadmap, compliance approach for external portals, and revenue model.

## Quick Start

```bash
cd jobmate-ai
python3 -m pip install -r backend/requirements.txt
cp .env.example .env   # optional: add GEMINI_API_KEY for live Gemini replies
python3 -m uvicorn backend.main:app --reload --port 8000
```

Open `http://localhost:8000` in your browser.

Run unit tests:

```bash
python3 -m unittest discover -s tests -v
```

## Android App (Flutter)

A native Material 3 Flutter client lives in `mobile_flutter/` with all 8 agents working offline on-device (Coach, Resume, Jobs, Auto-Apply/Tracker, and Interview/Intel tabs).

```bash
cd mobile_flutter
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
```

Output path: `mobile_flutter/build/app/outputs/flutter-apk/app-release.apk`.

Pushing this repo to GitHub automatically triggers `.github/workflows/build-apk.yml` to run tests and upload `jobmate-ai-android-apk` as a downloadable artifact (and attaches the APK to a GitHub Release when you push a `v*` tag).

## Important Safety & Demo Notes

- **Illustrative data only:** Demo job listings, ₹ LPA salaries, and `JBM-DEMO-*` confirmation IDs are non-live examples.
- **Authorized integrations only:** External portals such as LinkedIn, Naukri, and Indeed have strict access and automation policies. Production deployment must use authorized APIs, employer ATS feeds (Greenhouse, Lever, Ashby), and explicit partnerships — never bypass protections.
- **Truthful-only lock:** Agent 4 & Agent 5 never fabricate qualifications, experience, or screening answers. Unverified questions are held for candidate input.
- **Ethical monetization:** Candidate data is never sold, and employers are never charged for undisclosed preferential placement.
