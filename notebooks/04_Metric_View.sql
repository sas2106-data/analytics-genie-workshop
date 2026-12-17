-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 04 · The certified metric view
-- MAGIC
-- MAGIC **Goal:** define the policy KPIs **once**, in Unity Catalog, as the metric view `policy_metrics`. The dashboard,
-- MAGIC Genie and ad-hoc SQL then all use the same definitions.
-- MAGIC
-- MAGIC **Why on ruby, not on the gold tables?** A rate such as the in-force rate can't be added up from pre-aggregated
-- MAGIC rows. The metric view reads the row-level silver table and computes each measure correctly for **whatever** grouping
-- MAGIC you ask for.
-- MAGIC
-- MAGIC Attach to **Serverless**, run the first cell, and type the same three widget values.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Create `policy_metrics`
-- MAGIC The YAML between the `$$` markers is the whole definition: the **source** table, the **dimensions** you group by,
-- MAGIC and the **measures**. Display names and synonyms help the dashboard and Genie understand business language.
-- MAGIC
-- MAGIC **Prefer the UI?** In **Catalog**, open `policy_ruby` → **Create → Metric view**, name it `policy_metrics`, and
-- MAGIC paste the same YAML.

-- COMMAND ----------

CREATE OR REPLACE VIEW policy_metrics
WITH METRICS LANGUAGE YAML
COMMENT 'Certified policy KPIs: policy counts, in-force rate and premium by product line, status, channel and issue period.'
AS $$
version: 1.1
source: policy_ruby
fields:
  - name: product_line
    expr: product_line
    display_name: Product Line
    synonyms: [line of business, LOB, product]
  - name: policy_status
    expr: policy_status
    display_name: Policy Status
    synonyms: [status]
  - name: distribution_channel
    expr: distribution_channel
    display_name: Distribution Channel
    synonyms: [channel, sales channel]
  - name: issue_year
    expr: YEAR(issue_date)
    display_name: Issue Year
    synonyms: [year]
  - name: issue_month
    expr: DATE_TRUNC('MONTH', issue_date)
    display_name: Issue Month
    synonyms: [month, period]
measures:
  - name: total_policies
    expr: COUNT(1)
    display_name: Total Policies
    synonyms: [policies, policy count, number of policies, contracts]
  - name: in_force_policies
    expr: SUM(CASE WHEN policy_status = 'In force' THEN 1 ELSE 0 END)
    display_name: In-force Policies
    comment: Policies with status In force (active).
    synonyms: [in force, active policies, inforce]
  - name: in_force_rate
    expr: AVG(CASE WHEN policy_status = 'In force' THEN 1.0 ELSE 0.0 END)
    display_name: In-force Rate
    comment: Share of policies that are still in force.
    synonyms: [persistency, retention rate]
  - name: total_premium
    expr: SUM(premium_amount)
    display_name: Total Premium
    comment: Annuity single premium plus life annualised premium, USD.
    synonyms: [premium, written premium, sales]
  - name: in_force_premium
    expr: SUM(premium_amount) FILTER (WHERE policy_status = 'In force')
    display_name: In-force Premium
    comment: Premium on policies that are still in force, USD.
    synonyms: [active premium, premium in force]
  - name: avg_premium
    expr: AVG(premium_amount)
    display_name: Average Premium
    synonyms: [average premium, premium per policy]
$$;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Query it with `MEASURE()`
-- MAGIC Wrap every measure in `MEASURE()`; dimensions are not wrapped. Change the `GROUP BY` to `distribution_channel` or
-- MAGIC `issue_year`: the rate is recomputed correctly each time.

-- COMMAND ----------

SELECT product_line,
       MEASURE(total_policies)                 AS total_policies,
       MEASURE(in_force_policies)              AS in_force_policies,
       ROUND(100 * MEASURE(in_force_rate), 1)  AS in_force_pct,
       ROUND(MEASURE(total_premium))           AS total_premium
FROM policy_metrics
GROUP BY ALL
ORDER BY product_line;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The metric view and the gold KPI table must agree:

-- COMMAND ----------

SELECT 'metric view'         AS source, MEASURE(total_policies) AS total_policies, MEASURE(in_force_policies) AS in_force_policies
FROM policy_metrics
UNION ALL
SELECT 'diamond_policy_kpis', sum(total_policies), sum(in_force_policies) FROM diamond_policy_kpis;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 3 · Certify it
-- MAGIC Tag the metric view as certified, so everyone knows which definitions to trust. In **Catalog** it then shows a
-- MAGIC **Certified** badge. This needs `ASSIGN` on the `system.certification_status` tag; if you get a permission error,
-- MAGIC skip it.

-- COMMAND ----------

ALTER VIEW policy_metrics SET TAGS ('system.certification_status' = 'certified');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ Next: `05_Table_Descriptions`.
