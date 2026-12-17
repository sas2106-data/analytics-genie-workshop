-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 01 · Explore the sources
-- MAGIC
-- MAGIC **Goal:** look at the two onyx tables before you combine them. Same business entity, a policy, but:
-- MAGIC - **different column names:** `policy_number` vs `policy_no`, `contract_status` vs `policy_status`,
-- MAGIC   `single_premium` vs `annual_premium`;
-- MAGIC - **different status spellings:** `Active`, `ACTIVE`, `active `; `In Force`, `in force`, `INFORCE`;
-- MAGIC - **missing values** in a few rows.
-- MAGIC
-- MAGIC Attach to **Serverless**, run the first cell, and type the same three widget values as in `00_Setup`.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · The first 100 annuity contracts

-- COMMAND ----------

SELECT *
FROM IDENTIFIER(:catalog || '.' || :source_schema || '.annuity_policy')
LIMIT 100;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · The first 100 life policies

-- COMMAND ----------

SELECT *
FROM IDENTIFIER(:catalog || '.' || :source_schema || '.life_policy')
LIMIT 100;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it:** in the result tables above, click a column header to sort, or the filter icon to filter. Find a row
-- MAGIC where `policy_number` (or `policy_no`) is empty.
-- MAGIC
-- MAGIC ✅ Next: `02_Ruby_Silver_ETL`, where you combine the two tables and clean them.
