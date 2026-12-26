from __future__ import annotations

from typing import Any, Dict, List, Tuple


def discover_jobs(raw_listings: List[Dict[str, Any]], include_flagged: bool = True) -> Dict[str, Any]:
    """Agent 2: Aggregates authorized feeds, deduplicates mirrors, and flags suspicious vacancies."""
    seen: Dict[str, Dict[str, Any]] = {}
    duplicates_removed: List[Dict[str, str]] = []
    suspicious_flagged: List[Dict[str, Any]] = []
    clean_jobs: List[Dict[str, Any]] = []

    for job in raw_listings:
        key = job.get("duplicate_key") or f"{job['company'].lower()}|{job['title'].lower()}"
        if key in seen:
            duplicates_removed.append({
                "id": job["id"],
                "title": job["title"],
                "company": job["company"],
                "dropped_source": job["source"],
                "kept_source": seen[key]["source"],
            })
            continue

        # Simple trust heuristics in addition to feed signals
        desc_lower = job.get("description", "").lower()
        signals = list(job.get("suspicious_signals", []))
        if any(term in desc_lower for term in ["deposit", "registration fee", "pay ₹", "whatsapp", "telegram"]) and not signals:
            signals.append("Contains fee or off-platform chat solicitation")
        is_suspicious = len(signals) > 0

        enriched = {
            **job,
            "suspicious_signals": signals,
            "is_suspicious": is_suspicious,
            "trust_status": "Suspicious" if is_suspicious else "Verified Feed" if job.get("integration_supported") else "Manual Portal",
        }
        seen[key] = enriched
        if is_suspicious:
            suspicious_flagged.append({
                "id": enriched["id"],
                "title": enriched["title"],
                "company": enriched["company"],
                "signals": signals,
            })
            if include_flagged:
                clean_jobs.append(enriched)
        else:
            clean_jobs.append(enriched)

    return {
        "agent": "Agent 2 — Job Hunter",
        "disclaimer": "Illustrative demo vacancies — connect authorized ATS/partner APIs (Greenhouse, Lever, Ashby, employer feeds) for live listings.",
        "jobs": clean_jobs,
        "duplicates_removed": duplicates_removed,
        "suspicious_flagged": suspicious_flagged,
        "stats": {
            "raw_scanned": len(raw_listings),
            "unique_roles": len(clean_jobs),
            "duplicates_removed": len(duplicates_removed),
            "suspicious_flagged": len(suspicious_flagged),
        },
    }
