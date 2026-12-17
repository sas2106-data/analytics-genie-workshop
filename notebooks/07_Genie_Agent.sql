-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 07 · Create the Genie agent
-- MAGIC
-- MAGIC **Goal:** business users ask questions in plain English and get **the same numbers as the dashboard**, because
-- MAGIC Genie reads the same gold tables and certified metric view.
-- MAGIC
-- MAGIC Genie is set up in its own editor. This notebook gives you the names, text and SQL to paste, and queries to check
-- MAGIC Genie's answers. Attach to **Serverless**, run the first cell, and type the same three widget values.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Create the agent and add data (UI)
-- MAGIC 1. Open **Genie → New**.
-- MAGIC 2. **Add data:** the four objects listed by the next cell.
-- MAGIC 3. **Settings:** title *Policies — Genie (your name)*, description *Ask about policy counts, in-force rate and
-- MAGIC    premium by product line, status, channel and issue month*, and the serverless SQL warehouse.

-- COMMAND ----------

SELECT :catalog || '.' || :target_schema || '.' || t AS add_this
FROM VALUES ('policy_metrics'), ('diamond_policy_kpis'), ('diamond_monthly_issuance'), ('diamond_channel_mix') AS v(t);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 2 · Add instructions (UI)
-- MAGIC Open **Instructions → Text** and paste:
-- MAGIC ```
-- MAGIC You answer questions about annuity and life insurance policies.
-- MAGIC - Prefer the certified metric view policy_metrics; use MEASURE(<measure>) and GROUP BY the dimensions asked for.
-- MAGIC - "In force" or "active" means policy_status = 'In force'. "In-force rate" or "persistency" is in_force_rate.
-- MAGIC - Premium is premium_amount: single premium for annuities, annualised planned premium for life.
-- MAGIC - For trends by month use diamond_monthly_issuance; for channels use diamond_channel_mix.
-- MAGIC - Show rates as percentages with one decimal and amounts in USD with no decimals.
-- MAGIC ```
-- MAGIC
-- MAGIC ## Step 3 · Add example SQL and sample questions (UI)
-- MAGIC **Instructions → SQL queries → Add:** paste each question and its SQL from the next cell. Then **Settings → Sample
-- MAGIC questions**: add the same two questions plus *Which channel brings the most annuity premium?*

-- COMMAND ----------

SELECT 'How many policies are in force by product line?' AS question,
       'SELECT product_line, MEASURE(in_force_policies) AS in_force_policies, MEASURE(total_policies) AS total_policies FROM '
    || :catalog || '.' || :target_schema || '.policy_metrics GROUP BY ALL ORDER BY in_force_policies DESC' AS example_sql
UNION ALL
SELECT 'What is the in-force rate by product line and issue year?',
       'SELECT product_line, issue_year, ROUND(100 * MEASURE(in_force_rate), 1) AS in_force_pct FROM '
    || :catalog || '.' || :target_schema || '.policy_metrics GROUP BY ALL ORDER BY product_line, issue_year';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Fell behind?** The facilitator can build the same agent with `facilitator/Build_Genie_Agent`.
-- MAGIC
-- MAGIC ## Step 4 · Ask questions and check the answers
-- MAGIC In the Genie agent, ask *How many policies are in force by product line?* and *Which channel brings the most
-- MAGIC annuity premium?* Click **Show code** to see the SQL Genie wrote. Then run the cells below: Genie's numbers must
-- MAGIC match them, and the dashboard's.

-- COMMAND ----------

SELECT product_line, MEASURE(in_force_policies) AS in_force_policies, MEASURE(total_policies) AS total_policies
FROM policy_metrics
GROUP BY ALL
ORDER BY in_force_policies DESC;

-- COMMAND ----------

SELECT distribution_channel, total_premium, premium_share_pct
FROM diamond_channel_mix
WHERE product_line = 'Annuity'
ORDER BY total_premium DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 5 · Monitor and improve
-- MAGIC Open **Monitoring** in the agent: every question, the SQL Genie wrote, and any 👍 / 👎 feedback. Turn a good answer
-- MAGIC into an example SQL query, and fix a wrong one with a one-line instruction.
-- MAGIC
-- MAGIC ✅ **Workshop done:** onyx sources → ruby (silver) → diamond (gold) → certified metric view → dashboard and Genie.
-- MAGIC Run `08_Cleanup` when you're finished.
