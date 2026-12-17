-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 5 · Create the Genie Agent (30 min)
-- MAGIC
-- MAGIC **Goal:** business users ask questions in plain language and get **the same numbers as the dashboard**, because
-- MAGIC Genie reads the same diamond table and certified metric view.
-- MAGIC
-- MAGIC | Step | Time | What you do |
-- MAGIC |---|---|---|
-- MAGIC | 1 | 5 min | Create the Genie Agent on the diamond table and metric view |
-- MAGIC | 2 | 7 min | Add instructions |
-- MAGIC | 3 | 5 min | Add example SQL and sample questions |
-- MAGIC | 4 | 8 min | Ask business-style questions and check the answers in SQL |
-- MAGIC | 5 | 5 min | Monitor: review what was asked, and improve |
-- MAGIC
-- MAGIC Genie is set up in its own editor. This notebook gives you the text and SQL to paste, and the queries to check
-- MAGIC Genie's answers. **Prerequisite:** Modules 1–4 are done. Genie needs a pro or serverless SQL warehouse and
-- MAGIC **partner-powered AI** turned on. Type the same four widget values.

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
-- MAGIC ## Step 1 · Create the Genie Agent (UI)
-- MAGIC 1. Open **Genie → New**.
-- MAGIC 2. **Add data:** your `policy_diamond` and `policy_metrics` (full names from the next cell).
-- MAGIC 3. **Settings:** title *Policies — Genie (your name)*, the description below, and the serverless SQL warehouse.

-- COMMAND ----------

SELECT current_catalog() || '.' || current_schema() || '.policy_diamond' AS add_this_table
UNION ALL
SELECT current_catalog() || '.' || current_schema() || '.policy_metrics';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Description:** *Ask about policy counts, in-force rate and premium by product line, status and issue period.*
-- MAGIC
-- MAGIC ## Step 2 · Add instructions
-- MAGIC Open **Instructions → Text** and paste:
-- MAGIC ```
-- MAGIC You answer questions about annuity and life insurance policies.
-- MAGIC - Prefer the certified metric view policy_metrics for KPIs; use MEASURE(<measure>) and GROUP BY the dimensions asked for.
-- MAGIC - "In force" or "active" means policy_status = 'In force'. "In-force rate" or "persistency" is in_force_rate.
-- MAGIC - Premium means premium_amount: single premium for annuities, annualised planned premium for life. Say so when you add
-- MAGIC   annuity and life premium together.
-- MAGIC - Product line is Annuity or Life.
-- MAGIC - Show rates as percentages with one decimal and amounts in USD with no decimals.
-- MAGIC ```
-- MAGIC
-- MAGIC ## Step 3 · Add example SQL and sample questions
-- MAGIC **Instructions → SQL queries → Add:** paste each question with its SQL from the next cell's output. Genie learns
-- MAGIC the pattern (`MEASURE()` on the metric view) from these.
-- MAGIC
-- MAGIC **Settings → Sample questions:** add these four:
-- MAGIC - How many policies are in force by product line?
-- MAGIC - What is the in-force rate by product line and issue year?
-- MAGIC - What is the total premium for annuities issued in the last 12 months?
-- MAGIC - Which status has the highest average premium for life policies?

-- COMMAND ----------

SELECT 'How many policies are in force by product line?' AS question,
       'SELECT product_line, MEASURE(in_force_policies) AS in_force_policies, MEASURE(total_policies) AS total_policies\n'
    || 'FROM ' || current_catalog() || '.' || current_schema() || '.policy_metrics\n'
    || 'GROUP BY ALL ORDER BY in_force_policies DESC' AS example_sql
UNION ALL
SELECT 'What is the in-force rate by product line and issue year?',
       'SELECT product_line, issue_year, ROUND(100 * MEASURE(in_force_rate), 1) AS in_force_pct\n'
    || 'FROM ' || current_catalog() || '.' || current_schema() || '.policy_metrics\n'
    || 'GROUP BY ALL ORDER BY product_line, issue_year';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Fell behind?** Ask the facilitator to run `facilitator/Build_Genie_Agent`, which creates the same Genie Agent
-- MAGIC with Steps 1–3 done.
-- MAGIC
-- MAGIC ## Step 4 · Ask business-style questions, and check the answers
-- MAGIC In the Genie Agent, ask:
-- MAGIC 1. *How many policies are in force by product line?*
-- MAGIC 2. *What is the in-force rate by product line and issue year?*
-- MAGIC 3. *What is the total premium for annuities issued in the last 12 months?*, then follow up with *…and for life?*
-- MAGIC
-- MAGIC Click **Show code** on an answer: Genie used `MEASURE()` on the certified metric view. Then run the cells below.
-- MAGIC Genie's numbers must match them, and the dashboard's.

-- COMMAND ----------

-- Question 1
SELECT product_line, MEASURE(in_force_policies) AS in_force_policies, MEASURE(total_policies) AS total_policies
FROM policy_metrics
GROUP BY ALL
ORDER BY in_force_policies DESC;

-- COMMAND ----------

-- Question 3: annuity premium issued in the last 12 months
SELECT product_line, ROUND(MEASURE(total_premium)) AS total_premium
FROM policy_metrics
WHERE issue_month >= add_months(date_trunc('MONTH', current_date()), -12)
GROUP BY ALL
ORDER BY product_line;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 5 · Monitor and improve
-- MAGIC 1. Open **Monitoring** in the Genie Agent: every question, the SQL Genie wrote, and any 👍 / 👎 feedback.
-- MAGIC 2. Find an answer you like and click **Add as instruction** (or copy it into a new example SQL query).
-- MAGIC 3. Ask a question Genie gets wrong, fix it with a one-line text instruction, and ask again.
-- MAGIC
-- MAGIC Business users can also reach this agent from **Genie One**.
-- MAGIC
-- MAGIC ✅ **Module 5 done.** Next: `06_Governance`.
