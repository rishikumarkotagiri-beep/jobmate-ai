from __future__ import annotations

from collections import Counter
from typing import Any, Dict, List


def build_intelligence(profile: Dict[str, Any], ranked_jobs: List[Dict[str, Any]]) -> Dict[str, Any]:
    """Agent 7: Salary benchmarking, skill-gap matrix across target roles, and personalized career roadmap."""
    non_suspicious = [j for j in ranked_jobs if not j.get("is_suspicious")]
    salaries_mid = [round((j["salary_min_lpa"] + j["salary_max_lpa"]) / 2, 1) for j in non_suspicious]
    market_median = round(sum(salaries_mid) / len(salaries_mid), 1) if salaries_mid else 14.0
    market_top = max([j["salary_max_lpa"] for j in non_suspicious], default=18.0)

    cand_skills_lower = {s.lower() for s in profile.get("skills", [])}
    gap_counter: Counter[str] = Counter()
    for job in non_suspicious:
        for s in job.get("required_skills", []) + job.get("nice_to_have", []):
            if s.lower() not in cand_skills_lower:
                gap_counter[s] += 1

    top_gaps = [
        {
            "skill": skill,
            "demand_count": count,
            "salary_unlock_hint": "+₹1.5–3 LPA tier" if skill in {"Docker", "k6", "Kubernetes", "TypeScript", "Grafana"} else "Broader role eligibility",
        }
        for skill, count in gap_counter.most_common(6)
    ]

    company_comparison = [
        {
            "company": j["company"],
            "title": j["title"],
            "company_type": j["company_type"],
            "salary_label": j["salary_label"],
            "match_score": j["match_score"],
            "growth_rating": j.get("growth_rating", 75),
        }
        for j in non_suspicious[:5]
    ]

    return {
        "agent": "Agent 7 — Career Intelligence",
        "disclaimer": "Illustrative India market estimates for demo purposes (non-live compensation feed).",
        "salary_benchmark": {
            "currency": "INR (LPA)",
            "candidate_target_min": profile.get("expected_salary_min_lpa", 12),
            "candidate_target_max": profile.get("expected_salary_max_lpa", 16),
            "market_median_lpa": market_median,
            "market_top_quartile_lpa": market_top,
            "positioning": (
                "Target is well-aligned with product-company SDET/QA Automation bands."
                if profile.get("expected_salary_max_lpa", 16) <= market_top
                else "Above current demo band — emphasize Docker, k6 load testing, and ownership to defend top offers."
            ),
        },
        "skill_gaps": top_gaps,
        "company_comparison": company_comparison,
        "roadmap_8_weeks": [
            {"weeks": "Weeks 1–2", "focus": "Resume + GitHub Proof", "outcome": "Publish 1 Playwright + Pytest CI repo with HTML report & flake-rate badge; push ATS score above 90."},
            {"weeks": "Weeks 3–4", "focus": "Docker + Test Environments", "outcome": "Containerize test runners in Docker Compose for parallel API + UI execution."},
            {"weeks": "Weeks 5–6", "focus": "API Load Testing (k6 / JMeter)", "outcome": "Add p95/p99 latency benchmarks to your portfolio — unlocks ₹15–18 LPA SDET roles."},
            {"weeks": "Weeks 7–8", "focus": "Mock Interviews & Offer Strategy", "outcome": "Complete 6 technical + HR rounds with Agent 6 and compare offers on growth, stability, and base vs variable CTC."},
        ],
    }
