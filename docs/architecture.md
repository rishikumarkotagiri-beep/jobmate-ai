# JobMate AI — Architecture, Ethics & Roadmap

## 8-Agent Orchestration

```mermaid
flowchart LR
    U["Candidate Profile & Resume"] --> A1["Agent 1: Resume Intelligence"]
    A1 --> A3["Agent 3: Job Matcher"]
    F["Authorized ATS & Career Feeds"] --> A2["Agent 2: Job Hunter (Dedup + Trust)"]
    A2 --> A3
    A3 --> A4["Agent 4: Application Writer (Truthful Only)"]
    A4 --> A5["Agent 5: Auto-Apply Guardrails"]
    A5 -->|"Missing facts / External portal / Approval mode"| H["Human Approval Queue"]
    A5 -->|"Authorized ATS + Policy OK"| T["Agent 8: Tracker & Follow-up"]
    H -->|"Candidate verified"| T
    A3 --> A7["Agent 7: Career Intelligence"]
    T --> A6["Agent 6: Interview Coach"]
```

## Target Production Stack

| Layer | Local MVP (This Repo) | Production Target |
| :--- | :--- | :--- |
| Web Frontend | HTML / CSS / JS | Next.js or React + Design System |
| Mobile Client | Responsive web | Flutter / Kotlin Android |
| Backend API | Python + FastAPI | FastAPI on Cloud Run |
| AI Reasoning | Grounded engine + optional Gemini API | Gemini API |
| Orchestration | Python agent modules | LangGraph stateful workflows |
| Resume Parsing | Regex/NLP extractor | Document AI |
| Database | SQLite | PostgreSQL + pgvector / Elasticsearch |
| Auth & Hosting | Local single-user demo | Firebase Auth + Google Cloud |
| External Apply | Simulated ATS receipts | Authorized ATS APIs + approved Playwright workflows |

## Monetization & Ethical Guardrails

| Plan | Potential Pricing | Core Value |
| :--- | :--- | :--- |
| Free | ₹0 | 5 applications/month, resume audit |
| Starter | ₹199/month | Expanded discovery, match scoring, cover letters |
| Pro | ₹499/month | Guarded auto-apply, daily caps, follow-up drafts |
| Premium | ₹999/month | Full 8-agent coaching & mock interviews |

**Additional revenue streams:**
- University career-service subscriptions
- Recruitment partnerships (transparent, opt-in)
- Premium interview coaching
- Corporate hiring tools

**Non-negotiable commitments:**
- Never sell candidate data.
- Never charge employers for undisclosed preferential placement.
- Never fabricate qualifications or screening answers.
- Never bypass LinkedIn, Naukri, Indeed, or anti-bot protections.

## Development Roadmap

1. **Phase 1 — MVP:** Resume upload, job discovery, match scoring, and application tracker.
2. **Phase 2 — AI Automation:** Resume customization, cover letters, and application assistance.
3. **Phase 3 — Agentic AI:** Coordinated multi-agent search, guarded applications, interview prep, and follow-ups.
4. **Phase 4 — Global Platform:** Expand countries, languages, authorized job sources, and employer partnerships.
