from __future__ import annotations

import json
import os
import urllib.error
import urllib.request
from typing import Any, Dict, List


def _call_gemini_if_configured(prompt: str) -> str | None:
    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        return None
    model = os.getenv("GEMINI_MODEL", "gemini-2.5-flash").strip()
    url = f"https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={api_key}"
    payload = json.dumps({
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {"temperature": 0.4, "maxOutputTokens": 600},
    }).encode("utf-8")
    req = urllib.request.Request(url, data=payload, headers={"Content-Type": "application/json"}, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            data = json.loads(resp.read().decode("utf-8"))
            return data["candidates"][0]["content"]["parts"][0]["text"]
    except (urllib.error.URLError, KeyError, IndexError, TimeoutError, json.JSONDecodeError):
        return None


def answer_copilot(
    message: str,
    profile: Dict[str, Any],
    ranked_jobs: List[Dict[str, Any]],
    applications: List[Dict[str, Any]],
    intelligence: Dict[str, Any],
    policy: Dict[str, Any],
) -> Dict[str, Any]:
    """Unified Large AI Career Copilot grounded in the user's real resume, jobs, and tracker.
    Uses Gemini API when GEMINI_API_KEY is set; otherwise runs the deterministic local coach engine.
    """
    top_jobs = [j for j in ranked_jobs if not j.get("is_suspicious")][:3]
    top_gaps = [g["skill"] for g in intelligence.get("skill_gaps", [])[:3]]
    apps_applied = len([a for a in applications if a["status"] in {"Applied", "Interview", "Offer"}])
    apps_pending = len([a for a in applications if a["status"] == "Needs Approval"])

    system_context = (
        f"You are JobMate AI, a truthful personal career coach & recruitment agent. "
        f"Candidate: {profile.get('full_name')} | Role: {profile.get('current_role')} | "
        f"Exp: {profile.get('experience_years')} yrs | ATS: {profile.get('ats_score')}/100 | "
        f"Target: ₹{profile.get('expected_salary_min_lpa')}–{profile.get('expected_salary_max_lpa')} LPA | "
        f"Skills: {', '.join(profile.get('skills', []))}. "
        f"Top matches: {', '.join(j['title'] + ' @ ' + j['company'] + ' (' + str(j['match_score']) + '%)' for j in top_jobs)}. "
        f"Top skill gaps: {', '.join(top_gaps)}. "
        f"Tracker: {apps_applied} active/applied, {apps_pending} awaiting approval. "
        f"Auto-apply policy: mode={policy.get('mode')}, threshold={policy.get('min_match_score')}%, daily_cap={policy.get('daily_cap')}. "
        f"Rule: Never fabricate resume facts, never advise bypassing LinkedIn/Naukri/Indeed restrictions. "
        f"User question: {message}"
    )

    live_reply = _call_gemini_if_configured(system_context)
    if live_reply:
        return {
            "engine": "Gemini API (live)",
            "reply": live_reply,
            "suggested_actions": ["Open Resume Studio", "Review Approval Queue", "Practice Mock Interview"],
        }

    q = (message or "").lower()
    if any(k in q for k in ["resume", "ats", "improve", "better", "fix"]):
        reply = (
            f"Based on your profile (**{profile.get('current_role')}, {profile.get('experience_years'):g} yrs, ATS {profile.get('ats_score')}/100**), "
            f"here are your 3 highest-leverage resume upgrades:\n\n"
            f"1. **Add verified proof links** — link a clean GitHub repo with a Playwright/Pytest CI workflow.\n"
            f"2. **Quantify 2+ more outcomes** — pair action verbs with real numbers (flake rate drop, regression time saved, defect leakage).\n"
            f"3. **Close top demand gaps honestly** — {', '.join(top_gaps) if top_gaps else 'Docker, k6, TypeScript'} appear most often in higher-paying SDET listings.\n\n"
            f"**Question to make your resume stronger:** What was the hardest bug or release bottleneck you caught last quarter, and roughly how much time or risk did it save?"
        )
        actions = ["Go to Resume Intelligence", "Generate Tailored Draft"]
    elif any(k in q for k in ["apply", "auto", "eligible", "queue", "job", "match"]):
        lines = [f"- **{j['title']}** at {j['company']} — **{j['match_score']}%** ({j['salary_label']}, {j['eligibility']})" for j in top_jobs]
        reply = (
            f"I scanned your eligible matches against your current policy "
            f"(mode: **{policy.get('mode')}**, threshold: **{policy.get('min_match_score')}%**, daily cap: **{policy.get('daily_cap')}**):\n\n"
            + "\n".join(lines)
            + f"\n\nRight now you have **{apps_pending}** application(s) waiting for your approval and **{apps_applied}** active/submitted. "
            f"I hold external portals and missing-answer questions for review so nothing fabricated is ever sent."
        )
        actions = ["Review Eligible Jobs", "Open Auto-Apply Queue"]
    elif any(k in q for k in ["salary", "offer", "lpa", "negotiate", "pay"]):
        sb = intelligence["salary_benchmark"]
        reply = (
            f"Your target (**₹{sb['candidate_target_min']:g}–{sb['candidate_target_max']:g} LPA**) vs illustrative market benchmark:\n\n"
            f"- Median across matched roles: **₹{sb['market_median_lpa']} LPA**\n"
            f"- Top-quartile matched role: **₹{sb['market_top_quartile_lpa']} LPA**\n\n"
            f"**How to win the best offer:** Stack 2+ interviews in the same week (product companies like KitePay and Veridian Cloud pay above services bands), "
            f"defend value with measurable impact, and evaluate base salary, learning curve, and ESOP/bonus separately."
        )
        actions = ["Open Career Intelligence", "Practice Salary HR Question"]
    elif any(k in q for k in ["interview", "mock", "prepare", "question"]):
        reply = (
            f"Let's prep you to be offer-ready for **{top_jobs[0]['title'] if top_jobs else profile.get('current_role')}**.\n\n"
            f"Focus on 3 high-signal topics:\n"
            f"1. Eliminating flaky Playwright/Selenium tests in CI/CD\n"
            f"2. Validating REST APIs beyond HTTP 200 (schema, auth, SQL state, idempotency)\n"
            f"3. One STAR story featuring a concrete metric from your work\n\n"
            f"Open **Interview Coach** to submit a draft answer and get a scored rubric + upgraded structure."
        )
        actions = ["Start Mock Interview", "Draft Recruiter Follow-up"]
    else:
        reply = (
            f"I'm **JobMate AI**, your end-to-end personal career agent (currently running the built-in grounded coach — set `GEMINI_API_KEY` in `.env` for live Gemini LLM replies).\n\n"
            f"Snapshot for **{profile.get('full_name')}**:\n"
            f"- **ATS score:** {profile.get('ats_score')}/100 ({len(profile.get('skills', []))} verified skills)\n"
            f"- **Top eligible match:** {top_jobs[0]['title']} at {top_jobs[0]['company']} (**{top_jobs[0]['match_score']}%**) \n"
            f"- **Pipeline:** {apps_applied} applied/active · {apps_pending} awaiting approval\n"
            f"- **Highest-ROI gaps:** {', '.join(top_gaps) if top_gaps else 'None'}\n\n"
            f"Ask me to **improve your resume**, **rank eligible jobs**, **plan auto-apply rules**, **prep for interviews**, or **maximize your offer**."
        )
        actions = ["How can I improve my resume?", "Which jobs should I apply to?", "How do I get the best offer?"]

    return {
        "engine": "Built-in Grounded Coach (offline-ready; set GEMINI_API_KEY for live Gemini)",
        "reply": reply,
        "suggested_actions": actions,
    }
