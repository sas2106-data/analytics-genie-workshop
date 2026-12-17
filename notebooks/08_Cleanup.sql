-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 08 · Clean up
-- MAGIC Drops **your** schema: ruby, the three diamond tables and the metric view. The **onyx source tables are not touched**.
-- MAGIC
-- MAGIC 1. Delete your ETL job (**Jobs & Pipelines** → ⋮ → **Delete**), your dashboard (**Dashboards** → ⋮ → **Move to
-- MAGIC    trash**) and your Genie agent (**Genie** → ⋮ → **Delete**).
-- MAGIC 2. Type the same widget values, check that `target_schema` is **your** schema, then run the cells below.

-- COMMAND ----------

CREATE WIDGET TEXT catalog       DEFAULT 'main';
CREATE WIDGET TEXT source_schema DEFAULT 'onyx';
CREATE WIDGET TEXT target_schema DEFAULT 'policy_tables';

-- COMMAND ----------

-- What will be dropped. Stop here if this list isn't yours.
SHOW TABLES IN IDENTIFIER(:catalog || '.' || :target_schema);

-- COMMAND ----------

-- Refuses to drop the source schema
SELECT assert_true(:target_schema <> :source_schema, 'target_schema is the source schema: not dropping it') AS safe_to_drop;

-- COMMAND ----------

DROP SCHEMA IF EXISTS IDENTIFIER(:catalog || '.' || :target_schema) CASCADE;
