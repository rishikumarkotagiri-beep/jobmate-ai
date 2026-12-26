from __future__ import annotations

import re
from typing import Any, Dict, List

QUESTION_BANK = {
    "technical": [
        {
            "question": "How do you prevent flaky end-to-end tests in Playwright or Selenium inside CI/CD?",
            "expected_topics": ["auto-wait", "locator", "isolation", "retry", "mock", "trace", "seed"],
            "hint": "Talk about stable role/test-id locators, test data isolation, web-first assertions, trace artifacts, and mocking unstable dependencies.",
        },
        {
            "question": "Walk through how you validate a REST API beyond just checking HTTP 200.",
            "expected_topics": ["schema", "status", "sql", "auth", "edge", "idempotency", "contract", "latency"],
            "hint": "Mention schema/contract validation, negative/auth tests, DB state verification via SQL, idempotency, and response-time SLAs.",
        },
        {
            "question": "If a checkout release has 30 minutes before launch, how do you prioritize regression testing?",
            "expected_topics": ["risk", "smoke", "critical", "payment", "rollback", "monitor"],
            "hint": "Focus on risk-based prioritization: core payment/auth smoke paths, recent diff impact, automated suite run, and post-release monitoring.",
        },
    ],
    "hr": [
        {
            "question": "Tell me about a time you reduced manual effort or caught a high-impact bug before release.",
            "expected_topics": ["situation", "action", "result", "metric", "%", "team"],
            "hint": "Use STAR format with a concrete metric (e.g., 42% faster regression cycle).",
        },
        {
            "question": "Why are you exploring new opportunities and what are your compensation expectations?",
            "expected_topics": ["growth", "product", "impact", "lpa", "range", "learn"],
            "hint": "Anchor on product ownership, technical growth, and your verified market-aligned salary band.",
        },
    ],
}


def start_interview(role: str, track: str = "mixed", job: Dict[str, Any] | None = None) -> Dict[str, Any]:
    """Agent 6: Generates tailored technical and HR mock interview questions."""
    if track == "technical":
        selected = QUESTION_BANK["technical"]
    elif track == "hr":
        selected = QUESTION_BANK["hr"]
    else:
        selected = [QUESTION_BANK["technical"][0], QUESTION_BANK["technical"][1], QUESTION_BANK["hr"][0]]

    if job and job.get("missing_required_skills"):
        gap = job["missing_required_skills"][0]
        selected = selected + [{
            "question": f"This {job['title']} role lists {gap}. How would you ramp up on it honestly using your current experience?",
            "expected_topics": ["ramp", "project", "analogous", "fundamentals", "plan"],
            "hint": f"Be transparent about current level in {gap}, link to adjacent tools you know, and share a concrete 2-week learning plan.",
        }]

    return {
        "agent": "Agent 6 — Interview Coach",
        "role": role,
        "track": track,
        "company_context": job["company"] if job else "General target role",
        "questions": selected,
    }


def evaluate_answer(question: str, answer: str, role: str, expected_topics: List[str] | None = None) -> Dict[str, Any]:
    """Agent 6: Evaluates answer structure, technical depth, specificity, and gives coaching feedback."""
    text = (answer or "").strip()
    lower = text.lower()
    words = re.findall(r"\b\w+\b", lower)
    topics = expected_topics or ["example", "metric", "result", "ci/cd", "test", "api"]

    hits = [t for t in topics if t.lower() in lower]
    missing = [t for t in topics if t.lower() not in lower]

    has_metric = bool(re.search(r"\b\d+(?:\.\d+)?%|\b\d+\s*(?:ms|sec|min|days?|hours?|tests?)", lower))
    has_structure = any(k in lower for k in ["first", "then", "because", "result", "so we", "finally", "impact"])

    depth = min(40, round((len(hits) / max(1, len(topics))) * 40))
    clarity = 20 if 25 <= len(words) <= 260 else 12 if len(words) >= 12 else 5
    evidence = 25 if has_metric else 12
    structure = 15 if has_structure else 8
    score = max(15, min(100, depth + clarity + evidence + structure))

    strengths = []
    if hits:
        strengths.append(f"Covered key signals: {', '.join(hits[:4])}.")
    if has_metric:
        strengths.append("Included concrete numbers/metrics — strong credibility signal.")
    if has_structure:
        strengths.append("Clear step-by-step reasoning.")

    improvements = []
    if missing:
        improvements.append(f"Add depth on: {', '.join(missing[:3])}.")
    if not has_metric:
        improvements.append("Quantify the impact (e.g., '% faster', 'flake rate dropped from X to Y', or latency target).")
    if len(words) < 30:
        improvements.append("Expand to 4–6 concise sentences covering context, your exact action, and the outcome.")

    return {
        "agent": "Agent 6 — Interview Coach",
        "role": role,
        "question": question,
        "score": score,
        "verdict": "Offer-Ready" if score >= 82 else "Solid — Polish Details" if score >= 62 else "Needs Stronger Structure",
        "breakdown": {"technical_depth": depth, "evidence_metrics": evidence, "clarity": clarity, "structure": structure},
        "strengths": strengths or ["Direct attempt at answering the prompt."],
        "improvements": improvements,
        "upgraded_outline": (
            "1) Context & risk -> 2) Specific tool/method you chose -> 3) Tradeoff or edge case -> 4) Measurable outcome."
        ),
    }
