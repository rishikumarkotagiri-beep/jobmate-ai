from __future__ import annotations

from typing import Any, Dict, List


def score_job(job: Dict[str, Any], profile: Dict[str, Any], excluded_companies: List[str] | None = None) -> Dict[str, Any]:
    """Agent 3: Computes transparent 0–100 match score across skills, experience, salary, location, and growth."""
    excluded_lower = {c.strip().lower() for c in (excluded_companies or []) if c.strip()}
    candidate_skills = {s.lower(): s for s in profile.get("skills", [])}
    req_skills = job.get("required_skills", [])
    nice_skills = job.get("nice_to_have", [])

    matched_req = [s for s in req_skills if s.lower() in candidate_skills]
    missing_req = [s for s in req_skills if s.lower() not in candidate_skills]
    matched_nice = [s for s in nice_skills if s.lower() in candidate_skills]
    missing_nice = [s for s in nice_skills if s.lower() not in candidate_skills]

    # Weight: Skills 45 | Experience 20 | Salary 15 | Location 10 | Growth 10
    req_ratio = (len(matched_req) / len(req_skills)) if req_skills else 1.0
    nice_bonus = min(1.0, len(matched_nice) / max(1, len(nice_skills))) if nice_skills else 0.0
    skills_score = round(45 * min(1.0, req_ratio * 0.92 + nice_bonus * 0.15))

    exp = float(profile.get("experience_years", 2.0))
    emin = float(job.get("experience_min", 0.0))
    emax = float(job.get("experience_max", 5.0))
    if emin <= exp <= emax:
        exp_score = 20
    elif exp < emin:
        gap = emin - exp
        exp_score = max(4, round(20 - gap * 8))
    else:
        exp_score = max(12, round(20 - (exp - emax) * 3))

    c_min = float(profile.get("expected_salary_min_lpa", 12.0))
    c_max = float(profile.get("expected_salary_max_lpa", 16.0))
    j_min = float(job.get("salary_min_lpa", 0.0))
    j_max = float(job.get("salary_max_lpa", 0.0))
    if j_max >= c_min and j_min <= c_max:
        salary_score = 15
    elif j_max >= c_min * 0.88:
        salary_score = 10
    else:
        salary_score = 5

    pref_locs = [p.lower() for p in profile.get("preferred_locations", [])]
    job_loc = job.get("location", "").lower()
    if job.get("remote") and any("remote" in p or "india" in p for p in pref_locs):
        loc_score = 10
    elif any(p in job_loc for p in pref_locs):
        loc_score = 10
    elif "india" in pref_locs:
        loc_score = 7
    else:
        loc_score = 4

    growth_score = round((job.get("growth_rating", 75) / 100.0) * 10)
    total = max(0, min(100, skills_score + exp_score + salary_score + loc_score + growth_score))

    if job.get("is_suspicious"):
        total = min(total, 18)

    is_excluded = job["company"].lower() in excluded_lower
    eligibility = (
        "Blocked (Suspicious)"
        if job.get("is_suspicious")
        else "Excluded by Policy"
        if is_excluded
        else "Strong Match"
        if total >= 85
        else "Eligible — Review"
        if total >= 70
        else "Stretch Role"
    )

    return {
        **job,
        "match_score": total,
        "match_breakdown": {
            "skills": skills_score,
            "experience": exp_score,
            "salary": salary_score,
            "location": loc_score,
            "growth": growth_score,
        },
        "matched_skills": matched_req + matched_nice,
        "missing_required_skills": missing_req,
        "missing_nice_to_have": missing_nice,
        "eligibility": eligibility,
        "is_excluded": is_excluded,
    }


def rank_jobs(jobs: List[Dict[str, Any]], profile: Dict[str, Any], excluded_companies: List[str] | None = None) -> List[Dict[str, Any]]:
    scored = [score_job(j, profile, excluded_companies) for j in jobs]
    return sorted(scored, key=lambda x: (x.get("is_suspicious", False), -x["match_score"]))
