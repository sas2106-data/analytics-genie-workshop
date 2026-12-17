-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 4 · Build the AI/BI dashboard (50 min)
-- MAGIC
-- MAGIC **Goal:** a published, shareable *Policy Overview* dashboard on the diamond table and the certified metric view.
-- MAGIC
-- MAGIC | Step | Time | What you do |
-- MAGIC |---|---|---|
-- MAGIC | 1 | 5 min | Create the dashboard and add two datasets |
-- MAGIC | 2 | 25 min | Build the visuals |
-- MAGIC | 3 | 5 min | Add filters |
-- MAGIC | 4 | 7 min | Parameter exercise |
-- MAGIC | 5 | 5 min | Publish and share |
-- MAGIC | 6 | 3 min | Check: the counters match the certified metric view |
-- MAGIC
-- MAGIC Most of this module happens in the **dashboard editor**. This notebook gives you the SQL to paste, and a check at
-- MAGIC the end. **Prerequisite:** Modules 1–3 are done. Type the same four widget values.

-- COMMAND ----------

CREATE WIDGET TEXT source_catalog DEFAULT 'main';
CREATE WIDGET TEXT source_schema  DEFAULT 'onyx';
CREATE WIDGET TEXT target_catalog DEFAULT 'main';
CREATE WIDGET TEXT target_schema  DEFAULT 'policy_tables';

-- COMMAND ----------

USE CATALOG IDENTIFIER(:target_catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Create the dashboard and add two datasets
-- MAGIC 1. Open **Dashboards → Create dashboard**. Name it *Policy Overview (your name)*.
-- MAGIC 2. Open the **Data** tab → **Create from SQL**. Run the next cell and copy the **Policies** query from its output
-- MAGIC    (it already has your catalog and schema in it). Name the dataset **Policies (diamond)**.
-- MAGIC 3. **Create from SQL** again and paste the **Certified metrics** query. Name it **Certified metrics**.

-- COMMAND ----------

SELECT 'Policies (diamond)' AS dataset,
       'SELECT policy_number, product_line, policy_status, issue_date,\n'
    || '       CAST(date_trunc(\'month\', issue_date) AS DATE) AS issue_month,\n'
    || '       CASE WHEN policy_status = \'In force\' THEN 1 ELSE 0 END AS is_in_force,\n'
    || '       premium_amount\n'
    || 'FROM ' || current_catalog() || '.' || current_schema() || '.policy_diamond' AS sql_to_paste
UNION ALL
SELECT 'Certified metrics',
       'SELECT product_line, policy_status,\n'
    || '       MEASURE(total_policies) AS total_policies, MEASURE(in_force_policies) AS in_force_policies,\n'
    || '       MEASURE(in_force_rate) AS in_force_rate, MEASURE(total_premium) AS total_premium,\n'
    || '       MEASURE(avg_premium) AS avg_premium\n'
    || 'FROM ' || current_catalog() || '.' || current_schema() || '.policy_metrics\n'
    || 'GROUP BY ALL';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC A preview of what the **Policies** dataset returns:

-- COMMAND ----------

SELECT policy_number, product_line, policy_status, issue_date,
       CAST(date_trunc('month', issue_date) AS DATE) AS issue_month,
       CASE WHEN policy_status = 'In force' THEN 1 ELSE 0 END AS is_in_force,
       premium_amount
FROM policy_diamond
LIMIT 5;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Build the visuals
-- MAGIC On the **Canvas**, click **Add a visualization** for each row. Pick the dataset, the type, then the fields.
-- MAGIC
-- MAGIC | Visual | Dataset | Fields |
-- MAGIC |---|---|---|
-- MAGIC | Counter: Total policies | Policies | `COUNT(policy_number)` |
-- MAGIC | Counter: In-force policies | Policies | `SUM(is_in_force)` |
-- MAGIC | Counter: In-force rate | Policies | `AVG(is_in_force)`, format **Percent** |
-- MAGIC | Counter: Total premium | Policies | `SUM(premium_amount)`, format **Currency** |
-- MAGIC | Line: policies issued per month | Policies | X `issue_month`, Y `COUNT(policy_number)`, colour `product_line` |
-- MAGIC | Bar: policies by status | Policies | `policy_status` × `COUNT(policy_number)` |
-- MAGIC | Bar: total premium | Policies | `product_line` × `SUM(premium_amount)` |
-- MAGIC | Bar: average premium | Policies | `product_line` × `AVG(premium_amount)` |
-- MAGIC | Table: certified metrics | Certified metrics | all columns |
-- MAGIC
-- MAGIC Tip: type what you want in the **Ask Assistant** box on a widget (for example "monthly policies by product line")
-- MAGIC and let it pick the fields.
-- MAGIC
-- MAGIC ## Step 3 · Add filters
-- MAGIC Add two **Multiple values** filters, `product_line` and `policy_status`. In each filter's **Fields**, connect it to
-- MAGIC **both** datasets, so the counters, the charts and the certified table all respond.
-- MAGIC
-- MAGIC ## Step 4 · Parameter exercise
-- MAGIC 1. In **Data**, clone *Policies (diamond)* and add `WHERE issue_date >= :from_date` at the end.
-- MAGIC 2. Set the parameter type to **Date**, default one year ago.
-- MAGIC 3. On the canvas, add a **Date picker** filter connected to the `from_date` parameter.
-- MAGIC 4. Point the line chart at the cloned dataset and change the date.
-- MAGIC
-- MAGIC ## Step 5 · Publish and share
-- MAGIC 1. Click **Publish**. Turn **Embed credentials** *off*, so viewers query with **their own** permissions (Module 6).
-- MAGIC 2. Click **Share** and give your group **Can run**.
-- MAGIC 3. Copy the link.
-- MAGIC
-- MAGIC **Fell behind?** The finished dashboard is in this Git folder: open `dashboards/policy_overview.lvdash.json`. It opens
-- MAGIC as a dashboard; in **Data**, set each dataset's catalog and schema to yours, then **Publish**. (Facilitators can also
-- MAGIC build it with `facilitator/Build_Dashboard`.)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 6 · Check: same numbers, one definition
-- MAGIC With no filters set, the dashboard's **counters** (computed from the diamond table) must match the **certified
-- MAGIC table** (computed by the metric view). This query does the same comparison; the two rows must be identical:

-- COMMAND ----------

SELECT 'diamond (counters)' AS computed_from,
       count(*) AS total_policies,
       sum(CASE WHEN policy_status = 'In force' THEN 1 ELSE 0 END) AS in_force_policies,
       sum(premium_amount) AS total_premium
FROM policy_diamond
UNION ALL
SELECT 'metric view (certified table)', MEASURE(total_policies), MEASURE(in_force_policies), MEASURE(total_premium)
FROM policy_metrics;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ **Module 4 done.** Next: `05_Genie_Agent`.
