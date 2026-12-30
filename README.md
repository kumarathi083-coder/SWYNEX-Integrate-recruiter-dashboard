# SWYNEX — Integrate Recruiter Dashboard (Task 03)

> **Curriculum V2 / Task 03 — Full Stack Development Internship**  
> Simulated recruitment portal dashboard featuring **status filters**, **role/reviewer filtering**, **ID search**, and a **recruiter review screen** built on top of the preceding Task 02 API baseline.  
> *All records and identifiers in this repository are fictional/synthetic practice inputs.*

---

## 1. Repository Structure & Deliverables

| Path | Purpose |
| :--- | :--- |
| [data/original/practice-data.csv](data/original/practice-data.csv) | Untouched original practice dataset (24 synthetic records, 5 fields) |
| [data/original/data-dictionary.csv](data/original/data-dictionary.csv) | Original field definitions and expected units |
| [data/original/mock-input.json](data/original/mock-input.json) | Untouched original JSON representation |
| [data/original/validation-template.csv](data/original/validation-template.csv) | Original validation test template (`T01`–`T03`) |
| [data/baseline/task02-working-output.json](data/baseline/task02-working-output.json) | Preceding Task 02 working output (24 practice + `SYNTH-0001`, 25 total) |
| [data/synthetic/synthetic-dashboard-cases.json](data/synthetic/synthetic-dashboard-cases.json) | Clearly labeled `[SYNTHETIC]` filter & review test cases |
| [work/initial-assumptions.md](work/initial-assumptions.md) | Pre-build assumptions and dashboard design decisions |
| [web/index.html](web/index.html) | Recruiter Dashboard UI (status filters, queue table, review screen, toast alerts, light/dark mode) |
| [scripts/dashboard-core.ps1](scripts/dashboard-core.ps1) | In-memory store, filter validation, RBAC transition engine |
| [scripts/serve-dashboard.ps1](scripts/serve-dashboard.ps1) | Localhost HTTP server (`http://localhost:8082/`) |
| [scripts/test-dashboard.ps1](scripts/test-dashboard.ps1) | Automated validation suite (`T01`–`T05`) |
| [output/working-output.json](output/working-output.json) | Post-test working output snapshot (JSON) |
| [output/working-output.csv](output/working-output.csv) | Post-test working output snapshot (CSV) |
| [validation/validation-results.csv](validation/validation-results.csv) | Recorded test results (`T01`–`T05`) |
| [validation/test-evidence.log](validation/test-evidence.log) | Timestamped execution evidence log |

---

## 2. Original-to-Output Workflow

```mermaid
flowchart LR
    A["Original Inputs\n(data/original/practice-data.csv,\ndata-dictionary.csv)"] --> B["Preceding Task 02 Output\n(data/baseline/task02-working-output.json)"]
    B --> C["Dashboard Backend & Filter Engine\n(scripts/dashboard-core.ps1)"]
    C --> D["Recruiter Dashboard UI\n(web/index.html)\nStatus Filters + Review Screen"]
    S["Synthetic Test Cases\n(data/synthetic/*)"] --> E["Validation Runner\n(scripts/test-dashboard.ps1)"]
    C --> E
    E --> F["Outputs & Evidence\n(output/working-output.*,\nvalidation/validation-results.csv)"]
```

---

## 3. Setup & Run Locally

### Run Automated Validation (`T01`–`T05`)
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\test-dashboard.ps1
```

### Start the Recruiter Dashboard Server
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\serve-dashboard.ps1 -Port 8082
```
Open `http://localhost:8082/`.

---

## 4. Validation Evidence (`T01`–`T05`)

All 5 validation tests passed (**5 / 5 PASS**). Full logs are in [validation/validation-results.csv](validation/validation-results.csv) and [validation/test-evidence.log](validation/test-evidence.log).

| Test ID | Test Case | Expected Result | Observed Result | Status |
| :--- | :--- | :--- | :--- | :--- |
| `T01` | Normal input (status filters) | All status filters (`pending`/`open`/`closed`) return HTTP 200 and sum equals total (25). | `total=25; pending=10, open=11, closed=4 (sum=25).` | **PASS** |
| `T02` | Missing or empty input | Unmatched search returns 0 records (HTTP 200); missing review status returns HTTP 400. | `search count=0 (HTTP=200); missing status HTTP=400 ('Missing or invalid status ''.').` | **PASS** |
| `T03` | Constraint violation (invalid filter) | Invalid status filter (`archived`) rejected with HTTP 400. | `HTTP=400 ('Invalid status filter 'archived': must be pending, open, or closed.').` | **PASS** |
| `T04` | Recruiter review screen RBAC | `recruiter` review `pending->open` returns 200; `viewer` review returns 403. | `recruiter HTTP=200 ('Status updated: pending -> open'); viewer HTTP=403 ('Forbidden: viewer role is read-only.').` | **PASS** |
| `T05` | Prohibited transition & hold reason guard | `closed->pending` denied (403); hold `open->pending` without reason denied (400). | `closed->pending HTTP=403; hold no-reason HTTP=400 ('Audit reason is required for open -> pending.').` | **PASS** |

---

## 5. Assumptions & Limitations
- **Assumptions:** Builds directly from Task 02 baseline (`25` synthetic records); `submitted_date` placeholders preserved verbatim with `Non-ISO` badges.
- **Limitations:** In-memory store resets on server restart; targets Windows PowerShell 5.1+ (cross-platform requires `pwsh`).
