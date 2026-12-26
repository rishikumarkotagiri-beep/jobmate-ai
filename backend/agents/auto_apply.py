from __future__ import annotations

import uuid
from typing import Any, Dict, List


def evaluate_and_submit(
    job: Dict[str, Any],
    draft: Dict[str, Any],
    policy: Dict[str, Any],
    existing_app: Dict[str, Any] | None,
    applied_today: int,
    approved_by_user: bool = False,
    manual_answers: Dict[str, str] | None = None,
) -> Dict[str, Any]:
    """Agent 5: Enforces guardrails (anti-scam, exclusions, duplicates, daily cap, approval mode, missing facts) before submitting."""
    manual_answers = manual_answers or {}

    # Merge any user-provided answers for previously missing questions
    qa = []
    remaining_missing: List[str] = []
    for item in draft.get("qa", []):
        q = item["question"]
        if item.get("source") == "needs_candidate_input":
            if manual_answers.get(q, "").strip():
                qa.append({"question": q, "answer": manual_answers[q].strip(), "source": "candidate_verified"})
            else:
                qa.append(item)
                remaining_missing.append(q)
        else:
            qa.append(item)

    # Hard safety blocks
    if policy.get("block_suspicious_listings", True) and job.get("is_suspicious"):
        return {
            "submitted": False,
            "decision": "blocked_suspicious",
            "reason": "Blocked by safety filter: listing has suspicious signals (" + "; ".join(job.get("suspicious_signals", [])) + ").",
            "status": "Blocked",
            "confirmation_id": None,
            "qa": qa,
            "missing_fields": remaining_missing,
        }

    excluded = {c.strip().lower() for c in policy.get("excluded_companies", []) if c.strip()}
    if job["company"].lower() in excluded:
        return {
            "submitted": False,
            "decision": "blocked_excluded",
            "reason": f"{job['company']} is on your excluded companies list.",
            "status": "Skipped",
            "confirmation_id": None,
            "qa": qa,
            "missing_fields": remaining_missing,
        }

    if existing_app and existing_app.get("confirmation_id"):
        return {
            "submitted": False,
            "decision": "duplicate_prevented",
            "reason": f"Already submitted ({existing_app['confirmation_id']}). Duplicate application prevented.",
            "status": existing_app["status"],
            "confirmation_id": existing_app["confirmation_id"],
            "qa": qa,
            "missing_fields": remaining_missing,
        }

    if applied_today >= int(policy.get("daily_cap", 5)):
        return {
            "submitted": False,
            "decision": "daily_cap_reached",
            "reason": f"Daily cap of {policy.get('daily_cap', 5)} applications reached. Queued for tomorrow.",
            "status": "Needs Approval",
            "confirmation_id": None,
            "qa": qa,
            "missing_fields": remaining_missing,
        }

    if remaining_missing and policy.get("require_approval_for_missing_info", True):
        return {
            "submitted": False,
            "decision": "needs_missing_info",
            "reason": "Waiting for your truthful answers to unverified application questions — Agent 5 never fabricates responses.",
            "status": "Needs Approval",
            "confirmation_id": None,
            "qa": qa,
            "missing_fields": remaining_missing,
        }

    below_threshold = job.get("match_score", 0) < int(policy.get("min_match_score", 85))
    mode = policy.get("mode", "approval")

    if not approved_by_user:
        if mode == "approval":
            return {
                "submitted": False,
                "decision": "awaiting_approval",
                "reason": "Approval Mode is active. Review your tailored resume, cover letter, and answers before submitting.",
                "status": "Needs Approval",
                "confirmation_id": None,
                "qa": qa,
                "missing_fields": remaining_missing,
            }
        if below_threshold:
            return {
                "submitted": False,
                "decision": "below_threshold",
                "reason": f"Match score {job.get('match_score')}% is below your auto-apply threshold ({policy.get('min_match_score')}%). Held for manual review.",
                "status": "Needs Approval",
                "confirmation_id": None,
                "qa": qa,
                "missing_fields": remaining_missing,
            }
        if not job.get("integration_supported"):
            return {
                "submitted": False,
                "decision": "external_portal_review",
                "reason": "External portal does not expose an authorized submission API. Application kit prepared for one-click manual review.",
                "status": "Needs Approval",
                "confirmation_id": None,
                "qa": qa,
                "missing_fields": remaining_missing,
            }

    # Simulated authorized submission receipt (clearly marked DEMO)
    confirmation_id = f"JBM-DEMO-{uuid.uuid4().hex[:6].upper()}"
    channel = "Authorized ATS Integration (Simulated)" if job.get("integration_supported") else "Candidate-Confirmed Portal Submission (Logged)"
    return {
        "submitted": True,
        "decision": "submitted",
        "reason": f"Submitted via {channel}. Confirmation saved.",
        "status": "Applied",
        "confirmation_id": confirmation_id,
        "qa": qa,
        "missing_fields": remaining_missing,
    }
