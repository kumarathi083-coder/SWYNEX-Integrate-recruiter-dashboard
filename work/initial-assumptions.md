# Initial Work File & Assumptions (Task 03 — Integrate Recruiter Dashboard)

> **Project:** Simulated Recruitment Portal — Integrate Recruiter Dashboard (Curriculum V2 / Task 03)  
> **Source Inputs:** `data/original/practice-data.csv`, `data/original/data-dictionary.csv`, `data/baseline/task02-working-output.json`

## 1. Input Inventory & Preceding Task Baseline
- **Original Supplied Practice Data:** 24 synthetic records (`APPLICATION-0001`..`APPLICATION-0024`), 5 fields (`application_id`, `role`, `status`, `submitted_date`, `reviewer_role`).
- **Preceding Task Output (Task 02 Baseline):** `data/baseline/task02-working-output.json` carries forward the 24 practice records plus 1 labeled synthetic record (`SYNTH-0001`) created and transitioned during Task 02 API validation, including `submitted_date_is_iso`, `validation_warning`, and `status_history`.

## 2. Recorded Assumptions & Dashboard Design Decisions
1. **Synthetic Data Only:** No real candidate PII, credentials, or external accounts are used.
2. **Preserve Original Inputs Unmodified:** All dashboard status updates and review notes operate in memory on the server and never mutate `data/original/*`.
3. **No Silent Replacement:** Placeholder `submitted_date` values (`Submitted Date 1`..`5`) from `practice-data.csv` remain verbatim with a `Non-ISO` warning badge. Missing/empty filter inputs or missing required review fields return explicit `400 Bad Request` errors rather than fabricating defaults.
4. **Status Filters & Recruiter Review Screen:**
   - Status filter chips: `all`, `pending`, `open`, `closed` plus `reviewer_role` (`recruiter`, `viewer`), `role` (`requester`, `agent`, `owner`), and ID search.
   - Selecting any row opens the **Recruiter Review Screen** displaying all 5 input fields, ISO date audit status, full `status_history`, and role-gated transition controls (`pending -> open`, `open -> pending`, `open -> closed`, `pending -> closed`, `closed -> open`).
5. **RBAC Guardrails:**
   - `viewer` is read-only (`403 Forbidden` on review actions).
   - `closed -> pending` is globally prohibited (`403 Forbidden`).
   - `open -> pending` (hold) and `closed -> open` (owner reopen) require a non-empty audit `reason` (`400 Bad Request` if omitted).
