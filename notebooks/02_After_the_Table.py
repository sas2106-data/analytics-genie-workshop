# Databricks notebook source
# MAGIC %md
# MAGIC # Module 2 · What happens after you've built a table you like (20 min)
# MAGIC
# MAGIC **Goal:** make `policy_diamond` something others can find, trust and reuse, **before** anyone builds a report on it.
# MAGIC
# MAGIC | Step | Time | What you do |
# MAGIC |---|---|---|
# MAGIC | 1 | 8 min | Documentation: table and column comments, AI-generated descriptions |
# MAGIC | 2 | 7 min | Lineage: source → ruby → diamond |
# MAGIC | 3 | 5 min | Data quality: what the pipeline's expectations caught |
# MAGIC
# MAGIC **Prerequisite:** Module 1 is done (the pipeline has run). Use the same widget values as before.

# COMMAND ----------

# MAGIC %run ./_config

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 1 · Documentation (UI + code)
# MAGIC 1. Open **Catalog** in the left sidebar, then go to your target schema → `policy_diamond`.
# MAGIC 2. **Overview tab:** the table and column comments came from the pipeline SQL, so nobody had to type them twice.
# MAGIC 3. On `policy_ruby`, click **AI generate** next to a description to see a suggested comment. Accept or edit it.
# MAGIC 4. **Details tab:** owner, the pipeline that maintains the table, last refresh.
# MAGIC
# MAGIC The same comments are queryable:

# COMMAND ----------

display(spark.sql(f"""
  SELECT table_name, column_name, data_type, comment
  FROM `{target_catalog}`.information_schema.columns
  WHERE table_schema = '{target_schema}' AND table_name = 'policy_diamond'
  ORDER BY ordinal_position"""))

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 2 · Lineage (UI)
# MAGIC On `policy_diamond`, open the **Lineage** tab → **See lineage graph**:
# MAGIC - upstream: `policy_ruby` ← `annuity_policy`, `life_policy`;
# MAGIC - click a column, such as `premium_amount`, to see **column-level** lineage back to `single_premium` and `annual_premium`;
# MAGIC - after Modules 4 and 5, the dashboard and Genie Agent show up **downstream** too.
# MAGIC
# MAGIC Lineage is also in system tables (it can take a few minutes to appear):

# COMMAND ----------

try:
    display(spark.sql(f"""
      SELECT DISTINCT source_table_full_name, target_table_full_name
      FROM system.access.table_lineage
      WHERE target_table_catalog = '{target_catalog}' AND target_table_schema = '{target_schema}'
        AND source_table_full_name IS NOT NULL
      ORDER BY target_table_full_name"""))
except Exception as e:
    print("system.access.table_lineage isn't available to you; use the Lineage tab instead.", str(e).splitlines()[0][:120])

# COMMAND ----------

# MAGIC %md
# MAGIC ## Step 3 · Data quality (UI + code)
# MAGIC In the pipeline, click `policy_ruby` → **Data quality**. Each expectation shows rows passed and failed.
# MAGIC The same numbers come from the pipeline's event log:

# COMMAND ----------

pipeline_id = find_pipeline_id()
assert pipeline_id, f"Pipeline '{pipeline_name}' not found. Run Module 1 first."
display(spark.sql(f"""
  WITH latest AS (SELECT max_by(origin.update_id, timestamp) AS update_id
                  FROM event_log('{pipeline_id}') WHERE event_type = 'flow_progress')
  SELECT element_at(split(origin.flow_name, '[.]'), -1) AS table_name, e.name AS expectation, e.passed_records, e.failed_records
  FROM event_log('{pipeline_id}')
  LATERAL VIEW explode(from_json(details:flow_progress:data_quality:expectations,
                       'array<struct<name:string,dataset:string,passed_records:bigint,failed_records:bigint>>')) x AS e
  WHERE event_type = 'flow_progress' AND details:flow_progress:data_quality IS NOT NULL
    AND origin.update_id = (SELECT update_id FROM latest)
  ORDER BY table_name, expectation"""))

# COMMAND ----------

# MAGIC %md
# MAGIC ✅ **Module 2 done.** `policy_diamond` is documented, lineage-tracked and quality-checked, so others can find it and
# MAGIC trust it. Next: `03_Metric_View`, where you define the certified measures on top of it.
