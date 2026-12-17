-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 00 · Setup: the onyx source tables
-- MAGIC
-- MAGIC **Goal:** make sure the `onyx` schema has the two source tables, `annuity_policy` and `life_policy`, and create
-- MAGIC your own schema for the tables you'll build.
-- MAGIC
-- MAGIC **Before you start:** attach this notebook to **Serverless** compute (top right), then run the first cell. Three
-- MAGIC boxes (widgets) appear at the top. **Every notebook starts with the same three widgets: type the same values each time.**
-- MAGIC
-- MAGIC | Widget | What to type |
-- MAGIC |---|---|
-- MAGIC | `catalog` | The catalog you work in |
-- MAGIC | `source_schema` | `onyx` |
-- MAGIC | `target_schema` | Your own schema, e.g. `policy_tables_jane` |

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Check for the onyx schema
-- MAGIC One row means it exists. No rows means it doesn't yet; Step 2 creates it.

-- COMMAND ----------

SELECT schema_name, comment
FROM IDENTIFIER(:catalog || '.information_schema.schemata')
WHERE schema_name = :source_schema;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Create the source tables with synthetic data
-- MAGIC `IF NOT EXISTS` means nothing is overwritten: if the schema or a table is already there, it's left as it is.
-- MAGIC The data is synthetic on purpose: the two tables describe the same thing (a policy) with **different column
-- MAGIC names**, **inconsistent status spellings**, and a few rows with **missing values**.

-- COMMAND ----------

CREATE SCHEMA IF NOT EXISTS IDENTIFIER(:catalog || '.' || :source_schema)
  COMMENT 'Onyx: annuity and life policy source tables';

CREATE TABLE IF NOT EXISTS IDENTIFIER(:catalog || '.' || :source_schema || '.annuity_policy') AS
SELECT
  CASE WHEN id % 250 = 0 THEN NULL ELSE concat('ANN-', lpad(CAST(id AS STRING), 7, '0')) END AS policy_number,
  concat('C', lpad(CAST(CAST(rand(31) * 6000 AS INT) + 1 AS STRING), 6, '0'))                  AS owner_id,
  element_at(array('Fixed Index Annuity', 'Fixed Index Annuity', 'Fixed Annuity', 'Registered Index-Linked Annuity'),
             CAST(rand(32) * 4 AS INT) + 1)                                                     AS product_name,
  element_at(array('Active', 'ACTIVE', 'active ', 'Active', 'Surrendered', 'Annuitized', 'Death Claim'),
             CAST(rand(33) * 7 AS INT) + 1)                                                     AS contract_status,
  date_sub(current_date(), CAST(pow(rand(34), 0.8) * 3650 AS INT))                             AS issue_date,
  element_at(array('CA','TX','FL','NY','PA','IL','OH','MN','AZ','WA'), CAST(rand(35) * 10 AS INT) + 1) AS issue_state,
  CASE WHEN id % 400 = 7 THEN NULL
       ELSE CAST(round(10000 + pow(rand(36), 2) * 490000, -2) AS DECIMAL(12,2)) END            AS single_premium,
  element_at(array('Broker','Broker','Bank','Independent agent','Direct'), CAST(rand(37) * 5 AS INT) + 1) AS distribution_channel
FROM range(1, 3001);

CREATE TABLE IF NOT EXISTS IDENTIFIER(:catalog || '.' || :source_schema || '.life_policy') AS
SELECT
  CASE WHEN id % 300 = 0 THEN NULL ELSE concat('LIF-', lpad(CAST(id AS STRING), 7, '0')) END AS policy_no,
  concat('C', lpad(CAST(CAST(rand(41) * 6000 AS INT) + 1 AS STRING), 6, '0'))                  AS insured_id,
  element_at(array('Term Life', 'Term Life', 'Indexed Universal Life', 'Universal Life', 'Whole Life'),
             CAST(rand(42) * 5 AS INT) + 1)                                                     AS plan_name,
  element_at(array('In Force', 'in force', 'INFORCE', 'In Force', 'Lapsed', 'Surrendered', 'Death Claim'),
             CAST(rand(43) * 7 AS INT) + 1)                                                     AS policy_status,
  CASE WHEN id % 500 = 11 THEN NULL
       ELSE date_sub(current_date(), CAST(pow(rand(44), 0.8) * 3650 AS INT)) END              AS issue_date,
  element_at(array('CA','TX','FL','NY','PA','IL','OH','MN','AZ','WA'), CAST(rand(45) * 10 AS INT) + 1) AS issue_state,
  CAST(round(300 + pow(rand(46), 2) * 14700, 0) AS DECIMAL(12,2))                              AS annual_premium,
  element_at(array('Broker','Broker','Bank','Independent agent','Direct'), CAST(rand(47) * 5 AS INT) + 1) AS distribution_channel
FROM range(1, 5001);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 3 · Create your schema and confirm
-- MAGIC Your tables go in `target_schema`. You should see about 3,000 annuity contracts and 5,000 life policies.

-- COMMAND ----------

CREATE SCHEMA IF NOT EXISTS IDENTIFIER(:catalog || '.' || :target_schema)
  COMMENT 'Workshop: ruby (silver) and diamond (gold) policy tables';

SELECT 'annuity_policy' AS source_table, count(*) AS row_count
FROM IDENTIFIER(:catalog || '.' || :source_schema || '.annuity_policy')
UNION ALL
SELECT 'life_policy', count(*)
FROM IDENTIFIER(:catalog || '.' || :source_schema || '.life_policy');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ **Setup done.** Next: `01_Explore_Sources`.
