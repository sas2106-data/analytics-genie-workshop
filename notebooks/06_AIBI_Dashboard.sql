-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 06 · Build the AI/BI dashboard
-- MAGIC
-- MAGIC **Goal:** a published *Policy Overview* dashboard on the gold tables and the certified metric view.
-- MAGIC
-- MAGIC Most of this happens in the **dashboard editor**. This notebook gives you the SQL for each dataset, with your
-- MAGIC catalog and schema already filled in, and a check at the end. Attach to **Serverless**, run the first cell, and type
-- MAGIC the same three widget values.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Create the dashboard and four datasets
-- MAGIC 1. Open **Dashboards → Create dashboard**. Name it *Policy Overview (your name)*.
-- MAGIC 2. Open the **Data** tab. For each row of the next cell's output, click **Create from SQL**, paste `sql_to_paste`,
-- MAGIC    and rename the dataset to the `dataset` name.

-- COMMAND ----------

SELECT 'KPIs' AS dataset,
       'SELECT * FROM ' || :catalog || '.' || :target_schema || '.diamond_policy_kpis' AS sql_to_paste
UNION ALL
SELECT 'Monthly issuance', 'SELECT * FROM ' || :catalog || '.' || :target_schema || '.diamond_monthly_issuance'
UNION ALL
SELECT 'Channel mix', 'SELECT * FROM ' || :catalog || '.' || :target_schema || '.diamond_channel_mix'
UNION ALL
SELECT 'Certified metrics',
       'SELECT product_line, policy_status, MEASURE(total_policies) AS total_policies, '
    || 'MEASURE(in_force_policies) AS in_force_policies, MEASURE(in_force_rate) AS in_force_rate, '
    || 'MEASURE(total_premium) AS total_premium FROM ' || :catalog || '.' || :target_schema || '.policy_metrics GROUP BY ALL';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Build the visuals
-- MAGIC On the **Canvas**, click **Add a visualization** for each row. Pick the dataset, the type, then the fields.
-- MAGIC
-- MAGIC | Visual | Dataset | Fields |
-- MAGIC |---|---|---|
-- MAGIC | Counter: Total policies | KPIs | `SUM(total_policies)` |
-- MAGIC | Counter: In-force policies | KPIs | `SUM(in_force_policies)` |
-- MAGIC | Counter: In-force rate | KPIs | custom: `SUM(in_force_policies) / SUM(total_policies)`, format **Percent** |
-- MAGIC | Counter: Total premium | KPIs | `SUM(total_premium)`, format **Currency** |
-- MAGIC | Line: policies issued per month | Monthly issuance | X `issue_month`, Y `SUM(policies_issued)`, colour `product_line` |
-- MAGIC | Bar: policies by status | KPIs | `policy_status` × `SUM(total_policies)` |
-- MAGIC | Bar: premium by product line | KPIs | `product_line` × `SUM(total_premium)` |
-- MAGIC | Bar: premium by channel | Channel mix | `distribution_channel` × `SUM(total_premium)`, colour `product_line` |
-- MAGIC | Table: certified metrics | Certified metrics | all columns |
-- MAGIC
-- MAGIC Tip: type what you want in the **Ask Assistant** box on a widget, for example "monthly policies by product line".
-- MAGIC
-- MAGIC ## Step 3 · Add a filter
-- MAGIC Add a **Multiple values** filter on `product_line` and connect it to **all four** datasets.
-- MAGIC
-- MAGIC ## Step 4 · Publish and share
-- MAGIC Click **Publish**, then **Share** with your group as **Can run**, and copy the link.
-- MAGIC
-- MAGIC **Fell behind?** The finished dashboard is in this Git folder: open `dashboards/policy_overview.lvdash.json`, set each
-- MAGIC dataset's catalog and schema in **Data**, and publish. (Facilitators: `facilitator/Build_Dashboard`.)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Check · The dashboard's counters match the metric view
-- MAGIC With no filter set, the counters (from the KPI table) and the certified table (from the metric view) must show
-- MAGIC the same totals. This query does the same comparison:

-- COMMAND ----------

SELECT 'gold KPI table (counters)' AS computed_from,
       sum(total_policies) AS total_policies, sum(in_force_policies) AS in_force_policies,
       round(sum(in_force_policies) / sum(total_policies), 4) AS in_force_rate, sum(total_premium) AS total_premium
FROM diamond_policy_kpis
UNION ALL
SELECT 'metric view (certified table)', MEASURE(total_policies), MEASURE(in_force_policies),
       round(MEASURE(in_force_rate), 4), MEASURE(total_premium)
FROM policy_metrics;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ Next: `07_Genie_Agent`.
