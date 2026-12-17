-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 00 · Setup (5 min, before Module 1)
-- MAGIC
-- MAGIC **Goal:** check that the two source tables exist, and create your own schema for the ruby and diamond tables.
-- MAGIC
-- MAGIC **Before you start:** attach this notebook to **Serverless** compute (top right).
-- MAGIC
-- MAGIC | Step | What you do |
-- MAGIC |---|---|
-- MAGIC | 1 | Run the first cell. Four boxes (widgets) appear at the top of the notebook |
-- MAGIC | 2 | Type where the source tables are, and the catalog and schema you'll write to |
-- MAGIC | 3 | Run the rest of the cells, top to bottom |
-- MAGIC
-- MAGIC **Every notebook in this workshop starts with the same four widgets.** Type the same values in each one.
-- MAGIC If several people share a catalog, add your name to the target schema, for example `policy_tables_jane`.

-- COMMAND ----------

CREATE WIDGET TEXT source_catalog DEFAULT 'main';
CREATE WIDGET TEXT source_schema  DEFAULT 'onyx';
CREATE WIDGET TEXT target_catalog DEFAULT 'main';
CREATE WIDGET TEXT target_schema  DEFAULT 'policy_tables';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Create your schema
-- MAGIC Module 1 writes `policy_ruby` and `policy_diamond` here. `IDENTIFIER()` turns the widget values into a name.
-- MAGIC If you can't create schemas, ask the facilitator for one and type it into **target_schema**.

-- COMMAND ----------

CREATE SCHEMA IF NOT EXISTS IDENTIFIER(:target_catalog || '.' || :target_schema)
  COMMENT 'Workshop: ruby and diamond policy tables';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Check the two source tables
-- MAGIC You should see two rows: about 3,000 annuity contracts and 5,000 life policies.
-- MAGIC If you get *TABLE_OR_VIEW_NOT_FOUND*, check the **source_catalog** and **source_schema** widgets.

-- COMMAND ----------

SELECT 'annuity_policy' AS source_table, count(*) AS row_count
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.annuity_policy')
UNION ALL
SELECT 'life_policy', count(*)
FROM IDENTIFIER(:source_catalog || '.' || :source_schema || '.life_policy');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Optional · No source tables? Create synthetic ones
-- MAGIC **Only run the next cell if Step 2 failed** and the facilitator asked you to use synthetic data. It creates
-- MAGIC ~3,000 annuity and ~5,000 life policies in the source schema, with inconsistent status values and a few rows
-- MAGIC without a policy number. `IF NOT EXISTS` means it never overwrites real tables. Then run Step 2 again.

-- COMMAND ----------

CREATE SCHEMA IF NOT EXISTS IDENTIFIER(:source_catalog || '.' || :source_schema);

CREATE TABLE IF NOT EXISTS IDENTIFIER(:source_catalog || '.' || :source_schema || '.annuity_policy')
COMMENT 'Synthetic annuity contracts for the analytics workshop'
AS SELECT
  CASE WHEN id % 250 = 0 THEN NULL ELSE concat('ANN-', lpad(CAST(id AS STRING), 7, '0')) END AS policy_number,
  concat('C', lpad(CAST(CAST(rand(31) * 6000 AS INT) + 1 AS STRING), 6, '0'))                  AS owner_id,
  element_at(array('Fixed Index Annuity', 'Fixed Index Annuity', 'Fixed Annuity', 'Registered Index-Linked Annuity'),
             CAST(rand(32) * 4 AS INT) + 1)                                                     AS product_name,
  element_at(array('Active', 'ACTIVE', 'active ', 'Active', 'Surrendered', 'Annuitized', 'Death Claim'),
             CAST(rand(33) * 7 AS INT) + 1)                                                     AS contract_status,
  date_sub(current_date(), CAST(pow(rand(34), 0.8) * 3650 AS INT))                             AS issue_date,
  element_at(array('CA','TX','FL','NY','PA','IL','OH','MN','AZ','WA'), CAST(rand(35) * 10 AS INT) + 1) AS issue_state,
  CAST(round(10000 + pow(rand(36), 2) * 490000, -2) AS DECIMAL(12,2))                          AS single_premium,
  element_at(array('Broker','Broker','Bank','Independent agent','Direct'), CAST(rand(37) * 5 AS INT) + 1) AS distribution_channel
FROM range(1, 3001);

CREATE TABLE IF NOT EXISTS IDENTIFIER(:source_catalog || '.' || :source_schema || '.life_policy')
COMMENT 'Synthetic life insurance policies for the analytics workshop'
AS SELECT
  CASE WHEN id % 300 = 0 THEN NULL ELSE concat('LIF-', lpad(CAST(id AS STRING), 7, '0')) END AS policy_no,
  concat('C', lpad(CAST(CAST(rand(41) * 6000 AS INT) + 1 AS STRING), 6, '0'))                  AS insured_id,
  element_at(array('Term Life', 'Term Life', 'Indexed Universal Life', 'Universal Life', 'Whole Life'),
             CAST(rand(42) * 5 AS INT) + 1)                                                     AS plan_name,
  element_at(array('In Force', 'in force', 'INFORCE', 'In Force', 'Lapsed', 'Surrendered', 'Death Claim'),
             CAST(rand(43) * 7 AS INT) + 1)                                                     AS policy_status,
  date_sub(current_date(), CAST(pow(rand(44), 0.8) * 3650 AS INT))                             AS issue_date,
  element_at(array('CA','TX','FL','NY','PA','IL','OH','MN','AZ','WA'), CAST(rand(45) * 10 AS INT) + 1) AS issue_state,
  CAST(round(300 + pow(rand(46), 2) * 14700, 0) AS DECIMAL(12,2))                              AS annual_premium,
  element_at(array('Broker','Broker','Bank','Independent agent','Direct'), CAST(rand(47) * 5 AS INT) + 1) AS distribution_channel
FROM range(1, 5001);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ **Setup done.** Remember your **target catalog and schema**: you'll type them into every notebook.
-- MAGIC Next: `01_Ruby_and_Diamond`.
