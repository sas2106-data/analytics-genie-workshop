-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 05 · Add descriptions to the tables
-- MAGIC
-- MAGIC **Goal:** describe every table and column, so people (and Genie) know what they're looking at. Descriptions show
-- MAGIC up in Catalog Explorer, in the dashboard editor and in Genie's answers.
-- MAGIC
-- MAGIC Do it in the **UI** first (Steps 1–2), then see the same thing in SQL (Step 3). Attach to **Serverless**, run the
-- MAGIC first cell, and type the same three widget values.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

USE CATALOG IDENTIFIER(:catalog);
USE SCHEMA  IDENTIFIER(:target_schema);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Step 1 · Table descriptions (UI)
-- MAGIC 1. Open **Catalog** in the left sidebar → your catalog → your schema → `policy_ruby`.
-- MAGIC 2. On the **Overview** tab, next to **Description**, click **AI generate**. Read the suggestion, edit it if needed,
-- MAGIC    and click **Save**.
-- MAGIC 3. Do the same for `diamond_policy_kpis`, `diamond_monthly_issuance` and `diamond_channel_mix`.
-- MAGIC
-- MAGIC ## Step 2 · Column descriptions (UI)
-- MAGIC 1. Still on `policy_ruby` → **Overview**, find the **Columns** list.
-- MAGIC 2. Click **AI generate** above the list to suggest a comment for every column. Accept the good ones, fix the rest.
-- MAGIC 3. Make sure `premium_amount` says what it really is: *single premium for annuities, annualised planned premium for life*.
-- MAGIC
-- MAGIC ## Step 3 · The same in SQL
-- MAGIC Everything you did in the UI is a SQL statement too. Run the next cells: they set the descriptions this workshop
-- MAGIC uses (and overwrite what you typed, so everyone ends up with the same wording).

-- COMMAND ----------

COMMENT ON TABLE policy_ruby IS 'Ruby (silver): annuity and life policies from onyx, unioned and cleaned. One row per policy that passed the data quality rules.';
COMMENT ON TABLE diamond_policy_kpis IS 'Diamond (gold): policy count, in-force count and premium by product line and status.';
COMMENT ON TABLE diamond_monthly_issuance IS 'Diamond (gold): policies issued and premium per issue month and product line.';
COMMENT ON TABLE diamond_channel_mix IS 'Diamond (gold): policies, premium and premium share by product line and distribution channel.';

-- COMMAND ----------

ALTER TABLE policy_ruby ALTER COLUMN policy_number        COMMENT 'Policy or contract number';
ALTER TABLE policy_ruby ALTER COLUMN customer_id          COMMENT 'Owner (annuity) or insured (life) customer key';
ALTER TABLE policy_ruby ALTER COLUMN product_line         COMMENT 'Annuity or Life';
ALTER TABLE policy_ruby ALTER COLUMN product_name         COMMENT 'Product or plan name';
ALTER TABLE policy_ruby ALTER COLUMN policy_status        COMMENT 'Standard status: In force, Surrendered, Lapsed, Annuitized or Death claim';
ALTER TABLE policy_ruby ALTER COLUMN issue_date           COMMENT 'Date the policy was issued';
ALTER TABLE policy_ruby ALTER COLUMN issue_state          COMMENT 'US state the policy was issued in';
ALTER TABLE policy_ruby ALTER COLUMN premium_amount       COMMENT 'USD. Annuity: single premium at issue; Life: annualised planned premium';
ALTER TABLE policy_ruby ALTER COLUMN distribution_channel COMMENT 'Broker, Bank, Independent agent or Direct';

-- COMMAND ----------

ALTER TABLE diamond_policy_kpis ALTER COLUMN total_policies    COMMENT 'Number of policies';
ALTER TABLE diamond_policy_kpis ALTER COLUMN in_force_policies COMMENT 'Policies with status In force';
ALTER TABLE diamond_policy_kpis ALTER COLUMN total_premium     COMMENT 'Sum of premium_amount, USD';
ALTER TABLE diamond_policy_kpis ALTER COLUMN avg_premium       COMMENT 'Average premium per policy, USD';
ALTER TABLE diamond_monthly_issuance ALTER COLUMN issue_month     COMMENT 'First day of the issue month';
ALTER TABLE diamond_monthly_issuance ALTER COLUMN policies_issued COMMENT 'Policies issued in the month';
ALTER TABLE diamond_monthly_issuance ALTER COLUMN premium_issued  COMMENT 'Premium on policies issued in the month, USD';
ALTER TABLE diamond_channel_mix ALTER COLUMN distribution_channel COMMENT 'Broker, Bank, Independent agent or Direct';
ALTER TABLE diamond_channel_mix ALTER COLUMN premium_share_pct    COMMENT 'Channel share of the product line premium, %';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Check · Every table has a description
-- MAGIC Descriptions are stored in Unity Catalog, so you can query them:

-- COMMAND ----------

SELECT table_name, table_type, comment
FROM information_schema.tables
WHERE table_schema = current_schema()
ORDER BY table_name;

-- COMMAND ----------

SELECT column_name, data_type, comment
FROM information_schema.columns
WHERE table_schema = current_schema() AND table_name = 'policy_ruby'
ORDER BY ordinal_position;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ✅ Next: `06_AIBI_Dashboard`.
