-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 6 · Governance, sharing & access control (20 min)
-- MAGIC
-- MAGIC **Goal:** viewers get the **diamond layer only**. Ruby and the sources stay with the people who build the tables,
-- MAGIC and one dashboard and one Genie Agent can show different rows to different people.
-- MAGIC
-- MAGIC | Step | Time | What you do |
-- MAGIC |---|---|---|
-- MAGIC | 1 | 5 min | Grant data access on diamond and the metric view only |
-- MAGIC | 2 | 3 min | Share the dashboard and the Genie Agent |
-- MAGIC | 3 | 4 min | Embedded credentials: whose permissions apply |
-- MAGIC | 4 | 8 min | Demo: different rows per viewer with a row filter |
-- MAGIC
-- MAGIC **Prerequisite:** Modules 1–5 are done. Unity Catalog grants need an **account-level** group (for example one synced
-- MAGIC from Entra ID). Type it into the fifth widget, **group_name**.

-- COMMAND ----------

CREATE WIDGET TEXT source_catalog DEFAULT 'main';
CREATE WIDGET TEXT source_schema  DEFAULT 'onyx';
CREATE WIDGET TEXT target_catalog DEFAULT 'main';
CREATE WIDGET TEXT target_schema  DEFAULT 'policy_tables';
CREATE WIDGET TEXT group_name     DEFAULT 'workshop-users';

-- COMMAND ----------

USE CATALOG IDENTIFIER(:target_catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Grant data access: diamond and the metric view only
-- MAGIC | Layer | Who sees it |
-- MAGIC |---|---|
-- MAGIC | Sources, `policy_ruby` | Table builders only |
-- MAGIC | `policy_diamond`, `policy_metrics` | Report developers and business users |
-- MAGIC
-- MAGIC In the UI: **Catalog → `policy_diamond` → Permissions → Grant → `SELECT`**, and the same on `policy_metrics`.
-- MAGIC Or run the next cell. `EXECUTE IMMEDIATE` runs a statement built from text, so the group name can come from
-- MAGIC the widget.

-- COMMAND ----------

EXECUTE IMMEDIATE 'GRANT USE CATALOG ON CATALOG `' || :target_catalog || '` TO `' || :group_name || '`';
EXECUTE IMMEDIATE 'GRANT USE SCHEMA ON SCHEMA `' || :target_catalog || '`.`' || :target_schema || '` TO `' || :group_name || '`';
EXECUTE IMMEDIATE 'GRANT SELECT ON TABLE policy_diamond TO `' || :group_name || '`';
EXECUTE IMMEDIATE 'GRANT SELECT ON TABLE policy_metrics TO `' || :group_name || '`';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Check who can see what. The group appears on diamond and the metric view, **not** on ruby:

-- COMMAND ----------

SHOW GRANTS ON TABLE policy_ruby;

-- COMMAND ----------

SHOW GRANTS ON TABLE policy_diamond;

-- COMMAND ----------

SHOW GRANTS ON TABLE policy_metrics;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Share the dashboard and the Genie Agent (UI)
-- MAGIC | Object | Permission | Where |
-- MAGIC |---|---|---|
-- MAGIC | Dashboard | **Can run** | Dashboard → **Share** |
-- MAGIC | Genie Agent | **Can run** | Genie Agent → **Share** |
-- MAGIC
-- MAGIC ## Step 3 · Embedded credentials: whose permissions apply
-- MAGIC | Setting | Viewers query as… | Use when |
-- MAGIC |---|---|---|
-- MAGIC | Dashboard, **embed credentials off** (what you published) | **themselves**: their own grants and row filters apply | Data differs by viewer |
-- MAGIC | Dashboard, embed credentials on | the publisher: everyone sees what the publisher sees | Same view for everyone, viewers have no table access |
-- MAGIC | Genie Agent | compute runs on the author's warehouse; **data access is always the viewer's** | Always |
-- MAGIC
-- MAGIC That's why Step 1 matters: with embedding off, a viewer without `SELECT` on diamond gets *Permission denied*.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 4 · Demo: one dashboard, different rows per viewer
-- MAGIC **4a.** Create a filter function: members of the group see only **Life** policies; everyone else sees everything.

-- COMMAND ----------

EXECUTE IMMEDIATE "CREATE OR REPLACE FUNCTION product_filter(pl STRING) "
               || "RETURN NOT is_account_group_member('" || :group_name || "') OR pl = 'Life'";

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **4b.** Attach it to diamond. Because diamond is a table, it's one statement:

-- COMMAND ----------

ALTER TABLE policy_diamond SET ROW FILTER product_filter ON (product_line);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **4c.** Count what you can see. If you're in the group, you now see only Life. Have a group member open the
-- MAGIC **dashboard** and **Genie**: they see only Life policies too. Nothing in the dashboard or the Genie Agent changed.

-- COMMAND ----------

SELECT product_line, count(*) AS rows_you_can_see
FROM policy_diamond
GROUP BY ALL
ORDER BY product_line;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **4d. Undo** the demo, so everyone sees every row again:

-- COMMAND ----------

ALTER TABLE policy_diamond DROP ROW FILTER;

SELECT product_line, count(*) AS rows_you_can_see
FROM policy_diamond
GROUP BY ALL
ORDER BY product_line;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ **Workshop done:** two sources, two layers, one governed table, two surfaces, one set of numbers.
-- MAGIC Run `07_Cleanup` when you're finished.
