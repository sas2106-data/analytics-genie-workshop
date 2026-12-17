# Onyx → Ruby → Diamond → Metric View → Dashboard + Genie: hands-on SQL workshop

A hands-on workshop for **report developers**, written entirely in **SQL**. Starting from two policy tables in the
`onyx` schema, you clean and combine them into a **silver** table (ruby) with an **ETL job**, build **gold** KPI tables
(diamond), define the KPIs once in a **certified metric view**, describe everything in Unity Catalog, and then report on
it with an **AI/BI dashboard** and a **Genie agent** that return the same numbers.

![Architecture](docs/architecture.png)

## The steps

| Step | Notebook | What you do |
|---|---|---|
| 00 | `notebooks/00_Setup` | Check for the `onyx` schema; create the source tables with synthetic data |
| 01 | `notebooks/01_Explore_Sources` | Select the top 100 rows from each table |
| 02 | `notebooks/02_Ruby_Silver_ETL` | Union the tables, apply simple data quality rules, load **ruby** (silver); create the **ETL job** |
| 03 | `notebooks/03_Diamond_Gold` | Build 3 KPI-driven **diamond** (gold) tables |
| 04 | `notebooks/04_Metric_View` | Create and certify the metric view `policy_metrics` |
| 05 | `notebooks/05_Table_Descriptions` | Add table and column descriptions (UI, then SQL) |
| 06 | `notebooks/06_AIBI_Dashboard` | Build and publish the *Policy Overview* dashboard |
| 07 | `notebooks/07_Genie_Agent` | Create the Genie agent and check its answers |
| 08 | `notebooks/08_Cleanup` | Drop your schema |

`WORKSHOP_STEPS.md` has the timings, admin prerequisites and troubleshooting.

## Quick start

1. In the workspace, create a **Git folder** from this repo.
2. Open `notebooks/00_Setup`, attach it to **Serverless** compute, and run the first cell. Three widgets appear:
   `catalog`, `source_schema` (`onyx`) and `target_schema` (your own, e.g. `policy_tables_jane`).
3. Run the notebooks in order, typing the **same three values** at the top of each one.

## What else is here

| Path | What it is |
|---|---|
| `dashboards/policy_overview.lvdash.json` | The finished dashboard (answer key) |
| `genie/instructions.md` | Genie instructions, example SQL and sample questions |
| `facilitator/Run_All` | Facilitator dry run: every notebook in order, plus the ETL job, dashboard and Genie agent |
| `facilitator/Build_ETL_Job`, `Build_Dashboard`, `Build_Genie_Agent` | Build one of the UI steps for someone who fell behind (Python, facilitator only) |
| `docs/architecture.svg` / `.png` | The architecture and what must be enabled |

## What must be enabled

| Who | What |
|---|---|
| Account admin | Unity Catalog metastore · **partner-powered AI features** (Genie) · cross-Geo processing if your Geo requires it |
| Workspace admin | Serverless notebooks and jobs · a serverless (or pro) SQL warehouse with `CAN USE` · **Databricks SQL** entitlement for report developers · `USE CATALOG` and `CREATE SCHEMA` on the workshop catalog (or pre-created schemas) · Git folders · optionally `ASSIGN` on `system.certification_status` |
| Not needed | Pipelines, Databricks Apps or a separate BI tool |
