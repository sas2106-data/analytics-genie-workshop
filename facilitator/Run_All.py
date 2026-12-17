# Databricks notebook source
# MAGIC %md
# MAGIC # Run all modules (facilitator dry run)
# MAGIC Runs the participant SQL notebooks `00_Setup` → `06_Governance` in order with the settings below, and builds the
# MAGIC dashboard and the Genie Agent (the two UI-only steps) with `Build_Dashboard` and `Build_Genie_Agent`.
# MAGIC Takes about 5 minutes and prints the links. Attendees don't need this: they work through the SQL notebooks one by one.

# COMMAND ----------

# MAGIC %pip install -q --upgrade "databricks-sdk>=0.60"

# COMMAND ----------

dbutils.library.restartPython()

# COMMAND ----------

# MAGIC %run ./_config

# COMMAND ----------

missing = [t for t in (annuity, life) if not spark.catalog.tableExists(t.replace("`", ""))]
assert not missing, (f"Source tables not found: {missing}. Fix the source widgets, or run the optional "
                     "synthetic-data cell in notebooks/00_Setup first.")

sql_args = {"source_catalog": source_catalog, "source_schema": source_schema,
            "target_catalog": target_catalog, "target_schema": target_schema}
py_args = dict(sql_args, annuity_table=annuity_table, life_table=life_table, warehouse_id=warehouse_id or "",
               group_name=group_name)

steps = [("../notebooks/00_Setup", sql_args), ("../notebooks/01_Ruby_and_Diamond", sql_args),
         ("../notebooks/02_After_the_Table", sql_args), ("../notebooks/03_Metric_View", sql_args),
         ("../notebooks/04_AIBI_Dashboard", sql_args), ("./Build_Dashboard", py_args),
         ("../notebooks/05_Genie_Agent", sql_args), ("./Build_Genie_Agent", py_args),
         ("../notebooks/06_Governance", dict(sql_args, group_name=group_name))]
for nb, args in steps:
    t0 = time.time()
    dbutils.notebook.run(nb, 1800, args)
    print(f"✅ {nb} ({time.time() - t0:.0f}s)")

print(f"\nDashboard: {w.config.host}/dashboardsv3/{find_dashboard_id()}/published\n"
      f"Genie:     {w.config.host}/genie/rooms/{find_genie_space_id()}")
