from __future__ import annotations

import uuid
from datetime import datetime, timedelta, timezone
from typing import Any, Dict


def draft_followup(application: Dict[str, Any], profile: Dict[str, Any], kind: str = "post_apply") -> Dict[str, Any]:
    """Agent 8: Prepares recruiter follow-up messages, reminders, and thank-you notes."""
    company = application["company"]
    title = application["job_title"]
    name = profile.get("full_name", "Candidate")
    due = (datetime.now(timezone.utc) + timedelta(days=3 if kind == "post_apply" else 1 if kind == "interview_thanks" else 7)).strftime("%Y-%m-%d")

    if kind == "interview_thanks":
        subject = f"Thank you — {title} interview at {company}"
        body = (
            f"Hi {company} Interview Team,\n\n"
            f"Thank you for taking the time to speak with me about the {title} role. "
            f"I enjoyed discussing your quality engineering priorities and how my automation "
            f"experience in {', '.join(profile.get('skills', [])[:4])} can contribute early.\n\n"
            f"Please let me know if I can share any additional examples or references.\n\n"
            f"Best regards,\n{name}"
        )
    elif kind == "nudge":
        subject = f"Checking in on my {title} application — {name}"
        body = (
            f"Hi {company} Recruiting Team,\n\n"
            f"I wanted to briefly check in on my application for the {title} position"
            f"{' (ref: ' + application['confirmation_id'] + ')' if application.get('confirmation_id') else ''}. "
            f"I remain very enthusiastic about the team and am happy to coordinate an introductory call.\n\n"
            f"Best regards,\n{name}"
        )
    else:
        subject = f"Application follow-up: {title} — {name}"
        body = (
            f"Hi {company} Hiring Team,\n\n"
            f"I recently applied for the {title} role"
            f"{' (ref: ' + application['confirmation_id'] + ')' if application.get('confirmation_id') else ''} "
            f"and wanted to share a quick note on why it is a strong match ({application['match_score']}% skill/role fit). "
            f"My focus over the past {profile.get('experience_years', 2):g} years has been building reliable "
            f"{', '.join(profile.get('skills', [])[:4])} automation.\n\n"
            f"Looking forward to next steps!\n\nBest regards,\n{name}"
        )

    return {
        "id": f"fu-{uuid.uuid4().hex[:8]}",
        "application_id": application["id"],
        "company": company,
        "job_title": title,
        "kind": kind,
        "due_date": due,
        "status": "Draft Ready",
        "subject": subject,
        "body": body,
    }
