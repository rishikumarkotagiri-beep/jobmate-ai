(() => {
  'use strict';

  const AGENTS_CATALOG = [
    { name: 'Agent 1: Resume Intelligence', desc: 'Parses resumes, extracts verified skills, scores ATS readiness, and builds role variants.', view: 'resume' },
    { name: 'Agent 2: Job Hunter', desc: 'Scans authorized sources, deduplicates mirrors, and flags suspicious fee/chat scams.', view: 'jobs' },
    { name: 'Agent 3: Job Matcher', desc: 'Weighted 0–100 score across skills, experience, ₹ LPA band, location, and growth.', view: 'jobs' },
    { name: 'Agent 4: Application Writer', desc: 'Drafts tailored summaries, cover letters, and truthful answers from verified facts.', view: 'apply' },
    { name: 'Agent 5: Auto Apply', desc: 'Enforces daily cap, threshold, exclusions, duplicates, and approval controls.', view: 'apply' },
    { name: 'Agent 6: Interview Coach', desc: 'Technical & HR mock sessions with scored rubrics and actionable upgrades.', view: 'interview' },
    { name: 'Agent 7: Career Intelligence', desc: 'Salary benchmarks, skill-gap demand, company comparison, and 8-week roadmap.', view: 'intelligence' },
    { name: 'Agent 8: Follow-up Agent', desc: 'Tracks pipeline states and drafts post-apply, nudge, and thank-you notes.', view: 'tracker' },
  ];

  const STATUS_OPTIONS = ['Shortlisted', 'Draft Ready', 'Needs Approval', 'Applied', 'Interview', 'Offer', 'Declined', 'Skipped'];

  let state = {
    workspace: null,
    lastResumeAnalysis: null,
    interviewSession: null,
    activeKitJobId: null,
  };

  const $ = (sel) => document.querySelector(sel);
  const $$ = (sel) => Array.from(document.querySelectorAll(sel));

  function esc(str) {
    return String(str ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  function fmtRich(str) {
    return esc(str).replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>');
  }

  let toastTimer = null;
  function toast(msg) {
    const el = $('#toast');
    el.textContent = msg;
    el.classList.add('show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.remove('show'), 2800);
  }

  async function api(url, opts = {}) {
    const res = await fetch(url, {
      headers: opts.body instanceof FormData ? undefined : { 'Content-Type': 'application/json' },
      ...opts,
    });
    if (!res.ok) {
      let detail = `Request failed (${res.status})`;
      try {
        const j = await res.json();
        detail = j.detail || detail;
      } catch (_) {}
      throw new Error(detail);
    }
    return res.json();
  }

  function switchView(viewId) {
    $$('.nav-btn').forEach((b) => b.classList.toggle('active', b.dataset.view === viewId));
    $$('.view-panel').forEach((p) => p.classList.toggle('active', p.id === `view-${viewId}`));
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }

  function renderAll() {
    const w = state.workspace;
    if (!w) return;
    renderOverview(w);
    renderResume(w);
    renderJobs(w);
    renderApplyStudio(w);
    renderTracker(w);
    renderInterviewSelect(w);
    renderIntelligence(w);
  }

  function renderOverview(w) {
    const p = w.profile;
    const jobs = w.jobs_data.jobs;
    const strong = jobs.filter((j) => !j.is_suspicious && j.match_score >= 85).length;
    const suspicious = jobs.filter((j) => j.is_suspicious).length;
    const active = w.applications.filter((a) => ['Applied', 'Interview', 'Offer'].includes(a.status)).length;
    const pending = w.applications.filter((a) => a.status === 'Needs Approval').length;

    $('#badge-ats').textContent = p.ats_score;
    $('#badge-jobs').textContent = jobs.length;
    $('#badge-pending').textContent = pending;
    $('#badge-apps').textContent = w.applications.length;

    $('#kpi-ats').textContent = `${p.ats_score}/100`;
    $('#kpi-skills').textContent = `${(p.skills || []).length} verified skills extracted`;
    $('#kpi-strong').textContent = strong;
    $('#kpi-blocked').textContent = `${suspicious} suspicious blocked`;
    $('#kpi-pipeline').textContent = active;
    $('#kpi-pending').textContent = `${pending} awaiting approval`;
    $('#kpi-cap').textContent = `${w.applied_today}/${w.policy.daily_cap}`;
    $('#kpi-mode').textContent = w.policy.mode === 'approval' ? 'Approval Mode active' : `Auto ≥${w.policy.min_match_score}% (ATS API)`;

    $('#activity-list').innerHTML = w.activity.length
      ? w.activity
          .map(
            (a) => `
        <div class="activity-item">
          <div><strong>${esc(a.agent)}</strong> — ${esc(a.action)}</div>
          <div>${esc(a.detail)}</div>
          <div class="meta">${esc(a.created_at.replace('T', ' ').slice(0, 19))} UTC</div>
        </div>`
          )
          .join('')
      : '<div style="color:var(--ink-muted);font-size:13px;">No activity yet.</div>';

    $('#agent-directory').innerHTML = AGENTS_CATALOG.map(
      (ag) => `
      <div class="kpi-card" style="cursor:pointer;" data-jump="${ag.view}">
        <div style="font-weight:600;font-size:13.5px;margin-bottom:4px;color:var(--primary);">${esc(ag.name)}</div>
        <div style="font-size:12.5px;color:var(--ink-secondary);">${esc(ag.desc)}</div>
      </div>`
    ).join('');

    $$('[data-jump]').forEach((el) => el.addEventListener('click', () => switchView(el.dataset.jump)));
  }

  function appendChat(role, text) {
    const box = $('#chat-messages');
    const div = document.createElement('div');
    div.className = `bubble ${role}`;
    div.innerHTML = role === 'assistant' ? fmtRich(text) : esc(text);
    box.appendChild(div);
    box.scrollTop = box.scrollHeight;
  }

  async function sendChat(msg) {
    if (!msg.trim()) return;
    appendChat('user', msg);
    $('#chat-input').value = '';
    try {
      const res = await api('/api/assistant/chat', {
        method: 'POST',
        body: JSON.stringify({ message: msg }),
      });
      $('#copilot-engine-badge').textContent = res.engine.includes('Gemini') ? 'Gemini API Live' : 'Grounded Engine';
      appendChat('assistant', res.reply);
      await loadWorkspace(false);
    } catch (e) {
      toast(e.message);
    }
  }

  function renderResume(w) {
    const p = w.profile;
    $('#pref-role').value = p.current_role || '';
    $('#pref-sal-min').value = p.expected_salary_min_lpa ?? 12;
    $('#pref-sal-max').value = p.expected_salary_max_lpa ?? 16;
    $('#pref-locations').value = (p.preferred_locations || []).join(', ');
    $('#pref-notice').value = p.notice_period_days ?? 30;
    $('#resume-text').value = p.raw_resume_text || '';

    $('#ats-ring').style.setProperty('--pct', `${p.ats_score}%`);
    $('#ats-ring-value').textContent = p.ats_score;

    const a = state.lastResumeAnalysis;
    const bd = a
      ? a.score_breakdown
      : {
          skills_keywords: Math.min(30, (p.skills || []).length * 3),
          quantified_impact: 14,
          structure_sections: 30,
          contact_and_links: 7,
        };
    const rows = [
      ['Skills & keywords', bd.skills_keywords, 30],
      ['Quantified impact', bd.quantified_impact, 20],
      ['Section structure', bd.structure_sections, 30],
      ['Contact & proof links', bd.contact_and_links, 20],
    ];
    $('#ats-breakdown').innerHTML = rows
      .map(
        ([label, val, max]) => `
      <div style="margin-bottom:9px;font-size:12.5px;">
        <div style="display:flex;justify-content:space-between;">
          <span>${label}</span><strong class="mono">${val}/${max}</strong>
        </div>
        <div class="bar-track"><div class="bar-fill ${val / max < 0.6 ? 'amber' : ''}" style="width:${Math.round((val / max) * 100)}%"></div></div>
      </div>`
      )
      .join('');

    $('#role-variants').innerHTML = (p.role_variants || [])
      .map((v) => `<span class="tag tag-info">${esc(v)}</span>`)
      .join('');
    $('#extracted-skills').innerHTML = (p.skills || [])
      .map((s) => `<span class="skill-pill match">${esc(s)}</span>`)
      .join('');

    const imps = a?.improvements || [
      {
        priority: 'High',
        title: 'Add GitHub / portfolio & LinkedIn links',
        why: 'Hiring managers inspect real automation repos before shortlisting product-company SDETs.',
        action: 'Include a verified GitHub link with a Playwright/Pytest CI pipeline.',
      },
      {
        priority: 'Medium',
        title: 'Consider adding Docker & k6 evidence',
        why: 'Unlocks ₹15–18 LPA product-company SDET bands.',
        action: 'Only list tools after shipping a real project — never fabricate.',
      },
    ];
    $('#resume-improvements').innerHTML = imps
      .map(
        (im) => `
      <div style="padding:10px 0;border-bottom:1px solid var(--border);">
        <div style="display:flex;align-items:center;gap:8px;margin-bottom:3px;">
          <span class="tag ${im.priority === 'High' ? 'tag-danger' : 'tag-amber'}">${esc(im.priority)}</span>
          <strong>${esc(im.title)}</strong>
        </div>
        <div style="font-size:12.5px;color:var(--ink-secondary);">${esc(im.why)}</div>
        <div style="font-size:12.5px;margin-top:3px;"><em>Next step:</em> ${esc(im.action)}</div>
      </div>`
      )
      .join('');

    const qs = a?.ask_user_to_improve || [
      'What is your strongest measurable outcome from your latest project (% faster releases, bugs prevented)?',
      'Do you have a public GitHub or portfolio link we should verify and attach?',
      'Which target role matters most right now: QA Automation Engineer, SDET, or API QA?',
    ];
    $('#resume-questions').innerHTML = qs
      .map(
        (q, i) => `
      <div style="display:flex;gap:10px;padding:9px 0;border-bottom:1px solid var(--border);font-size:13px;">
        <span class="tag tag-primary">${i + 1}</span>
        <span>${esc(q)}</span>
      </div>`
      )
      .join('');
  }

  function renderJobs(w) {
    const stats = w.jobs_data.stats;
    $('#hunter-stats').innerHTML = `
      <span class="tag tag-info">${stats.raw_scanned} scanned</span>
      <span class="tag tag-primary">${stats.unique_roles} unique</span>
      <span class="tag">${stats.duplicates_removed} duplicate dropped</span>
      <span class="tag tag-danger">${stats.suspicious_flagged} suspicious flagged</span>
    `;

    const minScore = Number($('#filter-score').value || 0);
    const showSuspicious = $('#filter-suspicious').checked;
    $('#filter-score-val').textContent = `${minScore}%`;

    const filtered = w.jobs_data.jobs.filter(
      (j) => j.match_score >= minScore && (showSuspicious || !j.is_suspicious)
    );

    if (!filtered.length) {
      $('#jobs-list').innerHTML = '<div class="card" style="color:var(--ink-muted);">No jobs match your current filters.</div>';
      return;
    }

    $('#jobs-list').innerHTML = filtered
      .map((j) => {
        const scoreCls = j.is_suspicious ? 'low' : j.match_score < 78 ? 'mid' : '';
        const trustTag = j.is_suspicious
          ? `<span class="tag tag-danger">Blocked: Suspicious</span>`
          : j.integration_supported
          ? `<span class="tag tag-primary">Authorized Feed</span>`
          : `<span class="tag tag-amber">Manual Portal</span>`;
        const statusTag = j.application_status
          ? `<span class="tag tag-info">${esc(j.application_status)}${j.confirmation_id ? ' · ' + esc(j.confirmation_id) : ''}</span>`
          : '';
        const bd = j.match_breakdown;
        return `
      <article class="job-card ${j.is_suspicious ? 'suspicious' : ''}">
        <div class="job-top">
          <div>
            <div style="display:flex;gap:6px;flex-wrap:wrap;margin-bottom:6px;">
              ${trustTag}
              <span class="tag">${esc(j.company_type)}</span>
              ${statusTag}
            </div>
            <h3 class="job-title">${esc(j.title)}</h3>
            <div class="job-meta">${esc(j.company)} · ${esc(j.location)} · <strong>${esc(j.salary_label)}</strong> · ${j.posted_days_ago === 0 ? 'Posted today' : `${j.posted_days_ago}d ago`}</div>
          </div>
          <div class="score-pill">
            <div class="score-num ${scoreCls}">${j.match_score}%</div>
            <div style="font-size:11px;color:var(--ink-muted);">${esc(j.eligibility)}</div>
          </div>
        </div>

        <p style="font-size:13px;color:var(--ink-secondary);margin:10px 0 8px;">${esc(j.description)}</p>

        ${
          j.is_suspicious
            ? `<div style="padding:8px 11px;border-radius:8px;background:var(--danger-soft);color:var(--danger);font-size:12.5px;margin-bottom:8px;">
                <strong>Safety signals:</strong> ${esc(j.suspicious_signals.join(' · '))}
              </div>`
            : `
          <div class="breakdown-grid">
            <div>Skills <strong>${bd.skills}/45</strong><div class="bar-track"><div class="bar-fill" style="width:${Math.round((bd.skills / 45) * 100)}%"></div></div></div>
            <div>Exp <strong>${bd.experience}/20</strong><div class="bar-track"><div class="bar-fill" style="width:${Math.round((bd.experience / 20) * 100)}%"></div></div></div>
            <div>Salary <strong>${bd.salary}/15</strong><div class="bar-track"><div class="bar-fill" style="width:${Math.round((bd.salary / 15) * 100)}%"></div></div></div>
            <div>Location <strong>${bd.location}/10</strong><div class="bar-track"><div class="bar-fill" style="width:${Math.round((bd.location / 10) * 100)}%"></div></div></div>
            <div>Growth <strong>${bd.growth}/10</strong><div class="bar-track"><div class="bar-fill" style="width:${Math.round((bd.growth / 10) * 100)}%"></div></div></div>
          </div>`
        }

        <div class="skill-wrap">
          ${(j.matched_skills || []).map((s) => `<span class="skill-pill match">✓ ${esc(s)}</span>`).join('')}
          ${(j.missing_required_skills || []).map((s) => `<span class="skill-pill missing">Gap: ${esc(s)}</span>`).join('')}
        </div>

        <div class="job-actions">
          <span style="font-size:12px;color:var(--ink-muted);">Source: ${esc(j.source)}</span>
          <div style="display:flex;gap:8px;flex-wrap:wrap;">
            <button class="btn btn-sm" data-open-kit="${esc(j.id)}">Prepare / Review Kit</button>
            <button class="btn btn-sm ${j.is_suspicious ? 'btn-danger-outline' : 'btn-primary'}" data-quick-apply="${esc(j.id)}">
              ${j.confirmation_id ? 'Applied ✓' : j.is_suspicious ? 'Test Safety Block' : 'Apply / Queue'}
            </button>
          </div>
        </div>
      </article>`;
      })
      .join('');

    $$('[data-open-kit]').forEach((b) => b.addEventListener('click', () => openKitModal(b.dataset.openKit)));
    $$('[data-quick-apply]').forEach((b) => b.addEventListener('click', () => quickApply(b.dataset.quickApply)));
  }

  function renderApplyStudio(w) {
    const pol = w.policy;
    $('#policy-mode').value = pol.mode;
    $('#policy-daily-cap').value = pol.daily_cap;
    $('#policy-threshold').value = pol.min_match_score;
    $('#policy-threshold-val').textContent = `${pol.min_match_score}%`;
    $('#policy-excluded').value = (pol.excluded_companies || []).join(', ');
    $('#policy-block-scam').checked = Boolean(pol.block_suspicious_listings);
    $('#policy-hold-missing').checked = Boolean(pol.require_approval_for_missing_info);

    const queue = w.applications.filter((a) => ['Needs Approval', 'Draft Ready', 'Shortlisted', 'Blocked'].includes(a.status));
    $('#approval-queue').innerHTML = queue.length
      ? queue
          .map(
            (a) => `
      <div style="display:flex;justify-content:space-between;align-items:center;gap:12px;flex-wrap:wrap;padding:12px 0;border-bottom:1px solid var(--border);">
        <div>
          <div style="font-weight:600;">${esc(a.job_title)} · ${esc(a.company)} <span class="tag ${a.status === 'Blocked' ? 'tag-danger' : 'tag-amber'}">${esc(a.status)}</span></div>
          <div style="font-size:12.5px;color:var(--ink-secondary);margin-top:2px;">Match ${a.match_score}% · ${esc(a.salary_label)} · ${esc((a.missing_fields || []).length ? `${a.missing_fields.length} question(s) need your input` : 'Ready for review')}</div>
        </div>
        <button class="btn btn-sm btn-primary" data-open-kit="${esc(a.job_id)}">Review &amp; Approve</button>
      </div>`
          )
          .join('')
      : '<div style="color:var(--ink-muted);font-size:13px;">Queue is clear. Run a batch check or open any job to draft a tailored kit.</div>';

    $$('#approval-queue [data-open-kit]').forEach((b) =>
      b.addEventListener('click', () => openKitModal(b.dataset.openKit))
    );
  }

  function renderTracker(w) {
    $('#tracker-count').textContent = `${w.applications.length} application${w.applications.length === 1 ? '' : 's'}`;
    $('#tracker-tbody').innerHTML = w.applications.length
      ? w.applications
          .map(
            (a) => `
      <tr>
        <td><strong>${esc(a.job_title)}</strong><div style="font-size:12px;color:var(--ink-secondary);">${esc(a.company)} · ${esc(a.location)}</div></td>
        <td><strong>${a.match_score}%</strong></td>
        <td>${esc(a.salary_label)}</td>
        <td class="mono" style="font-size:12px;">${esc(a.confirmation_id || '—')}</td>
        <td>
          <select class="btn-sm" data-status-id="${esc(a.id)}" style="width:auto;padding:4px 8px;">
            ${STATUS_OPTIONS.map((st) => `<option value="${st}" ${a.status === st ? 'selected' : ''}>${st}</option>`).join('')}
          </select>
        </td>
        <td>
          <div style="display:flex;gap:5px;flex-wrap:wrap;">
            <button class="btn btn-sm" data-fu-id="${esc(a.id)}" data-fu-kind="post_apply">Follow-up</button>
            <button class="btn btn-sm" data-fu-id="${esc(a.id)}" data-fu-kind="interview_thanks">Thank-you</button>
          </div>
        </td>
      </tr>`
          )
          .join('')
      : '<tr><td colspan="6" style="color:var(--ink-muted);">No applications tracked yet.</td></tr>';

    $$('[data-status-id]').forEach((sel) =>
      sel.addEventListener('change', async () => {
        try {
          await api(`/api/applications/${sel.dataset.statusId}`, {
            method: 'PATCH',
            body: JSON.stringify({ status: sel.value }),
          });
          toast(`Status moved to ${sel.value}`);
          await loadWorkspace(false);
        } catch (e) {
          toast(e.message);
        }
      })
    );

    $$('[data-fu-id]').forEach((btn) =>
      btn.addEventListener('click', async () => {
        try {
          const item = await api('/api/followups/draft', {
            method: 'POST',
            body: JSON.stringify({ application_id: btn.dataset.fuId, kind: btn.dataset.fuKind }),
          });
          toast(`Drafted ${item.kind} for ${item.company}`);
          await loadWorkspace(false);
        } catch (e) {
          toast(e.message);
        }
      })
    );

    $('#followups-list').innerHTML = w.followups.length
      ? w.followups
          .map(
            (f) => `
      <div style="padding:12px 0;border-bottom:1px solid var(--border);">
        <div style="display:flex;justify-content:space-between;gap:8px;flex-wrap:wrap;">
          <strong>${esc(f.subject)}</strong>
          <span class="tag tag-info">Due ${esc(f.due_date)}</span>
        </div>
        <pre style="white-space:pre-wrap;font-family:inherit;font-size:13px;color:var(--ink-secondary);margin:8px 0 8px;">${esc(f.body)}</pre>
        <button class="btn btn-sm" data-copy-fu="${esc(f.body)}">Copy Message</button>
      </div>`
          )
          .join('')
      : '<div style="color:var(--ink-muted);font-size:13px;">Click Follow-up or Thank-you on any tracked application to let Agent 8 draft a tailored message.</div>';

    $$('[data-copy-fu]').forEach((btn) =>
      btn.addEventListener('click', async () => {
        try {
          await navigator.clipboard.writeText(btn.dataset.copyFu);
          toast('Follow-up copied to clipboard');
        } catch (_) {
          toast('Copy not available in this context');
        }
      })
    );
  }

  function renderInterviewSelect(w) {
    const sel = $('#iv-job');
    const prev = sel.value;
    sel.innerHTML = w.jobs_data.jobs
      .filter((j) => !j.is_suspicious)
      .map((j) => `<option value="${esc(j.id)}">${esc(j.title)} — ${esc(j.company)} (${j.match_score}%)</option>`)
      .join('');
    if (prev) sel.value = prev;
  }

  function renderIntelligence(w) {
    const intel = w.intelligence;
    const sb = intel.salary_benchmark;
    $('#intel-positioning').textContent = sb.positioning;

    const maxBar = Math.max(sb.market_top_quartile_lpa, sb.candidate_target_max, 20);
    const barRows = [
      ['Your target min', sb.candidate_target_min, ''],
      ['Your target max', sb.candidate_target_max, ''],
      ['Market median (demo)', sb.market_median_lpa, 'amber'],
      ['Top-quartile match (demo)', sb.market_top_quartile_lpa, ''],
    ];
    $('#salary-bars').innerHTML = barRows
      .map(
        ([label, val, cls]) => `
      <div style="margin-bottom:12px;font-size:13px;">
        <div style="display:flex;justify-content:space-between;">
          <span>${label}</span><strong>₹${val} LPA</strong>
        </div>
        <div class="bar-track" style="height:10px;"><div class="bar-fill ${cls}" style="width:${Math.round((val / maxBar) * 100)}%"></div></div>
      </div>`
      )
      .join('');

    $('#skill-gaps').innerHTML = intel.skill_gaps.length
      ? intel.skill_gaps
          .map(
            (g) => `
      <div style="margin-bottom:10px;font-size:13px;">
        <div style="display:flex;justify-content:space-between;gap:8px;">
          <span><strong>${esc(g.skill)}</strong> · <span style="color:var(--ink-muted);">${esc(g.salary_unlock_hint)}</span></span>
          <span class="tag">${g.demand_count} ${g.demand_count === 1 ? 'role' : 'roles'}</span>
        </div>
        <div class="bar-track"><div class="bar-fill amber" style="width:${Math.min(100, g.demand_count * 30)}%"></div></div>
      </div>`
          )
          .join('')
      : '<div style="color:var(--ink-muted);font-size:13px;">No major skill gaps detected across matched listings.</div>';

    $('#roadmap-8w').innerHTML = intel.roadmap_8_weeks
      .map(
        (r) => `
      <div class="kpi-card">
        <span class="tag tag-primary" style="margin-bottom:8px;">${esc(r.weeks)}</span>
        <div style="font-weight:600;margin-bottom:4px;">${esc(r.focus)}</div>
        <div style="font-size:12.5px;color:var(--ink-secondary);">${esc(r.outcome)}</div>
      </div>`
      )
      .join('');
  }

  async function openKitModal(jobId) {
    state.activeKitJobId = jobId;
    try {
      const res = await api('/api/applications/prepare', {
        method: 'POST',
        body: JSON.stringify({ job_id: jobId }),
      });
      const d = res.draft;
      $('#modal-title').textContent = `${d.job_title} — ${d.company}`;
      $('#modal-subtitle').textContent = `Prepared by Agent 4 using "${d.role_variant_used}" variant · Strictly truthful to verified facts`;

      const qaHtml = (d.qa || [])
        .map((q, idx) => {
          const needs = q.source === 'needs_candidate_input';
          return `
        <div class="field" style="padding:10px;border-radius:8px;background:${needs ? 'var(--amber-soft)' : 'var(--bg)'};border:1px solid var(--border);">
          <label>${esc(q.question)} <span class="tag ${needs ? 'tag-amber' : 'tag-primary'}">${needs ? 'Needs your truthful answer' : 'Verified profile'}</span></label>
          ${
            needs
              ? `<input type="text" data-manual-q="${esc(q.question)}" placeholder="Enter your verified answer..." />`
              : `<div style="font-size:13px;">${esc(q.answer)}</div>`
          }
        </div>`;
        })
        .join('');

      $('#modal-body').innerHTML = `
        <div class="field">
          <label>Tailored Resume Summary</label>
          <div style="padding:11px;border-radius:8px;background:var(--bg);border:1px solid var(--border);font-size:13px;">${esc(d.tailored_summary)}</div>
        </div>
        <div class="field">
          <label>Cover Letter Draft</label>
          <textarea rows="6" readonly>${esc(d.cover_letter)}</textarea>
        </div>
        <div class="field">
          <label>Application Questions &amp; Verification</label>
          ${qaHtml || '<div style="font-size:13px;color:var(--ink-muted);">No screening questions listed.</div>'}
        </div>
        <div style="display:flex;justify-content:flex-end;gap:8px;flex-wrap:wrap;margin-top:16px;">
          <button class="btn" id="btn-modal-cancel">Cancel</button>
          <button class="btn btn-primary" id="btn-modal-approve">Approve &amp; Submit (Simulated)</button>
        </div>`;

      $('#btn-modal-cancel').addEventListener('click', () => $('#kit-modal').classList.remove('open'));
      $('#btn-modal-approve').addEventListener('click', async () => {
        const manual_answers = {};
        $$('[data-manual-q]').forEach((inp) => {
          manual_answers[inp.dataset.manualQ] = inp.value;
        });
        try {
          const out = await api('/api/applications/apply', {
            method: 'POST',
            body: JSON.stringify({ job_id: jobId, approved_by_user: true, manual_answers }),
          });
          toast(out.outcome.reason);
          if (out.outcome.submitted || out.outcome.decision === 'blocked_suspicious') {
            $('#kit-modal').classList.remove('open');
          }
          await loadWorkspace(false);
        } catch (e) {
          toast(e.message);
        }
      });

      $('#kit-modal').classList.add('open');
      await loadWorkspace(false);
    } catch (e) {
      toast(e.message);
    }
  }

  async function quickApply(jobId) {
    try {
      const res = await api('/api/applications/apply', {
        method: 'POST',
        body: JSON.stringify({ job_id: jobId, approved_by_user: false }),
      });
      toast(res.outcome.reason);
      await loadWorkspace(false);
      if (res.outcome.decision === 'needs_missing_info' || res.outcome.decision === 'awaiting_approval') {
        openKitModal(jobId);
      }
    } catch (e) {
      toast(e.message);
    }
  }

  async function runBatchAutoApply() {
    try {
      const res = await api('/api/applications/auto-run', { method: 'POST' });
      const html = res.results
        .map(
          (r) => `
        <div style="padding:9px 0;border-bottom:1px solid var(--border);font-size:12.5px;">
          <div style="display:flex;justify-content:space-between;gap:8px;flex-wrap:wrap;">
            <strong>${esc(r.title)} · ${esc(r.company)} (${r.match_score}%)</strong>
            <span class="tag ${r.submitted ? 'tag-primary' : r.decision.includes('blocked') ? 'tag-danger' : 'tag-amber'}">${esc(r.decision)}</span>
          </div>
          <div style="color:var(--ink-secondary);margin-top:2px;">${esc(r.reason)}</div>
        </div>`
        )
        .join('');
      $('#batch-results').innerHTML = html || '<div style="color:var(--ink-muted);">All eligible roles are already active.</div>';
      switchView('apply');
      toast('Batch evaluation finished');
      await loadWorkspace(false);
    } catch (e) {
      toast(e.message);
    }
  }

  async function loadWorkspace(initChat = false) {
    const w = await api('/api/workspace');
    state.workspace = w;
    renderAll();
    if (initChat && !$('#chat-messages').children.length) {
      appendChat(
        'assistant',
        `Hi **${w.profile.full_name}** — I'm **JobMate AI**. I've analyzed your **${w.profile.current_role}** profile (ATS **${w.profile.ats_score}/100**), deduplicated listings, and blocked suspicious posts. Ask me how to improve your resume, pick the best roles, or negotiate a stronger ₹ LPA offer.`
      );
    }
  }

  function bindEvents() {
    $$('.nav-btn').forEach((btn) => btn.addEventListener('click', () => switchView(btn.dataset.view)));
    $('#btn-quick-resume').addEventListener('click', () => switchView('resume'));
    $('#btn-run-batch').addEventListener('click', runBatchAutoApply);
    $('#btn-run-batch-studio').addEventListener('click', runBatchAutoApply);
    $('#modal-close').addEventListener('click', () => $('#kit-modal').classList.remove('open'));
    $('#kit-modal').addEventListener('click', (e) => {
      if (e.target.id === 'kit-modal') $('#kit-modal').classList.remove('open');
    });

    $('#chat-form').addEventListener('submit', (e) => {
      e.preventDefault();
      sendChat($('#chat-input').value);
    });
    $$('.chip-btn').forEach((b) => b.addEventListener('click', () => sendChat(b.dataset.prompt)));

    $('#filter-score').addEventListener('input', () => renderJobs(state.workspace));
    $('#filter-suspicious').addEventListener('change', () => renderJobs(state.workspace));

    $('#policy-threshold').addEventListener('input', (e) => {
      $('#policy-threshold-val').textContent = `${e.target.value}%`;
    });

    $('#btn-save-policy').addEventListener('click', async () => {
      const payload = {
        mode: $('#policy-mode').value,
        min_match_score: Number($('#policy-threshold').value),
        daily_cap: Number($('#policy-daily-cap').value),
        excluded_companies: $('#policy-excluded').value
          .split(',')
          .map((s) => s.trim())
          .filter(Boolean),
        block_suspicious_listings: $('#policy-block-scam').checked,
        require_approval_for_missing_info: $('#policy-hold-missing').checked,
        strict_truthful_answers: true,
      };
      try {
        await api('/api/policy', { method: 'PUT', body: JSON.stringify(payload) });
        toast('Auto-apply guardrails saved');
        await loadWorkspace(false);
      } catch (e) {
        toast(e.message);
      }
    });

    $('#btn-analyze-resume').addEventListener('click', async () => {
      const payload = {
        resume_text: $('#resume-text').value,
        current_role: $('#pref-role').value.trim() || undefined,
        expected_salary_min_lpa: Number($('#pref-sal-min').value) || undefined,
        expected_salary_max_lpa: Number($('#pref-sal-max').value) || undefined,
        preferred_locations: $('#pref-locations').value
          .split(',')
          .map((s) => s.trim())
          .filter(Boolean),
        notice_period_days: Number($('#pref-notice').value),
      };
      try {
        const res = await api('/api/resume/analyze', { method: 'POST', body: JSON.stringify(payload) });
        state.lastResumeAnalysis = res;
        toast(`ATS ${res.ats_score}/100 · ${res.extracted_skills.length} skills extracted`);
        await loadWorkspace(false);
      } catch (e) {
        toast(e.message);
      }
    });

    $('#resume-file-input').addEventListener('change', async (e) => {
      const file = e.target.files?.[0];
      if (!file) return;
      const fd = new FormData();
      fd.append('file', file);
      try {
        const res = await api('/api/resume/upload', { method: 'POST', body: fd });
        state.lastResumeAnalysis = res;
        toast(`Parsed ${file.name} · ATS ${res.ats_score}/100`);
        await loadWorkspace(false);
      } catch (err) {
        toast(err.message);
      }
    });

    $('#btn-start-interview').addEventListener('click', async () => {
      try {
        const res = await api('/api/interview/start', {
          method: 'POST',
          body: JSON.stringify({
            job_id: $('#iv-job').value || null,
            track: $('#iv-track').value,
          }),
        });
        state.interviewSession = res;
        $('#interview-session').innerHTML = res.questions
          .map(
            (q, i) => `
          <div class="card">
            <div class="card-head">
              <div>
                <span class="tag tag-info" style="margin-bottom:6px;">Question ${i + 1} · ${esc(res.company_context)}</span>
                <h3 class="card-title">${esc(q.question)}</h3>
                <p class="card-sub"><strong>Hint:</strong> ${esc(q.hint)}</p>
              </div>
            </div>
            <div class="field">
              <textarea id="iv-ans-${i}" rows="3" placeholder="Draft your answer here (include context, tool choices, and metrics)..."></textarea>
            </div>
            <button class="btn btn-primary btn-sm" data-eval-idx="${i}">Evaluate Answer</button>
            <div id="iv-res-${i}" style="margin-top:12px;"></div>
          </div>`
          )
          .join('');

        $$('[data-eval-idx]').forEach((btn) =>
          btn.addEventListener('click', async () => {
            const idx = Number(btn.dataset.evalIdx);
            const q = res.questions[idx];
            const answer = $(`#iv-ans-${idx}`).value;
            if (!answer.trim()) return toast('Write a draft answer first');
            try {
              const ev = await api('/api/interview/evaluate', {
                method: 'POST',
                body: JSON.stringify({
                  question: q.question,
                  answer,
                  role: res.role,
                  expected_topics: q.expected_topics,
                }),
              });
              $(`#iv-res-${idx}`).innerHTML = `
                <div style="padding:12px;border-radius:9px;background:var(--bg);border:1px solid var(--border);font-size:13px;">
                  <div style="display:flex;align-items:center;gap:10px;margin-bottom:6px;">
                    <strong style="font-size:17px;color:var(--primary);">${ev.score}/100</strong>
                    <span class="tag ${ev.score >= 82 ? 'tag-primary' : 'tag-amber'}">${esc(ev.verdict)}</span>
                  </div>
                  <div><strong>Strengths:</strong> ${esc(ev.strengths.join(' '))}</div>
                  <div style="margin-top:4px;"><strong>To improve:</strong> ${esc(ev.improvements.join(' '))}</div>
                  <div style="margin-top:4px;color:var(--ink-secondary);"><strong>Structure tip:</strong> ${esc(ev.upgraded_outline)}</div>
                </div>`;
              await loadWorkspace(false);
            } catch (err) {
              toast(err.message);
            }
          })
        );
        await loadWorkspace(false);
      } catch (e) {
        toast(e.message);
      }
    });
  }

  bindEvents();
  loadWorkspace(true).catch((err) => {
    toast('Failed to load workspace: ' + err.message);
  });
})();
