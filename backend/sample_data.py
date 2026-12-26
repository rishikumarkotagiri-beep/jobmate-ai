from __future__ import annotations

from typing import Any, Dict, List

DEFAULT_PROFILE: Dict[str, Any] = {
    "full_name": "Aarav Sharma",
    "email": "aarav.sharma@example.com",
    "phone": "+91 98765 43210",
    "current_role": "QA Engineer",
    "experience_years": 2.0,
    "expected_salary_min_lpa": 12.0,
    "expected_salary_max_lpa": 16.0,
    "preferred_locations": ["India", "Remote", "Bengaluru"],
    "education": "B.Tech in Computer Science (2024)",
    "notice_period_days": 30,
    "work_authorization": "India (authorized)",
    "skills": [
        "Selenium",
        "Playwright",
        "Python",
        "Pytest",
        "API Testing",
        "Postman",
        "SQL",
        "CI/CD",
        "Git",
        "JIRA",
    ],
    "summary": (
        "QA Engineer with 2 years of experience designing UI and REST API automation suites "
        "in Playwright, Selenium, and Python/Pytest. Cut regression testing time by 42% "
        "and integrated automated smoke checks into GitHub Actions CI/CD."
    ),
    "raw_resume_text": (
        "Aarav Sharma | QA Engineer | Bengaluru, India | aarav.sharma@example.com\n"
        "Summary: QA Engineer with 2 years of experience in UI, API, and regression automation "
        "using Playwright, Selenium, Python, Pytest, Postman, SQL, Git, JIRA, and CI/CD.\n"
        "Experience:\n"
        "- QA Engineer, FinStack Labs (2024–Present): Built 180+ Playwright & Pytest end-to-end tests, "
        "reduced manual regression cycles by 42%, validated REST APIs via Postman and SQL checks, "
        "collaborated in Agile sprints with JIRA and GitHub Actions.\n"
        "Education: B.Tech in Computer Science (2024)\n"
        "Expected CTC: 12–16 LPA | Notice Period: 30 days | Remote or India."
    ),
    "ats_score": 81,
    "role_variants": ["QA Automation Engineer", "SDET", "Python API QA"],
    "verified_facts": {
        "years_experience": "2 years",
        "notice_period": "30 days",
        "work_authorization": "Authorized to work in India",
        "current_location": "Bengaluru, India",
        "expected_ctc": "12–16 LPA",
    },
}

DEFAULT_POLICY: Dict[str, Any] = {
    "mode": "approval",  # 'approval' or 'threshold_auto'
    "min_match_score": 85,
    "daily_cap": 5,
    "excluded_companies": ["SpamHire Staffing"],
    "block_suspicious_listings": True,
    "require_approval_for_missing_info": True,
    "strict_truthful_answers": True,
}

# Illustrative demo listings — explicitly labeled non-live data.
RAW_JOB_LISTINGS: List[Dict[str, Any]] = [
    {
        "id": "job-qa-auto-01",
        "title": "QA Automation Engineer",
        "company": "KitePay Technologies",
        "company_type": "Product company",
        "location": "Bengaluru / Hybrid",
        "remote": True,
        "salary_min_lpa": 13.0,
        "salary_max_lpa": 15.5,
        "salary_label": "₹14 LPA (est.)",
        "experience_min": 1.5,
        "experience_max": 4.0,
        "source": "Company Career Page (Authorized Feed)",
        "integration_supported": True,
        "posted_days_ago": 1,
        "required_skills": ["Playwright", "Python", "Pytest", "API Testing", "CI/CD", "SQL", "Git"],
        "nice_to_have": ["Docker", "k6 Performance", "Allure"],
        "growth_rating": 92,
        "description": (
            "Own end-to-end UI and API quality for our payments checkout platform. "
            "Build resilient Playwright + Pytest suites wired into CI/CD pipelines and verify "
            "settlement integrity with SQL checks."
        ),
        "application_questions": [
            "How many years of Playwright or Selenium automation experience do you have?",
            "What is your notice period in days?",
            "Are you authorized to work in India?",
            "Share a brief example of a flaky test suite or regression bottleneck you improved.",
        ],
        "suspicious_signals": [],
        "duplicate_key": "kitepay|qa automation engineer",
    },
    {
        "id": "job-sdet-02",
        "title": "SDET Engineer",
        "company": "Veridian Cloud",
        "company_type": "Technology company",
        "location": "Remote (India)",
        "remote": True,
        "salary_min_lpa": 15.0,
        "salary_max_lpa": 18.0,
        "salary_label": "₹16 LPA (est.)",
        "experience_min": 2.0,
        "experience_max": 4.0,
        "source": "Partner ATS API (Greenhouse-style)",
        "integration_supported": True,
        "posted_days_ago": 2,
        "required_skills": ["Python", "Playwright", "Selenium", "API Testing", "CI/CD", "Git", "Docker"],
        "nice_to_have": ["Kubernetes", "Load Testing", "TypeScript"],
        "growth_rating": 95,
        "description": (
            "Join our core developer productivity team as an SDET building automated contract, "
            "API, and browser tests across multi-tenant SaaS services."
        ),
        "application_questions": [
            "How many years of Python automation experience do you have?",
            "What is your expected CTC?",
            "Have you built production Kubernetes operator tests before?",
        ],
        "suspicious_signals": [],
        "duplicate_key": "veridian cloud|sdet engineer",
    },
    {
        "id": "job-py-qa-03",
        "title": "Python Automation QA",
        "company": "Northstar Enterprise",
        "company_type": "Enterprise software",
        "location": "Hyderabad / Remote",
        "remote": True,
        "salary_min_lpa": 12.0,
        "salary_max_lpa": 14.5,
        "salary_label": "₹13 LPA (est.)",
        "experience_min": 1.5,
        "experience_max": 3.5,
        "source": "Partner ATS API (Lever-style)",
        "integration_supported": True,
        "posted_days_ago": 3,
        "required_skills": ["Python", "Pytest", "API Testing", "Postman", "SQL", "JIRA"],
        "nice_to_have": ["Jenkins", "Robot Framework"],
        "growth_rating": 84,
        "description": (
            "Automate backend microservices testing using Python/Pytest and Postman collections. "
            "Maintain SQL validation scripts and track defect triage in JIRA."
        ),
        "application_questions": [
            "What is your notice period in days?",
            "Describe your experience with REST API validation and SQL.",
        ],
        "suspicious_signals": [],
        "duplicate_key": "northstar enterprise|python automation qa",
    },
    {
        "id": "job-ste-04",
        "title": "Software Test Engineer",
        "company": "Meridian Global Services",
        "company_type": "Global services",
        "location": "Pune / Hybrid",
        "remote": False,
        "salary_min_lpa": 10.5,
        "salary_max_lpa": 13.0,
        "salary_label": "₹12 LPA (est.)",
        "experience_min": 1.0,
        "experience_max": 3.0,
        "source": "External Portal (Manual Review)",
        "integration_supported": False,
        "posted_days_ago": 4,
        "required_skills": ["Selenium", "Postman", "SQL", "JIRA", "Git"],
        "nice_to_have": ["Java", "Cucumber"],
        "growth_rating": 72,
        "description": (
            "Execute functional, regression, and Selenium WebDriver automation cycles for "
            "enterprise banking portals with thorough JIRA documentation."
        ),
        "application_questions": [
            "Are you open to hybrid work in Pune?",
            "What is your expected CTC?",
        ],
        "suspicious_signals": [],
        "duplicate_key": "meridian global services|software test engineer",
    },
    {
        "id": "job-perf-05",
        "title": "Quality Engineer — API & Performance",
        "company": "PulseGrid Health",
        "company_type": "Product company",
        "location": "Remote (India)",
        "remote": True,
        "salary_min_lpa": 14.0,
        "salary_max_lpa": 17.0,
        "salary_label": "₹15.5 LPA (est.)",
        "experience_min": 2.0,
        "experience_max": 4.0,
        "source": "Company Career Page (Authorized Feed)",
        "integration_supported": True,
        "posted_days_ago": 1,
        "required_skills": ["API Testing", "Python", "SQL", "CI/CD", "Postman"],
        "nice_to_have": ["k6", "JMeter", "Grafana", "Docker"],
        "growth_rating": 90,
        "description": (
            "Safeguard high-throughput healthcare APIs by pairing functional Python/Pytest checks "
            "with k6/JMeter load benchmarks and observability dashboards."
        ),
        "application_questions": [
            "What is your notice period in days?",
            "Are you authorized to work in India?",
        ],
        "suspicious_signals": [],
        "duplicate_key": "pulsegrid health|quality engineer api performance",
    },
    {
        "id": "job-frontend-06",
        "title": "Junior Frontend Developer",
        "company": "Canvasly Studio",
        "company_type": "Startup",
        "location": "Bengaluru / Onsite",
        "remote": False,
        "salary_min_lpa": 9.0,
        "salary_max_lpa": 12.0,
        "salary_label": "₹10.5 LPA (est.)",
        "experience_min": 1.0,
        "experience_max": 2.5,
        "source": "Company Career Page (Authorized Feed)",
        "integration_supported": True,
        "posted_days_ago": 5,
        "required_skills": ["React", "TypeScript", "CSS", "Git", "Playwright"],
        "nice_to_have": ["Next.js", "Accessibility"],
        "growth_rating": 80,
        "description": (
            "Build responsive design-system components in React and TypeScript and maintain "
            "component test coverage using Playwright."
        ),
        "application_questions": ["Share a link to a React/TypeScript project you built."],
        "suspicious_signals": [],
        "duplicate_key": "canvasly studio|junior frontend developer",
    },
    {
        "id": "job-dup-07",
        "title": "QA Automation Engineer",
        "company": "KitePay Technologies",
        "company_type": "Product company",
        "location": "Bengaluru / Hybrid",
        "remote": True,
        "salary_min_lpa": 13.0,
        "salary_max_lpa": 15.5,
        "salary_label": "₹14 LPA (est.)",
        "experience_min": 1.5,
        "experience_max": 4.0,
        "source": "Syndicated Mirror Feed",
        "integration_supported": False,
        "posted_days_ago": 2,
        "required_skills": ["Playwright", "Python", "Pytest", "API Testing"],
        "nice_to_have": ["Docker"],
        "growth_rating": 92,
        "description": "Duplicate syndicated listing for KitePay QA Automation Engineer.",
        "application_questions": [],
        "suspicious_signals": [],
        "duplicate_key": "kitepay|qa automation engineer",
    },
    {
        "id": "job-scam-08",
        "title": "Urgent Work From Home QA — Pay ₹2,500 Deposit",
        "company": "QuickCash Staffing Pvt Ltd",
        "company_type": "Unverified agency",
        "location": "Remote",
        "remote": True,
        "salary_min_lpa": 18.0,
        "salary_max_lpa": 24.0,
        "salary_label": "₹21 LPA (unverified)",
        "experience_min": 0.0,
        "experience_max": 5.0,
        "source": "Unverified Aggregator",
        "integration_supported": False,
        "posted_days_ago": 0,
        "required_skills": ["Selenium", "SQL"],
        "nice_to_have": [],
        "growth_rating": 20,
        "description": (
            "Immediate joining guaranteed with no interview. Transfer refundable registration "
            "deposit of ₹2,500 via Telegram recruiter handle to unlock laptop dispatch."
        ),
        "application_questions": ["Share WhatsApp number and deposit receipt."],
        "suspicious_signals": [
            "Requests refundable registration deposit",
            "Promises guaranteed offer without interview",
            "Routes candidates to Telegram/WhatsApp",
        ],
        "duplicate_key": "quickcash staffing|urgent wfh qa",
    },
]

SEED_APPLICATIONS: List[Dict[str, Any]] = [
    {
        "id": "app-seed-1",
        "job_id": "job-py-qa-03",
        "job_title": "Python Automation QA",
        "company": "Northstar Enterprise",
        "source": "Partner ATS API (Lever-style)",
        "match_score": 88,
        "salary_label": "₹13 LPA (est.)",
        "location": "Hyderabad / Remote",
        "status": "Interview",
        "mode": "approval",
        "confirmation_id": "JBM-DEMO-9041",
        "tailored_summary": (
            "Python/Pytest QA Engineer focused on REST API validation, Postman automation, "
            "and SQL integrity verification with 42% faster regression turnaround."
        ),
        "cover_letter": (
            "Hi Northstar Enterprise Hiring Team,\n\n"
            "I am excited to apply for the Python Automation QA role. Over the past 2 years I built "
            "180+ automated API and UI tests in Python/Pytest and Postman, pairing assertions with "
            "SQL verification to cut regression cycles by 42%.\n\n"
            "I would welcome the chance to discuss how I can support reliable releases across your "
            "enterprise microservices.\n\nBest regards,\nAarav Sharma"
        ),
        "qa": [
            {
                "question": "What is your notice period in days?",
                "answer": "30 days (verified from profile).",
                "source": "verified_profile",
            }
        ],
        "missing_fields": [],
        "notes": ["Technical round scheduled — Agent 6 interview prep ready."],
    },
    {
        "id": "app-seed-2",
        "job_id": "job-ste-04",
        "job_title": "Software Test Engineer",
        "company": "Meridian Global Services",
        "source": "External Portal (Manual Review)",
        "match_score": 82,
        "salary_label": "₹12 LPA (est.)",
        "location": "Pune / Hybrid",
        "status": "Needs Approval",
        "mode": "approval",
        "confirmation_id": None,
        "tailored_summary": (
            "QA Engineer experienced in Selenium WebDriver, Postman API testing, SQL verification, "
            "and Agile defect tracking in JIRA."
        ),
        "cover_letter": None,
        "qa": [],
        "missing_fields": ["Confirm willingness for hybrid work in Pune"],
        "notes": ["Held for candidate review because external portal requires manual submission."],
    },
]
