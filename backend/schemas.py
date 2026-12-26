from __future__ import annotations

from typing import Dict, List, Optional
from pydantic import BaseModel, Field


class CandidateProfile(BaseModel):
    full_name: str = "Aarav Sharma"
    email: str = "aarav.sharma@example.com"
    phone: str = "+91 98765 43210"
    current_role: str = "QA Engineer"
    experience_years: float = 2.0
    expected_salary_min_lpa: float = 12.0
    expected_salary_max_lpa: float = 16.0
    preferred_locations: List[str] = Field(default_factory=lambda: ["India", "Remote", "Bengaluru"])
    education: str = "B.Tech in Computer Science (2024)"
    notice_period_days: int = 30
    work_authorization: str = "India (authorized)"
    skills: List[str] = Field(
        default_factory=lambda: [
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
        ]
    )
    summary: str = (
        "QA Engineer with 2 years of experience building UI and API automation suites "
        "using Playwright, Selenium, and Python/Pytest. Reduced regression cycles by 42% "
        "across web and REST microservices."
    )
    raw_resume_text: str = ""
    ats_score: int = 78
    role_variants: List[str] = Field(
        default_factory=lambda: ["QA Automation Engineer", "SDET", "Python API QA"]
    )
    verified_facts: Dict[str, str] = Field(default_factory=dict)


class ResumeAnalyzeRequest(BaseModel):
    resume_text: str
    current_role: Optional[str] = None
    expected_salary_min_lpa: Optional[float] = None
    expected_salary_max_lpa: Optional[float] = None
    preferred_locations: Optional[List[str]] = None
    notice_period_days: Optional[int] = None


class AutoApplyPolicy(BaseModel):
    mode: str = Field(default="approval", description="'approval' or 'threshold_auto'")
    min_match_score: int = Field(default=85, ge=50, le=100)
    daily_cap: int = Field(default=5, ge=1, le=25)
    excluded_companies: List[str] = Field(default_factory=list)
    block_suspicious_listings: bool = True
    require_approval_for_missing_info: bool = True
    strict_truthful_answers: bool = True


class PrepareApplicationRequest(BaseModel):
    job_id: str
    role_variant: Optional[str] = None


class SubmitApplicationRequest(BaseModel):
    job_id: str
    approved_by_user: bool = False
    manual_answers: Dict[str, str] = Field(default_factory=dict)


class UpdateApplicationStatusRequest(BaseModel):
    status: str
    note: Optional[str] = None


class InterviewStartRequest(BaseModel):
    job_id: Optional[str] = None
    role: Optional[str] = None
    track: str = "mixed"  # technical | hr | mixed


class InterviewEvaluateRequest(BaseModel):
    question: str
    answer: str
    role: str = "QA Automation Engineer"
    expected_topics: List[str] = Field(default_factory=list)


class FollowupDraftRequest(BaseModel):
    application_id: str
    kind: str = "post_apply"  # post_apply | interview_thanks | nudge


class CopilotChatRequest(BaseModel):
    message: str
    focus_job_id: Optional[str] = None
