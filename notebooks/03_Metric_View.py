# Databricks notebook source
# MAGIC %md
# MAGIC # Module 3 · The certified metric view (25 min)
# MAGIC
# MAGIC **Goal:** define the policy KPIs **once** in Unity Catalog, as the metric view `policy_metrics` on the diamond table,
# MAGIC so the dashboard (Module 4), Genie (Module 5) and ad-hoc SQL all return the same numbers.
# MAGIC
# MAGIC | Step | Time | What you do |
# MAGIC |---|---|---|
# MAGIC | 1 | 5 min | Why a metric view: see how a ratio drifts when every report computes it |
# MAGIC | 2 | 8 min | Create `policy_metrics` in Catalog Explorer (YAML editor) |
# MAGIC | 3 | 4 min | Query it with `MEASURE()`, grouped any way you like |
# MAGIC | 4 | 5 min | Extend it: add a filtered measure and a new dimension |
# MAGIC | 5 | 3 min | Certify it and find it in Catalog Explorer |
# MAGIC
# MAGIC **Prerequisite:** Modules 1 and 2 are done (the pipeline has run and `policy_diamond` exists). Use the same widget
# MAGIC values as before.

# COMMAND ----------

# MAGIC %run ./_config

# COMMAND ----------

assert spark.catalog.tableExists(diamond.replace("`", "")), f"{diamond} not found. Run Module 1 first."
print(f"Source table: {diamond}\nMetric view:  {metrics}")

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 1 · Why a metric view: the drifting ratio
# MAGIC Ask two report developers for the overall **in-force rate**. One averages the per-product-line rates from their
# MAGIC chart; the other divides in-force policies by all policies. Run the cell and compare:

# COMMAND ----------

display(spark.sql(f"""
  WITH by_line AS (
    SELECT product_line, AVG(CASE WHEN policy_status = 'In force' THEN 1.0 ELSE 0.0 END) AS rate
    FROM {diamond} GROUP BY product_line)
  SELECT ROUND(100 * (SELECT AVG(rate) FROM by_line), 2)                                   AS avg_of_line_rates_pct,
         ROUND(100 * AVG(CASE WHEN policy_status = 'In force' THEN 1.0 ELSE 0.0 END), 2)    AS true_rate_pct
  FROM {diamond}"""))

# COMMAND ----------

# MAGIC %md
# MAGIC The two numbers differ because the product lines have different sizes. Both report developers "computed the
# MAGIC in-force rate", and one of them is wrong. A **metric view** stores the definition (`AVG(...)` over the rows) in Unity
# MAGIC Catalog and re-aggregates it correctly for **whatever** grouping you query, so nobody has to re-derive it.
# MAGIC
# MAGIC | Part | What it is | In `policy_metrics` |
# MAGIC |---|---|---|
# MAGIC | `source` | The table (or query) the metrics are computed from | `policy_diamond` |
# MAGIC | `fields` (dimensions) | What you group and filter by | `product_line`, `policy_status`, `issue_year`, `issue_month` |
# MAGIC | `measures` | Aggregations, evaluated with `MEASURE(<name>)` | `total_policies`, `in_force_policies`, `in_force_rate`, `total_premium`, `avg_premium` |
# MAGIC | `display_name`, `synonyms`, `comment` | Business metadata that dashboards and Genie use | "LOB", "persistency", "written premium", … |

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 2 · Create `policy_metrics` in Catalog Explorer (UI)
# MAGIC 1. Open **Catalog**, go to your target schema → `policy_diamond`.
# MAGIC 2. Click **Create → Metric view**. Name it `policy_metrics` and keep your target catalog and schema.
# MAGIC 3. The **YAML editor** opens with a starter definition. Replace it with the YAML printed by the next cell
# MAGIC    (everything between the `$$` markers).
# MAGIC 4. Click **Save**. The **Overview** tab now lists the dimensions and measures with their display names.
# MAGIC
# MAGIC Prefer SQL? The same statement is in `sql/03_metric_view.sql` for the SQL Editor. Behind or stuck? Run the
# MAGIC **catch-up cell** below it, which creates the view for you.

# COMMAND ----------

BASE_FIELDS = """\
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
"""

BASE_MEASURES = """\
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
"""

def metric_view_yaml(extra_fields: str = "", extra_measures: str = "") -> str:
    return (f"version: 1.1\nsource: {target_catalog}.{target_schema}.policy_diamond\n"
            f"fields:\n{BASE_FIELDS}{extra_fields}measures:\n{BASE_MEASURES}{extra_measures}")

def create_metric_view(yaml_text: str):
    spark.sql(f"""
CREATE OR REPLACE VIEW {metrics}
WITH METRICS LANGUAGE YAML
COMMENT 'Certified policy KPIs: policy counts, in-force rate and premium by product line, status and issue period.'
AS $$
{yaml_text}$$""")

print("Paste this into the YAML editor:\n")
print(metric_view_yaml())

# COMMAND ----------

# Catch-up: creates the metric view exactly as Step 2 does in the UI
create_metric_view(metric_view_yaml())
print(f"✅ Created {metrics}")

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 3 · Query it with `MEASURE()`
# MAGIC Every measure is wrapped in `MEASURE()`; dimensions are not. Open the **SQL Editor** and try the query below, or run
# MAGIC the cell. Then change the `GROUP BY` to `issue_year` or `policy_status`: the rate is recomputed correctly each time.

# COMMAND ----------

display(spark.sql(f"""
  SELECT product_line,
         MEASURE(total_policies)                 AS total_policies,
         MEASURE(in_force_policies)              AS in_force_policies,
         ROUND(100 * MEASURE(in_force_rate), 1)  AS in_force_pct,
         ROUND(MEASURE(total_premium))           AS total_premium
  FROM {metrics}
  GROUP BY ALL
  ORDER BY product_line"""))

# COMMAND ----------

# MAGIC %md
# MAGIC With **no** `GROUP BY` you get the overall figure. It matches `true_rate_pct` from Step 1, not the average of the
# MAGIC line rates:

# COMMAND ----------

display(spark.sql(f"SELECT ROUND(100 * MEASURE(in_force_rate), 2) AS in_force_pct FROM {metrics}"))

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 4 · Extend it: a filtered measure and a new dimension
# MAGIC The business asks for **in-force premium** (premium on active policies only) and a **quarterly** view.
# MAGIC 1. In Catalog Explorer, open `policy_metrics` → **Edit** (YAML editor).
# MAGIC 2. Add the dimension under `fields:` and the measure under `measures:`, using the YAML printed below.
# MAGIC 3. **Save**. Nothing downstream changes: existing measures keep their names, so the dashboard and Genie keep working,
# MAGIC    and the new ones are immediately available to both.

# COMMAND ----------

EXTRA_FIELDS = """\
  - name: issue_quarter
    expr: DATE_TRUNC('QUARTER', issue_date)
    display_name: Issue Quarter
    synonyms: [quarter, qtr]
"""

EXTRA_MEASURES = """\
  - name: in_force_premium
    expr: SUM(premium_amount) FILTER (WHERE policy_status = 'In force')
    display_name: In-force Premium
    comment: Premium on policies that are still in force, USD.
    synonyms: [active premium, in force premium, premium in force]
"""

print("Add under fields:\n" + EXTRA_FIELDS + "\nAdd under measures:\n" + EXTRA_MEASURES)

# COMMAND ----------

# Catch-up: recreates the metric view with the two additions
create_metric_view(metric_view_yaml(EXTRA_FIELDS, EXTRA_MEASURES))
display(spark.sql(f"""
  SELECT issue_quarter,
         MEASURE(total_policies)            AS total_policies,
         ROUND(MEASURE(in_force_premium))   AS in_force_premium,
         ROUND(MEASURE(total_premium))      AS total_premium
  FROM {metrics}
  WHERE issue_quarter >= add_months(current_date(), -36)
  GROUP BY ALL
  ORDER BY issue_quarter"""))

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 5 · Certify it
# MAGIC Tag the metric view as certified, then find it in **Catalog**: it now shows a **Certified** badge, so report
# MAGIC developers and Genie users know which definitions to trust. This needs `ASSIGN` on the `system.certification_status`
# MAGIC governed tag. If you don't have it, skip this step.
# MAGIC
# MAGIC In the UI: `policy_metrics` → **Overview** → **Add tags** → `system.certification_status` = `certified`.

# COMMAND ----------

try:
    spark.sql(f"ALTER VIEW {metrics} SET TAGS ('system.certification_status' = 'certified')")
    print("✅ Tagged as certified")
except Exception as e:
    print("Skipped: needs ASSIGN on system.certification_status →", str(e).splitlines()[0][:150])

# COMMAND ----------

# MAGIC %md
# MAGIC ✅ **Module 3 done.** One certified set of measures now sits on the diamond table, with business names and synonyms.
# MAGIC Next: `04_AIBI_Dashboard`, which uses `policy_metrics` directly.
