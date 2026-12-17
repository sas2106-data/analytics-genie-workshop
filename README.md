# Two Tables → Ruby → Diamond → Certified Metrics → Dashboard + Genie: hands-on workshop

A 3.5-hour, hands-on workshop for **report developers**, written entirely in **SQL**. You start with two related tables
that are already sourced (schema `onyx`), build a **layered** reporting table from them with plain SQL, and then spend
most of the day on what happens **after** you have a table you like: certify and document it, report on it, open it up
to plain-language questions, and control who sees what.

The steps:
- **① Layered architecture:** `annuity_policy` and `life_policy` are **unioned** into the **ruby** table, then pared
  down to **5 columns** in the **diamond** table. Both are ordinary Delta tables built with `CREATE TABLE` + `INSERT`.
- **② After the table:** documentation, lineage and data quality (checks and `CHECK` constraints).
- **③ Certified metric view:** the policy KPIs defined once in Unity Catalog (`policy_metrics`), queried with `MEASURE()`.
- **④ AI/BI dashboard** with filters and a shareable link.
- **⑤ Genie Agent** with instructions and sample questions.
- **⑥ Governance, sharing and access control**, including a row filter on the diamond table.

![Architecture](docs/architecture.png)

## What's here

| Path | What it is |
|---|---|
| `notebooks/00_Setup` … `06_Governance` | **One SQL notebook per module**: numbered steps, the SQL to run, and the UI steps for the dashboard and Genie |
| `notebooks/07_Cleanup` | Drop your schema at the end |
| `sql/01_explore_sources.sql`, `sql/03_metric_view.sql` | The same SQL for the SQL Editor |
| `dashboards/policy_overview.lvdash.json` | The finished *Policy Overview* dashboard (answer key) |
| `genie/instructions.md` | Genie instructions, example SQL and sample questions |
| `facilitator/Run_All` | Facilitator dry run: every SQL notebook in order, plus the dashboard and the Genie Agent |
| `facilitator/Build_Dashboard`, `facilitator/Build_Genie_Agent` | Build the dashboard or Genie Agent for someone who fell behind (Python, facilitator only) |
| `WORKSHOP_STEPS.md` | **Step-by-step guide**: admin prerequisites, timings, what each module covers, troubleshooting |
| `docs/architecture.svg` / `.png` | The architecture, plus what must be enabled |

## Agenda (3.5 hours)

| Time | Module |
|---|---|
| 0:00–0:05 | Welcome and objectives |
| 0:05–0:15 | **Overview of Databricks**: Unity Catalog, Delta tables, metric views, Databricks SQL, AI/BI dashboards, Genie |
| 0:15–0:45 | **1 · Layered architecture**: a 5-minute look at the sources, then build the ruby and diamond tables in SQL; constraints, row counts, schedule |
| 0:45–1:05 | **2 · After the table**: data quality, lineage and column docs in Catalog Explorer |
| 1:05–1:30 | **3 · Certified metric view**: why ratios drift; create `policy_metrics` in the YAML editor; query with `MEASURE()`; add a filtered measure and a dimension; certify it |
| 1:30–1:40 | Break |
| 1:40–2:30 | **4 · AI/BI dashboard**: datasets, KPI / trend / breakdown visuals, filters and a parameter; publish and share |
| 2:30–3:00 | **5 · Genie Agent**: instructions, sample questions, example SQL; business-style questions; Monitor |
| 3:00–3:10 | Break |
| 3:10–3:30 | **6 · Governance, sharing and access control**: diamond-only grants, dashboard and Genie `CAN RUN`, embedded credentials, row-filter demo |

## What must be enabled

| Who | What |
|---|---|
| Account admin | Unity Catalog metastore · **partner-powered AI features** (Genie needs them) · cross-Geo processing if your Geo requires it · an **account-level** Entra ID group for attendees and viewers |
| Workspace admin | Serverless notebooks · serverless (or pro) SQL warehouse with `CAN USE` for the group · **Databricks SQL** entitlement for report developers; consumer access for viewers · UC `USE CATALOG` / `USE SCHEMA` / `SELECT` on the `onyx` source tables, plus `CREATE SCHEMA` (or a schema per attendee) in the target catalog · Git folders · optionally `ASSIGN` on `system.certification_status` |
| Not needed | Pipelines, Databricks Apps or a separate BI tool |

## Quick start

1. In the workspace, create a **Git folder** from this repo.
2. Open `notebooks/00_Setup`, attach it to **Serverless** compute, and run the first cell. Four widgets appear:
   - `source_catalog`, `source_schema`: where `annuity_policy` and `life_policy` are (schema **`onyx`**);
   - `target_catalog`, `target_schema`: where ruby and diamond are written (e.g. `policy_tables_<you>`).

   Type the **same values at the top of every notebook**. No source tables yet? `00_Setup` has an optional cell that
   creates synthetic ones.
3. Work through the notebooks in order:

   | Notebook | Module |
   |---|---|
   | `00_Setup` | Check the sources, create your schema |
   | `01_Ruby_and_Diamond` | Look at the sources, build the ruby and diamond tables, schedule the refresh |
   | `02_After_the_Table` | Documentation, lineage, data quality |
   | `03_Metric_View` | Create, query, extend and certify the metric view `policy_metrics` |
   | `04_AIBI_Dashboard` | Build, publish and share the *Policy Overview* dashboard |
   | `05_Genie_Agent` | Create the Genie Agent, ask questions, check the answers |
   | `06_Governance` | Diamond-only grants, sharing, embedded credentials, row-filter demo |
   | `07_Cleanup` | Drop your schema |

**Facilitator dry run:** open `facilitator/Run_All`, set the same widgets plus `warehouse_id` and `group_name`, and
**Run all**. About 5 minutes later you have the ruby and diamond tables, the metric view, a published dashboard, a Genie
Agent and the grants.
