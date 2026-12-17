# Onyx → Ruby (silver) → Diamond (gold) → Metric View → Dashboard + Genie: step-by-step

**Audience:** report developers · **Duration:** about 3 hours · **Compute:** serverless notebooks and jobs + a serverless SQL warehouse · **Architecture:** [`docs/architecture.png`](docs/architecture.png)

Every step is one **SQL notebook**. Run it top to bottom; where a step happens in the UI (the ETL job, descriptions,
dashboard, Genie), the notebook tells you what to click and gives you the SQL or text to paste.

![Architecture](docs/architecture.png)

| Step | Notebook | What you do | Time |
|---|---|---|---|
| 00 | `00_Setup` | Check for the `onyx` schema; create the two source tables with synthetic data; create your schema | 10 min |
| 01 | `01_Explore_Sources` | Select the top 100 rows from each source table | 10 min |
| 02 | `02_Ruby_Silver_ETL` | Union the tables, apply data quality rules (no nulls, known status), load **ruby** (silver); create the **ETL job** | 35 min |
| 03 | `03_Diamond_Gold` | Build three KPI-driven **diamond** (gold) tables | 20 min |
| 04 | `04_Metric_View` | Create the certified metric view `policy_metrics`, query it with `MEASURE()` | 20 min |
| 05 | `05_Table_Descriptions` | Add table and column descriptions in Catalog Explorer (UI), then the same in SQL | 15 min |
| 06 | `06_AIBI_Dashboard` | Build and publish the *Policy Overview* dashboard | 40 min |
| 07 | `07_Genie_Agent` | Create the Genie agent, ask questions, check the answers | 25 min |
| 08 | `08_Cleanup` | Drop your schema | 5 min |

**Every notebook starts the same way:** attach to **Serverless**, run the first cell, and type the same three widget
values: `catalog`, `source_schema` (`onyx`) and `target_schema` (your own, e.g. `policy_tables_jane`).

---

## Before the day (admins)

**Account admin**
1. Attach the workspace to a Unity Catalog metastore.
2. Turn on **partner-powered AI features** at account and workspace level (Genie needs them), and **cross-Geo processing** if the workspace's Geo requires it.

**Workspace admin**
3. Make sure **serverless notebooks and jobs** are available, and a **serverless (or pro) SQL warehouse** with `CAN USE` for attendees.
4. Give report developers the **Databricks SQL** entitlement (SQL Editor, dashboards, Genie authoring).
5. **Unity Catalog:** `USE CATALOG` and `CREATE SCHEMA` on the workshop catalog, or pre-create the `onyx` schema and one schema per attendee.
6. **Optional:** `ASSIGN` on the `system.certification_status` governed tag, so attendees can certify the metric view.
7. Make this repo available in your Git provider. Attendees clone it as a **Git folder** (**Settings → Linked accounts** for Git credentials).

**Dry run (facilitator):** open `facilitator/Run_All`, set `catalog`, `source_schema`, `target_schema` and `warehouse_id`,
and **Run all**. About 5 minutes later you have the source tables, the ETL job (run once), ruby, the three diamond tables,
the metric view, a published dashboard and a Genie agent.

---

## 00 · Setup
`SELECT … FROM information_schema.schemata` shows whether `onyx` exists. `CREATE SCHEMA IF NOT EXISTS` and
`CREATE TABLE IF NOT EXISTS … AS SELECT … FROM range(…)` create the schema and about 3,000 annuity and 5,000 life
policies, without touching tables that already exist. The data has different column names, inconsistent status
spellings, and a few rows with missing values on purpose.

## 01 · Explore the sources
`SELECT * … LIMIT 100` on each table. Spot the differences ruby has to resolve: `policy_number` / `policy_no`,
`contract_status` / `policy_status`, `single_premium` / `annual_premium`, and status values such as `Active`, `ACTIVE`,
`In Force`, `INFORCE`.

## 02 · Ruby (silver): union, data quality, ETL job
1. **Union** both tables into `policy_staging` with `UNION ALL`, renaming columns and standardising status (`CASE`).
2. **Data quality:** count the rows that break each rule: `policy_number` null, `issue_date` null, premium null or ≤ 0, status `Unknown`.
3. **Load ruby:** `CREATE OR REPLACE TABLE policy_ruby AS SELECT … WHERE <the four rules>`. Check: 8,000 staged rows → about 7,950 in ruby, and zero rows breaking a rule.
4. **Create the ETL job (UI):** **Jobs & Pipelines → Create → Job**, task `ruby_silver` (this notebook) → task `diamond_gold` (`03_Diamond_Gold`), job parameters `catalog`, `source_schema`, `target_schema`, **Run now**, then add a daily schedule.

## 03 · Diamond (gold): KPI tables
| Table | Business question | Grain |
|---|---|---|
| `diamond_policy_kpis` | Policies, in force, premium | product line × status |
| `diamond_monthly_issuance` | Policies issued per month | month × product line |
| `diamond_channel_mix` | Premium by distribution channel, and share | product line × channel |

The last cell checks that gold adds up to silver.

## 04 · Certified metric view
`CREATE OR REPLACE VIEW policy_metrics WITH METRICS LANGUAGE YAML` on **ruby** (row-level, so rates re-aggregate
correctly): dimensions product line, status, channel, issue year and month; measures total and in-force policies,
in-force rate, total, in-force and average premium. Query with `MEASURE()`, compare with the gold KPI table, and certify
with `ALTER VIEW … SET TAGS ('system.certification_status' = 'certified')`.

## 05 · Table descriptions
In **Catalog Explorer**, use **AI generate** for the table description and the column comments of `policy_ruby` and
the three diamond tables, then edit and save. The notebook then sets the workshop wording with `COMMENT ON TABLE` and
`ALTER TABLE … ALTER COLUMN … COMMENT`, and lists everything from `information_schema`.

## 06 · AI/BI dashboard
Four datasets (the three gold tables and the metric view; the notebook prints the SQL), four counters, a monthly trend,
bars by status, product line and channel, the certified table, and a product-line filter. **Publish** and **Share**. The
notebook's last query confirms the counters and the metric view agree. Answer key: `dashboards/policy_overview.lvdash.json`.

## 07 · Genie agent
**Genie → New** with the metric view and the three gold tables, the text instructions, two example SQL queries and
three sample questions (all printed by the notebook, and in `genie/instructions.md`). Ask the questions, click **Show
code**, and compare with the notebook's check queries and the dashboard.

## 08 · Clean up
Delete your job, dashboard and Genie agent in the UI, then run the notebook to drop your schema. Onyx isn't touched.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| *TABLE_OR_VIEW_NOT_FOUND* | Check the three widgets. They're per notebook: type the same values at the top of each one. |
| Ruby has far fewer rows than expected | Look at Step 2's rule counts; a status value may be missing from the `CASE`, so it became `Unknown`. |
| The ETL job fails on a task | Open the failed task: the notebook output shows the cell and the error. Check the job parameters match your widgets. |
| `MEASURE` errors such as *cannot resolve* | Wrap every measure in `MEASURE(<name>)`. Dimensions are not wrapped. |
| Dashboard viewers see *Permission denied* | Embed credentials is off, so viewers need `SELECT` on the gold tables and the metric view. |
| Genie won't open | Partner-powered AI features are off (account admin). |
| `SET TAGS ('system.certification_status' …)` is denied | You need `ASSIGN` on that tag. Skip it, or ask an admin. |
