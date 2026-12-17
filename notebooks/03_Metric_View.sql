-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 3 · The certified metric view (25 min)
-- MAGIC
-- MAGIC **Goal:** define the policy KPIs **once** in Unity Catalog, as the metric view `policy_metrics` on the diamond table,
-- MAGIC so the dashboard (Module 4), Genie (Module 5) and ad-hoc SQL all return the same numbers.
-- MAGIC
-- MAGIC | Step | Time | What you do |
-- MAGIC |---|---|---|
-- MAGIC | 1 | 5 min | Why a metric view: see how a ratio drifts when every report computes it |
-- MAGIC | 2 | 8 min | Create `policy_metrics` |
-- MAGIC | 3 | 4 min | Query it with `MEASURE()`, grouped any way you like |
-- MAGIC | 4 | 5 min | Extend it: add a filtered measure and a new dimension |
-- MAGIC | 5 | 3 min | Certify it |
-- MAGIC
-- MAGIC **Prerequisite:** Modules 1 and 2 are done. Type the same four widget values.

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
-- MAGIC ## Step 1 · Why a metric view: the drifting ratio
-- MAGIC Ask two report developers for the overall **in-force rate**. One averages the per-product-line rates from their
-- MAGIC chart; the other divides in-force policies by all policies. Run the cell and compare:

-- COMMAND ----------

WITH by_line AS (
  SELECT product_line, AVG(CASE WHEN policy_status = 'In force' THEN 1.0 ELSE 0.0 END) AS rate
  FROM policy_diamond
  GROUP BY product_line
)
SELECT ROUND(100 * (SELECT AVG(rate) FROM by_line), 2)                                 AS avg_of_line_rates_pct,
       ROUND(100 * AVG(CASE WHEN policy_status = 'In force' THEN 1.0 ELSE 0.0 END), 2)  AS true_rate_pct
FROM policy_diamond;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The two numbers differ because the product lines have different sizes. Both "computed the in-force rate", and
-- MAGIC one of them is wrong. A **metric view** stores the definition in Unity Catalog and re-aggregates it correctly for
-- MAGIC **whatever** grouping you query, so nobody has to re-derive it.
-- MAGIC
-- MAGIC | Part | What it is | In `policy_metrics` |
-- MAGIC |---|---|---|
-- MAGIC | `source` | The table the metrics are computed from | `policy_diamond` |
-- MAGIC | `fields` (dimensions) | What you group and filter by | `product_line`, `policy_status`, `issue_year`, `issue_month` |
-- MAGIC | `measures` | Aggregations, read with `MEASURE(<name>)` | `total_policies`, `in_force_policies`, `in_force_rate`, `total_premium`, `avg_premium` |
-- MAGIC | `display_name`, `synonyms`, `comment` | Business metadata that dashboards and Genie use | "LOB", "persistency", "written premium", … |

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Create `policy_metrics`
-- MAGIC Run the next cell. The YAML between the `$$` markers is the whole definition.
-- MAGIC
-- MAGIC **Prefer the UI?** In **Catalog**, open `policy_diamond` → **Create → Metric view**, name it `policy_metrics`, and
-- MAGIC paste the same YAML into the editor. Both create the same object.

-- COMMAND ----------

CREATE OR REPLACE VIEW policy_metrics
WITH METRICS LANGUAGE YAML
COMMENT 'Certified policy KPIs: policy counts, in-force rate and premium by product line, status and issue period.'
AS $$
version: 1.1
source: policy_diamond
fields:
  - name: product_line
    expr: product_line
    display_name: Product Line
    synonyms: [line of business, LOB, product]
  - name: policy_status
    expr: policy_status
    display_name: Policy Status
    synonyms: [status]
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
  - name: avg_premium
    expr: AVG(premium_amount)
    display_name: Average Premium
    synonyms: [average premium, premium per policy]
$$;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 3 · Query it with `MEASURE()`
-- MAGIC Every measure is wrapped in `MEASURE()`; dimensions are not. Change the `GROUP BY` to `issue_year` or
-- MAGIC `policy_status`: the rate is recomputed correctly each time.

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
-- MAGIC With **no** `GROUP BY` you get the overall figure. It matches `true_rate_pct` from Step 1, not the average of
-- MAGIC the line rates:

-- COMMAND ----------

SELECT ROUND(100 * MEASURE(in_force_rate), 2) AS in_force_pct FROM policy_metrics;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 4 · Extend it: a filtered measure and a new dimension
-- MAGIC The business asks for **in-force premium** (premium on active policies only) and a **quarterly** view. The next
-- MAGIC cell is the same definition with two additions, marked `# new`. Existing measures keep their names, so nothing
-- MAGIC built on the view breaks, and the new ones are available everywhere at once.

-- COMMAND ----------

CREATE OR REPLACE VIEW policy_metrics
WITH METRICS LANGUAGE YAML
COMMENT 'Certified policy KPIs: policy counts, in-force rate and premium by product line, status and issue period.'
AS $$
version: 1.1
source: policy_diamond
fields:
  - name: product_line
    expr: product_line
    display_name: Product Line
    synonyms: [line of business, LOB, product]
  - name: policy_status
    expr: policy_status
    display_name: Policy Status
    synonyms: [status]
  - name: issue_year
    expr: YEAR(issue_date)
    display_name: Issue Year
    synonyms: [year]
  - name: issue_month
    expr: DATE_TRUNC('MONTH', issue_date)
    display_name: Issue Month
    synonyms: [month, period]
  - name: issue_quarter                      # new
    expr: DATE_TRUNC('QUARTER', issue_date)
    display_name: Issue Quarter
    synonyms: [quarter, qtr]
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
  - name: avg_premium
    expr: AVG(premium_amount)
    display_name: Average Premium
    synonyms: [average premium, premium per policy]
  - name: in_force_premium                   # new
    expr: SUM(premium_amount) FILTER (WHERE policy_status = 'In force')
    display_name: In-force Premium
    comment: Premium on policies that are still in force, USD.
    synonyms: [active premium, in force premium, premium in force]
$$;

-- COMMAND ----------

SELECT issue_quarter,
       MEASURE(total_policies)           AS total_policies,
       ROUND(MEASURE(in_force_premium))  AS in_force_premium,
       ROUND(MEASURE(total_premium))     AS total_premium
FROM policy_metrics
WHERE issue_quarter >= add_months(current_date(), -36)
GROUP BY ALL
ORDER BY issue_quarter;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 5 · Certify it
-- MAGIC Tag the metric view as certified. In **Catalog** it then shows a **Certified** badge, so report developers and
-- MAGIC Genie users know which definitions to trust. This needs `ASSIGN` on the `system.certification_status` governed
-- MAGIC tag; if you get a permission error, skip this step.
-- MAGIC
-- MAGIC In the UI: `policy_metrics` → **Overview** → **Add tags** → `system.certification_status` = `certified`. Or run:

-- COMMAND ----------

ALTER VIEW policy_metrics SET TAGS ('system.certification_status' = 'certified');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ **Module 3 done.** One certified set of measures sits on the diamond table, with business names and synonyms.
-- MAGIC Next: `04_AIBI_Dashboard`, which uses `policy_metrics` directly.
