-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 07 · Clean up
-- MAGIC Deletes **your** workshop tables: the target schema with ruby, diamond, the metric view and the filter function.
-- MAGIC The **source tables are not touched**.
-- MAGIC
-- MAGIC 1. Delete your dashboard (**Dashboards** → ⋮ → **Move to trash**) and your Genie Agent (**Genie** → ⋮ → **Delete**).
-- MAGIC 2. Type the same widget values, check that **target_schema** is *your* schema, then run the cells below.

-- COMMAND ----------

CREATE WIDGET TEXT source_catalog DEFAULT 'main';
CREATE WIDGET TEXT source_schema  DEFAULT 'onyx';
CREATE WIDGET TEXT target_catalog DEFAULT 'main';
CREATE WIDGET TEXT target_schema  DEFAULT 'policy_tables';

-- COMMAND ----------

-- What will be dropped. Stop here if this list isn't yours.
SHOW TABLES IN IDENTIFIER(:target_catalog || '.' || :target_schema);

-- COMMAND ----------

-- Refuses to run on the source schema
SELECT assert_true(:target_catalog || '.' || :target_schema <> :source_catalog || '.' || :source_schema,
                   'target_schema is the source schema: not dropping it') AS safe_to_drop;

-- COMMAND ----------

DROP SCHEMA IF EXISTS IDENTIFIER(:target_catalog || '.' || :target_schema) CASCADE;
