from __future__ import annotations

import os
import tempfile
import unittest
from pathlib import Path

from backend import db
from backend.agents import (
    application_writer,
    auto_apply,
    career_intelligence,
    copilot,
    followup_agent,
    interview_coach,
    job_hunter,
    job_matcher,
    resume_intelligence,
)
from backend.sample_data import DEFAULT_POLICY, DEFAULT_PROFILE, RAW_JOB_LISTINGS, SEED_APPLICATIONS


class TestJobMateAgents(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        os.environ["JOBMATE_DB_PATH"] = str(Path(self.tmp.name) / "test.db")
        db.init_db(DEFAULT_PROFILE, DEFAULT_POLICY, SEED_APPLICATIONS)

    def tearDown(self) -> None:
        os.environ.pop("JOBMATE_DB_PATH", None)
        self.tmp.cleanup()

    def test_agent1_resume_intelligence(self) -> None:
        text = (
            "Riya Verma | riya@example.com | +91 99999 88888 | https://github.com/riya\n"
            "Summary: SDET with 3 years experience.\n"
            "Built Playwright, Python, Pytest, Docker, SQL, and CI/CD suites reducing runtime by 50%.\n"
            "Education: B.Tech CS. Expected CTC: 14-18 LPA. Notice Period: 15 days."
        )
        res = resume_intelligence.analyze_resume(text, DEFAULT_PROFILE)
        self.assertGreaterEqual(res["ats_score"], 75)
        self.assertIn("Docker", res["extracted_skills"])
        self.assertEqual(res["profile"]["notice_period_days"], 15)
        self.assertIn("SDET", res["role_variants"])

    def test_agent2_dedup_and_scam_detection(self) -> None:
        res = job_hunter.discover_jobs(RAW_JOB_LISTINGS)
        self.assertEqual(res["stats"]["duplicates_removed"], 1)
        self.assertEqual(res["stats"]["suspicious_flagged"], 1)
        scam = [j for j in res["jobs"] if j["id"] == "job-scam-08"][0]
        self.assertTrue(scam["is_suspicious"])

    def test_agent3_weighted_scoring(self) -> None:
        hunted = job_hunter.discover_jobs(RAW_JOB_LISTINGS)
        ranked = job_matcher.rank_jobs(hunted["jobs"], DEFAULT_PROFILE, ["SpamHire Staffing"])
        self.assertEqual(ranked[0]["id"], "job-qa-auto-01")
        self.assertGreaterEqual(ranked[0]["match_score"], 85)
        scam = [j for j in ranked if j["id"] == "job-scam-08"][0]
        self.assertLessEqual(scam["match_score"], 18)

    def test_agent4_and_5_guardrails(self) -> None:
        hunted = job_hunter.discover_jobs(RAW_JOB_LISTINGS)
        ranked = {j["id"]: j for j in job_matcher.rank_jobs(hunted["jobs"], DEFAULT_PROFILE)}

        # Suspicious job MUST be blocked even when user approves
        scam = ranked["job-scam-08"]
        scam_draft = application_writer.prepare_application(scam, DEFAULT_PROFILE)
        out_scam = auto_apply.evaluate_and_submit(scam, scam_draft, DEFAULT_POLICY, None, 0, approved_by_user=True)
        self.assertFalse(out_scam["submitted"])
        self.assertEqual(out_scam["decision"], "blocked_suspicious")

        # Missing info job MUST hold until answered truthfully
        sdet = ranked["job-sdet-02"]
        sdet_draft = application_writer.prepare_application(sdet, DEFAULT_PROFILE)
        self.assertTrue(len(sdet_draft["missing_fields"]) >= 1)
        out_hold = auto_apply.evaluate_and_submit(sdet, sdet_draft, {**DEFAULT_POLICY, "mode": "threshold_auto"}, None, 0)
        self.assertFalse(out_hold["submitted"])
        self.assertEqual(out_hold["decision"], "needs_missing_info")

        # Approval mode holds clean job until approved, then submits & prevents duplicate
        kite = ranked["job-qa-auto-01"]
        kite_draft = application_writer.prepare_application(kite, DEFAULT_PROFILE)
        out_wait = auto_apply.evaluate_and_submit(kite, kite_draft, DEFAULT_POLICY, None, 0, approved_by_user=False)
        self.assertEqual(out_wait["decision"], "awaiting_approval")
        out_ok = auto_apply.evaluate_and_submit(kite, kite_draft, DEFAULT_POLICY, None, 0, approved_by_user=True)
        self.assertTrue(out_ok["submitted"])
        self.assertTrue(out_ok["confirmation_id"].startswith("JBM-DEMO-"))

        existing_submitted = {"status": "Applied", "confirmation_id": out_ok["confirmation_id"]}
        out_dup = auto_apply.evaluate_and_submit(kite, kite_draft, DEFAULT_POLICY, existing_submitted, 1, approved_by_user=True)
        self.assertFalse(out_dup["submitted"])
        self.assertEqual(out_dup["decision"], "duplicate_prevented")

    def test_agent6_7_8_and_copilot(self) -> None:
        session = interview_coach.start_interview("SDET", "mixed")
        self.assertGreaterEqual(len(session["questions"]), 3)
        eval_res = interview_coach.evaluate_answer(
            session["questions"][0]["question"],
            "First we replaced brittle CSS selectors with stable test-id locators and auto-wait assertions, "
            "isolated test data, enabled retries and trace artifacts. As a result flake rate dropped by 70% in CI/CD.",
            "SDET",
            session["questions"][0]["expected_topics"],
        )
        self.assertGreaterEqual(eval_res["score"], 75)

        ranked = job_matcher.rank_jobs(job_hunter.discover_jobs(RAW_JOB_LISTINGS)["jobs"], DEFAULT_PROFILE)
        intel = career_intelligence.build_intelligence(DEFAULT_PROFILE, ranked)
        self.assertEqual(len(intel["roadmap_8_weeks"]), 4)

        fu = followup_agent.draft_followup(SEED_APPLICATIONS[0], DEFAULT_PROFILE, "interview_thanks")
        self.assertIn("Northstar Enterprise", fu["subject"])

        chat = copilot.answer_copilot("How can I improve my resume?", DEFAULT_PROFILE, ranked, SEED_APPLICATIONS, intel, DEFAULT_POLICY)
        self.assertIn("ATS", chat["reply"])


if __name__ == "__main__":
    unittest.main()
