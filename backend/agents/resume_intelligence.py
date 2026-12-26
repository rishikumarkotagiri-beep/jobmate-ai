from __future__ import annotations

import re
from typing import Any, Dict, List

SKILL_CATALOG = [
    "Playwright",
    "Selenium",
    "Cypress",
    "Python",
    "Pytest",
    "Java",
    "JavaScript",
    "TypeScript",
    "React",
    "Next.js",
    "Node.js",
    "FastAPI",
    "SQL",
    "PostgreSQL",
    "MongoDB",
    "API Testing",
    "Postman",
    "REST",
    "GraphQL",
    "CI/CD",
    "GitHub Actions",
    "Jenkins",
    "Docker",
    "Kubernetes",
    "k6",
    "JMeter",
    "Appium",
    "Git",
    "JIRA",
    "Agile",
    "Allure",
    "Grafana",
    "Robot Framework",
    "Cucumber",
    "CSS",
]

ACTION_VERBS = {
    "built", "reduced", "automated", "designed", "implemented", "led",
    "improved", "validated", "integrated", "delivered", "accelerated", "owned",
}


def analyze_resume(
    resume_text: str,
    existing_profile: Dict[str, Any],
    overrides: Dict[str, Any] | None = None,
) -> Dict[str, Any]:
    """Agent 1: Parses resume text, extracts skills/experience/metrics, scores ATS readiness, and builds improvement actions."""
    overrides = overrides or {}
    text = (resume_text or "").strip()
    lower = text.lower()

    found_skills: List[str] = []
    for skill in SKILL_CATALOG:
        pattern = re.escape(skill.lower()).replace(r"\ ", r"\s+")
        if re.search(rf"(?<![a-z0-9]){pattern}(?![a-z0-9])", lower):
            found_skills.append(skill)

    # Normalise email / phone / experience years / CTC
    email_match = re.search(r"[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}", text)
    phone_match = re.search(r"(\+?\d[\d\s\-]{8,15}\d)", text)
    exp_match = re.search(r"(\d+(?:\.\d+)?)\s*\+?\s*(?:years?|yrs?)", lower)
    ctc_match = re.search(r"(\d+(?:\.\d+)?)\s*[-–to]+\s*(\d+(?:\.\d+)?)\s*lpa", lower)
    notice_match = re.search(r"notice(?:\s*period)?[:\s]*(\d+)\s*days?", lower)

    # Extract quantified impact bullets
    metrics = re.findall(r"\b\d+(?:\.\d+)?%|\b\d+\+\s*(?:tests|apis|suites|users|bugs|releases)?", lower)
    verb_hits = [v for v in ACTION_VERBS if re.search(rf"\b{v}\b", lower)]

    has_summary = any(k in lower for k in ["summary", "objective", "profile"])
    has_education = any(k in lower for k in ["b.tech", "b.e", "bachelor", "master", "m.tech", "university", "education"])
    has_experience = any(k in lower for k in ["experience", "present", "engineer", "developer", "intern"])
    has_links = any(k in lower for k in ["github.com", "linkedin.com", "portfolio"])

    # Compute transparent ATS score breakdown (0-100)
    skills_pts = min(30, len(found_skills) * 3)
    impact_pts = min(20, len(metrics) * 7 + min(6, len(verb_hits) * 2))
    structure_pts = (10 if has_summary else 0) + (10 if has_education else 0) + (10 if has_experience else 0)
    contact_pts = (8 if email_match else 0) + (6 if phone_match else 0) + (6 if has_links else 0)
    ats_score = max(30, min(100, skills_pts + impact_pts + structure_pts + contact_pts))

    # Build targeted improvement guidance
    improvements: List[Dict[str, str]] = []
    if not has_links:
        improvements.append({
            "priority": "High",
            "title": "Add GitHub / portfolio & LinkedIn links",
            "why": "ATS and hiring managers check live automation frameworks or API test repos to verify 2+ years of hands-on work.",
            "action": "Add a clean GitHub repository link showcasing a Playwright/Pytest CI pipeline.",
        })
    if len(metrics) < 2:
        improvements.append({
            "priority": "High",
            "title": "Quantify more outcomes with numbers",
            "why": "Resumes with measurable outcomes (e.g., regression time saved, defect leakage drop, flake rate) outperform task lists.",
            "action": "Rewrite 2 bullets using 'Action + Tool + Metric' (e.g., 'Reduced flaky E2E runs from 14% to 3% using Playwright auto-wait & retries').",
        })
    for high_demand in ["Docker", "k6", "TypeScript"]:
        if high_demand not in found_skills:
            improvements.append({
                "priority": "Medium",
                "title": f"Consider adding {high_demand} evidence",
                "why": f"Higher-paying SDET roles (₹15–18 LPA) frequently ask for {high_demand} alongside Playwright/Python.",
                "action": f"Only add {high_demand} after completing a small real project — never fabricate unverified skills.",
            })
            break
    if not has_summary:
        improvements.append({
            "priority": "Medium",
            "title": "Include a 2-line role-targeted summary",
            "why": "Helps both recruiters and semantic matchers classify your target track within 6 seconds.",
            "action": "State role, years of experience, top 3 tools, and strongest measurable win.",
        })

    # Determine role-specific variants
    role_variants = []
    if any(s in found_skills for s in ["Playwright", "Selenium", "Cypress"]):
        role_variants.append("QA Automation Engineer")
    if "Python" in found_skills or "CI/CD" in found_skills or "Docker" in found_skills:
        role_variants.append("SDET")
    if "API Testing" in found_skills or "Postman" in found_skills or "SQL" in found_skills:
        role_variants.append("Python API QA")
    if not role_variants:
        role_variants = ["Generalist Tech Profile", "Target Role Variant"]

    exp_years = float(exp_match.group(1)) if exp_match else float(existing_profile.get("experience_years", 2.0))
    sal_min = overrides.get("expected_salary_min_lpa") or (float(ctc_match.group(1)) if ctc_match else existing_profile.get("expected_salary_min_lpa", 12.0))
    sal_max = overrides.get("expected_salary_max_lpa") or (float(ctc_match.group(2)) if ctc_match else existing_profile.get("expected_salary_max_lpa", 16.0))
    notice_days = overrides.get("notice_period_days") or (int(notice_match.group(1)) if notice_match else existing_profile.get("notice_period_days", 30))

    updated_profile = {
        **existing_profile,
        "email": email_match.group(0) if email_match else existing_profile.get("email"),
        "phone": phone_match.group(1).strip() if phone_match else existing_profile.get("phone"),
        "current_role": overrides.get("current_role") or existing_profile.get("current_role", "QA Engineer"),
        "experience_years": exp_years,
        "expected_salary_min_lpa": float(sal_min),
        "expected_salary_max_lpa": float(sal_max),
        "preferred_locations": overrides.get("preferred_locations") or existing_profile.get("preferred_locations", ["India", "Remote"]),
        "notice_period_days": int(notice_days),
        "skills": sorted(set(found_skills)) if found_skills else existing_profile.get("skills", []),
        "raw_resume_text": text or existing_profile.get("raw_resume_text", ""),
        "ats_score": ats_score,
        "role_variants": role_variants,
        "verified_facts": {
            **existing_profile.get("verified_facts", {}),
            "years_experience": f"{exp_years:g} years",
            "notice_period": f"{int(notice_days)} days",
            "expected_ctc": f"{float(sal_min):g}–{float(sal_max):g} LPA",
        },
    }

    return {
        "agent": "Agent 1 — Resume Intelligence",
        "ats_score": ats_score,
        "score_breakdown": {
            "skills_keywords": skills_pts,
            "quantified_impact": impact_pts,
            "structure_sections": structure_pts,
            "contact_and_links": contact_pts,
        },
        "extracted_skills": updated_profile["skills"],
        "quantified_metrics_found": metrics,
        "role_variants": role_variants,
        "improvements": improvements,
        "profile": updated_profile,
        "ask_user_to_improve": [
            "What is your strongest measurable outcome from your latest project (e.g., % faster releases, bugs prevented)?",
            "Do you have a public GitHub or portfolio link we should verify and attach?",
            "Which target role matters most right now: QA Automation Engineer, SDET, or API QA?",
        ],
    }
