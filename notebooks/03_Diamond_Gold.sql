-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 03 · Diamond (gold): KPI tables
-- MAGIC
-- MAGIC **Goal:** build three small, KPI-driven **gold** tables from ruby. Each answers one business question, already
-- MAGIC aggregated, so reports and Genie read a handful of rows instead of every policy.
-- MAGIC
-- MAGIC | Gold table | Business question | Grain |
-- MAGIC |---|---|---|
-- MAGIC | `diamond_policy_kpis` | How many policies, how many in force, how much premium? | product line × status |
-- MAGIC | `diamond_monthly_issuance` | How many policies did we issue each month? | month × product line |
-- MAGIC | `diamond_channel_mix` | Which distribution channels bring the premium? | product line × channel |
-- MAGIC
-- MAGIC This notebook is the second task of the ETL job from `02`. Attach to **Serverless**, run the first cell, and type
-- MAGIC the same three widget values.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Gold table 1 · Policy KPIs by product line and status

-- COMMAND ----------

CREATE OR REPLACE TABLE diamond_policy_kpis AS
SELECT product_line,
       policy_status,
       count(*)                                     AS total_policies,
       count_if(policy_status = 'In force')         AS in_force_policies,
       sum(premium_amount)                          AS total_premium,
       round(avg(premium_amount), 2)                AS avg_premium
FROM policy_ruby
GROUP BY product_line, policy_status;

SELECT * FROM diamond_policy_kpis ORDER BY product_line, total_policies DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Gold table 2 · Monthly issuance

-- COMMAND ----------

CREATE OR REPLACE TABLE diamond_monthly_issuance AS
SELECT CAST(date_trunc('MONTH', issue_date) AS DATE)  AS issue_month,
       product_line,
       count(*)                                       AS policies_issued,
       sum(premium_amount)                            AS premium_issued
FROM policy_ruby
GROUP BY ALL;

SELECT * FROM diamond_monthly_issuance ORDER BY issue_month DESC, product_line LIMIT 12;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Gold table 3 · Channel mix

-- COMMAND ----------

CREATE OR REPLACE TABLE diamond_channel_mix AS
SELECT product_line,
       distribution_channel,
       count(*)                                     AS total_policies,
       sum(premium_amount)                          AS total_premium,
       round(100 * sum(premium_amount) / sum(sum(premium_amount)) OVER (PARTITION BY product_line), 1)
                                                    AS premium_share_pct
FROM policy_ruby
GROUP BY product_line, distribution_channel;

SELECT * FROM diamond_channel_mix ORDER BY product_line, total_premium DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Check · Gold adds up to silver
-- MAGIC The policy count and premium in the KPI table must equal ruby's. If they don't, a gold query is wrong.

-- COMMAND ----------

SELECT 'ruby (silver)'              AS source, count(*) AS total_policies, sum(premium_amount) AS total_premium FROM policy_ruby
UNION ALL
SELECT 'diamond_policy_kpis (gold)', sum(total_policies), sum(total_premium)        FROM diamond_policy_kpis;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ Next: `04_Metric_View`.
