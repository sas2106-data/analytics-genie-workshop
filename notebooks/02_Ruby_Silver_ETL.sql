-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 02 · Ruby (silver): union, data quality, ETL job
-- MAGIC
-- MAGIC **Goal:** combine the two sources into one clean table, `policy_ruby`: the **silver** layer. Then turn this
-- MAGIC notebook into an **ETL job** that refreshes it on a schedule.
-- MAGIC
-- MAGIC | Step | What happens |
-- MAGIC |---|---|
-- MAGIC | 1 | **Union** both tables into a staging table: shared column names, one standard status |
-- MAGIC | 2 | **Data quality:** count the rows that break the rules (missing values, unknown status) |
-- MAGIC | 3 | **Load ruby** with only the rows that pass |
-- MAGIC | 4 | **Create the ETL job** (UI) |
-- MAGIC
-- MAGIC Attach to **Serverless**, run the first cell, and type the same three widget values.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

-- Work inside your own schema, so the tables below need no catalog or schema in front of them
USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Union the two tables
-- MAGIC One `SELECT` per source, each renaming its columns to the shared names, joined by **`UNION ALL`**. The `CASE`
-- MAGIC turns every status spelling into one standard value; anything it doesn't recognise becomes `Unknown`.

-- COMMAND ----------

CREATE OR REPLACE TABLE policy_staging AS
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
       distribution_channel
FROM IDENTIFIER(:catalog || '.' || :source_schema || '.annuity_policy')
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
       distribution_channel
FROM IDENTIFIER(:catalog || '.' || :source_schema || '.life_policy');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Data quality: check the rules
-- MAGIC Four simple rules. Each row of the result is one rule and how many staged rows break it.

-- COMMAND ----------

SELECT 'policy_number is null'  AS rule, count_if(policy_number IS NULL)  AS failing_rows FROM policy_staging
UNION ALL
SELECT 'issue_date is null',            count_if(issue_date IS NULL)              FROM policy_staging
UNION ALL
SELECT 'premium_amount is null or <= 0', count_if(premium_amount IS NULL OR premium_amount <= 0) FROM policy_staging
UNION ALL
SELECT 'policy_status is Unknown',      count_if(policy_status = 'Unknown')       FROM policy_staging;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 3 · Load ruby with the rows that pass
-- MAGIC The `WHERE` clause is the four rules from Step 2. Rows that break any of them stay out of ruby.

-- COMMAND ----------

CREATE OR REPLACE TABLE policy_ruby AS
SELECT *
FROM policy_staging
WHERE policy_number IS NOT NULL
  AND issue_date IS NOT NULL
  AND premium_amount > 0
  AND policy_status <> 'Unknown';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Check the result: ruby has fewer rows than staging (the rejected ones), and running the four rules on ruby
-- MAGIC returns zero failing rows.

-- COMMAND ----------

SELECT 'staging (all rows)'     AS layer, count(*) AS row_count FROM policy_staging
UNION ALL
SELECT 'ruby (passed the rules)', count(*) FROM policy_ruby
UNION ALL
SELECT 'ruby rows breaking a rule',
       count_if(policy_number IS NULL OR issue_date IS NULL OR premium_amount IS NULL
                OR premium_amount <= 0 OR policy_status = 'Unknown')
FROM policy_ruby;

-- COMMAND ----------

-- The staging table has done its job
DROP TABLE IF EXISTS policy_staging;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 4 · Create the ETL job (UI)
-- MAGIC This notebook **is** the silver ETL. Turn it, and the gold notebook, into a job that runs on a schedule:
-- MAGIC 1. Open **Jobs & Pipelines → Create → Job**. Name it *Policy ETL (your name)*.
-- MAGIC 2. **First task:** name `ruby_silver`, type **Notebook**, source **Workspace**, path this notebook
-- MAGIC    (`notebooks/02_Ruby_Silver_ETL`), compute **Serverless**.
-- MAGIC 3. **Job parameters** (right panel → **Edit parameters**): `catalog`, `source_schema` and `target_schema`, with your values.
-- MAGIC 4. **Add task** → name `diamond_gold`, notebook `notebooks/03_Diamond_Gold`, **Depends on** `ruby_silver`.
-- MAGIC 5. Click **Run now** and watch both tasks go green.
-- MAGIC 6. **Schedule:** **Add trigger → Scheduled**, for example daily at 06:00.
-- MAGIC
-- MAGIC From now on the silver and gold tables refresh by themselves, in the right order.
-- MAGIC
-- MAGIC ✅ Next: `03_Diamond_Gold` (if your job already ran it, open it anyway to read the SQL).
