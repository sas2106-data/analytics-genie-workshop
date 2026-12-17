-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 1 · Layered architecture: the ruby and diamond tables (30 min)
-- MAGIC
-- MAGIC **Goal:** turn two already-sourced tables into one reporting-ready table, in two layers, with plain SQL.
-- MAGIC
-- MAGIC | Layer | Table | What happens |
-- MAGIC |---|---|---|
-- MAGIC | Source | `annuity_policy`, `life_policy` | Already sourced. Left as they are |
-- MAGIC | **Ruby** | `policy_ruby` | Both tables **unioned** into one table: shared column names, a `product_line` column, standardised status. Rows with no policy number are left out |
-- MAGIC | **Diamond** | `policy_diamond` | Pared down to the **5 columns** reporting needs: `policy_number`, `product_line`, `policy_status`, `issue_date`, `premium_amount` |
-- MAGIC
-- MAGIC | Step | Time | What you do |
-- MAGIC |---|---|---|
-- MAGIC | 1 | 5 min | Look at the two sources |
-- MAGIC | 2 | 10 min | Build the ruby table |
-- MAGIC | 3 | 5 min | Build the diamond table |
-- MAGIC | 4 | 5 min | Check the layers |
-- MAGIC | 5 | 5 min | Keep it fresh: schedule this notebook |
-- MAGIC
-- MAGIC **Prerequisite:** `00_Setup` has run. Attach to **Serverless** compute and type the same four widget values.

-- COMMAND ----------

CREATE WIDGET TEXT source_catalog DEFAULT 'main';
CREATE WIDGET TEXT source_schema  DEFAULT 'onyx';
CREATE WIDGET TEXT target_catalog DEFAULT 'main';
CREATE WIDGET TEXT target_schema  DEFAULT 'policy_tables';

-- COMMAND ----------

-- Work inside your own schema, so the tables below don't need a catalog or schema in front of them
USE CATALOG IDENTIFIER(:target_catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Look at the two sources (5 min)
-- MAGIC Same business entity, but **different column names** (`policy_number` vs `policy_no`, `contract_status` vs
-- MAGIC `policy_status`) and **different status spellings**. That's why ruby maps the columns before the union.

-- COMMAND ----------

DESCRIBE TABLE IDENTIFIER(:source_catalog || '.' || :source_schema || '.annuity_policy');

-- COMMAND ----------

DESCRIBE TABLE IDENTIFIER(:source_catalog || '.' || :source_schema || '.life_policy');

-- COMMAND ----------

-- Raw status values: ruby turns these into one standard list
SELECT 'annuity' AS source, contract_status AS raw_status, count(*) AS row_count
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.annuity_policy') GROUP BY ALL
UNION ALL
SELECT 'life', policy_status, count(*)
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.life_policy') GROUP BY ALL
ORDER BY source, raw_status;

-- COMMAND ----------

-- Rows without a policy number can't be reported on, so ruby leaves them out
SELECT 'annuity' AS source, count(*) AS rows_without_policy_number
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.annuity_policy') WHERE policy_number IS NULL
UNION ALL
SELECT 'life', count(*)
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.life_policy') WHERE policy_no IS NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Build the ruby table (10 min)
-- MAGIC Two statements:
-- MAGIC 1. `CREATE OR REPLACE TABLE` defines the columns, with a **comment on every column**. Those comments show up in
-- MAGIC    Catalog Explorer, the dashboard and Genie, so nobody has to explain the columns again.
-- MAGIC 2. `INSERT INTO … SELECT` fills it: one `SELECT` per source, each mapping its columns to the shared names,
-- MAGIC    joined by **`UNION ALL`**. The `CASE` turns every status spelling into one standard value.
-- MAGIC
-- MAGIC Running the cell again rebuilds the table from scratch, so it's safe to re-run.

-- COMMAND ----------

CREATE OR REPLACE TABLE policy_ruby (
  policy_number        STRING        NOT NULL COMMENT 'Policy or contract number',
  customer_id          STRING        COMMENT 'Owner or insured (customer) key',
  product_line         STRING        COMMENT 'Annuity or Life',
  product_name         STRING        COMMENT 'Product or plan name',
  policy_status        STRING        COMMENT 'Standardised status: In force, Surrendered, Lapsed, Annuitized or Death claim',
  issue_date           DATE          COMMENT 'Issue date',
  issue_state          STRING        COMMENT 'US state of issue',
  premium_amount       DECIMAL(12,2) COMMENT 'Annuity: single premium at issue; Life: annualised planned premium (USD)',
  distribution_channel STRING        COMMENT 'Broker, Bank, Independent agent or Direct',
  source_table         STRING        COMMENT 'Source table the row came from'
)
COMMENT 'Ruby: annuity and life policies unioned into one conformed table.';

INSERT INTO policy_ruby
SELECT policy_number,
       owner_id                               AS customer_id,
       'Annuity'                              AS product_line,
       product_name,
       CASE lower(trim(contract_status))
            WHEN 'active'      THEN 'In force'
            WHEN 'surrendered' THEN 'Surrendered'
            WHEN 'annuitized'  THEN 'Annuitized'
            WHEN 'death claim' THEN 'Death claim'
            ELSE 'Unknown' END                AS policy_status,
       issue_date,
       issue_state,
       CAST(single_premium AS DECIMAL(12,2))  AS premium_amount,
       distribution_channel,
       'annuity_policy'                       AS source_table
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.annuity_policy')
WHERE policy_number IS NOT NULL
UNION ALL
SELECT policy_no,
       insured_id,
       'Life',
       plan_name,
       CASE replace(lower(trim(policy_status)), ' ', '')
            WHEN 'inforce'     THEN 'In force'
            WHEN 'lapsed'      THEN 'Lapsed'
            WHEN 'surrendered' THEN 'Surrendered'
            WHEN 'deathclaim'  THEN 'Death claim'
            ELSE 'Unknown' END,
       issue_date,
       issue_state,
       CAST(annual_premium AS DECIMAL(12,2)),
       distribution_channel,
       'life_policy'
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.life_policy')
WHERE policy_no IS NOT NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Guard the table with constraints.** A `CHECK` constraint makes Delta reject any future write that breaks the
-- MAGIC rule, so a bad load fails loudly instead of quietly corrupting reports.

-- COMMAND ----------

ALTER TABLE policy_ruby ADD CONSTRAINT known_status
  CHECK (policy_status IN ('In force', 'Surrendered', 'Lapsed', 'Annuitized', 'Death claim'));
ALTER TABLE policy_ruby ADD CONSTRAINT positive_premium CHECK (premium_amount > 0);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 3 · Build the diamond table (5 min)
-- MAGIC Same two-statement pattern: define the 5 columns, then `SELECT` them from ruby.

-- COMMAND ----------

CREATE OR REPLACE TABLE policy_diamond (
  policy_number  STRING        NOT NULL COMMENT 'Policy or contract number',
  product_line   STRING        COMMENT 'Annuity or Life',
  policy_status  STRING        COMMENT 'In force, Surrendered, Lapsed, Annuitized or Death claim',
  issue_date     DATE          COMMENT 'Issue date',
  premium_amount DECIMAL(12,2) COMMENT 'Annuity: single premium; Life: annualised planned premium (USD)'
)
COMMENT 'Diamond: reporting-ready policy table (5 columns). Source for the certified metric view policy_metrics.';

INSERT INTO policy_diamond
SELECT policy_number, product_line, policy_status, issue_date, premium_amount
FROM policy_ruby;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 4 · Check the layers (5 min)
-- MAGIC Ruby has fewer rows than the two sources together (the rows without a policy number), and diamond has the same
-- MAGIC rows as ruby but only 5 columns.

-- COMMAND ----------

SELECT 'source: annuity_policy' AS layer, count(*) AS row_count
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.annuity_policy')
UNION ALL SELECT 'source: life_policy', count(*) FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.life_policy')
UNION ALL SELECT 'ruby: policy_ruby', count(*) FROM policy_ruby
UNION ALL SELECT 'diamond: policy_diamond', count(*) FROM policy_diamond;

-- COMMAND ----------

SELECT * FROM policy_diamond LIMIT 10;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 5 · Keep it fresh (5 min)
-- MAGIC This notebook **is** the refresh: running it rebuilds ruby and diamond from the latest source data.
-- MAGIC 1. Click **Schedule** (top right) → **Add schedule**, for example daily at 06:00.
-- MAGIC 2. Keep the same widget values in the schedule's parameters.
-- MAGIC
-- MAGIC Everything you build on diamond in the next modules (metric view, dashboard, Genie) then always shows the latest
-- MAGIC data, with no changes.
-- MAGIC
-- MAGIC ✅ **Module 1 done.** Next: `02_After_the_Table`.
