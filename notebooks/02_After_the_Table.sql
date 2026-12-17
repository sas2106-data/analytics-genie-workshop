-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 2 · What happens after you've built a table you like (20 min)
-- MAGIC
-- MAGIC **Goal:** make `policy_diamond` something others can find, trust and reuse, **before** anyone builds a report on it.
-- MAGIC
-- MAGIC | Step | Time | What you do |
-- MAGIC |---|---|---|
-- MAGIC | 1 | 8 min | Documentation: table and column comments, AI-generated descriptions |
-- MAGIC | 2 | 7 min | Lineage: source → ruby → diamond |
-- MAGIC | 3 | 5 min | Data quality: run the checks, see the constraints |
-- MAGIC
-- MAGIC **Prerequisite:** Module 1 is done. Type the same four widget values.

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
-- MAGIC ## Step 1 · Documentation (UI + SQL)
-- MAGIC 1. Open **Catalog** in the left sidebar, then go to your target schema → `policy_diamond`.
-- MAGIC 2. **Overview tab:** the table and column comments came from Module 1's SQL, so nobody had to type them twice.
-- MAGIC 3. On `policy_ruby`, click **AI generate** next to the description to see a suggested comment. Accept or edit it.
-- MAGIC 4. **Details tab:** owner, size, last change.
-- MAGIC
-- MAGIC The same comments are queryable:

-- COMMAND ----------

SELECT column_name, data_type, comment
FROM information_schema.columns
WHERE table_schema = current_schema() AND table_name = 'policy_diamond'
ORDER BY ordinal_position;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC You can also write comments in SQL. Try it on the table:

-- COMMAND ----------

COMMENT ON TABLE policy_diamond IS
  'Diamond: reporting-ready policy table (5 columns), one row per annuity or life policy. Source for the certified metric view policy_metrics.';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Lineage (UI)
-- MAGIC On `policy_diamond`, open the **Lineage** tab → **See lineage graph**:
-- MAGIC - upstream: `policy_ruby` ← `annuity_policy`, `life_policy`;
-- MAGIC - click a column, such as `premium_amount`, to see **column-level** lineage back to `single_premium` and `annual_premium`;
-- MAGIC - after Modules 4 and 5, the dashboard and Genie Agent show up **downstream** too.
-- MAGIC
-- MAGIC Lineage is also in a system table (it can take a few minutes to appear). If you get a permission error,
-- MAGIC use the Lineage tab instead:

-- COMMAND ----------

SELECT DISTINCT source_table_full_name, target_table_full_name
FROM system.access.table_lineage
WHERE target_table_catalog = current_catalog() AND target_table_schema = current_schema()
  AND source_table_full_name IS NOT NULL
ORDER BY target_table_full_name;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 3 · Data quality (SQL)
-- MAGIC Three checks a report developer runs before trusting a table. Each should return **0**:

-- COMMAND ----------

SELECT 'missing policy number'    AS check_name, count_if(policy_number IS NULL)  AS failing_rows FROM policy_diamond
UNION ALL
SELECT 'duplicate policy number', count(*) - count(DISTINCT policy_number)         FROM policy_diamond
UNION ALL
SELECT 'zero or negative premium', count_if(premium_amount <= 0)                   FROM policy_diamond;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC And the rules that protect ruby on every future load: the `CHECK` constraints from Module 1 are stored as table
-- MAGIC properties (`delta.constraints.*`):

-- COMMAND ----------

SHOW TBLPROPERTIES policy_ruby;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **See a constraint work (try it).** Add a new cell below, paste this and run it. It breaks `positive_premium`, so
-- MAGIC Delta rejects it with `DELTA_VIOLATE_CONSTRAINT_WITH_VALUES` and the table is unchanged:
-- MAGIC ```sql
-- MAGIC INSERT INTO policy_ruby (policy_number, product_line, policy_status, premium_amount)
-- MAGIC VALUES ('TEST-0000001', 'Life', 'In force', -10);
-- MAGIC ```
-- MAGIC
-- MAGIC ✅ **Module 2 done.** `policy_diamond` is documented, lineage-tracked and quality-checked, so others can find it and
-- MAGIC trust it. Next: `03_Metric_View`, where you define the certified measures on top of it.
