# Databricks notebook source
# MAGIC %md
# MAGIC # Run all steps (facilitator dry run)
# MAGIC Runs every participant SQL notebook in order and does the three UI steps for you: the ETL job (`Build_ETL_Job`),
# MAGIC the dashboard (`Build_Dashboard`) and the Genie agent (`Build_Genie_Agent`). Takes about 5 minutes.

# COMMAND ----------

# MAGIC %pip install -q --upgrade "databricks-sdk>=0.60"

# COMMAND ----------

dbutils.library.restartPython()

# COMMAND ----------

# MAGIC %run ./_config

# COMMAND ----------

fac_args = dict(nb_args, warehouse_id=warehouse_id or "")
steps = [("../notebooks/00_Setup", nb_args), ("../notebooks/01_Explore_Sources", nb_args),
         ("./Build_ETL_Job", fac_args),               # runs 02_Ruby_Silver_ETL → 03_Diamond_Gold as a job
         ("../notebooks/04_Metric_View", nb_args), ("../notebooks/05_Table_Descriptions", nb_args),
         ("../notebooks/06_AIBI_Dashboard", nb_args), ("./Build_Dashboard", fac_args),
         ("../notebooks/07_Genie_Agent", nb_args), ("./Build_Genie_Agent", fac_args)]
for nb, args in steps:
    t0 = time.time()
    dbutils.notebook.run(nb, 1800, args)
    print(f"✅ {nb} ({time.time() - t0:.0f}s)")

print(f"\nETL job:   {w.config.host}/jobs/{find_job_id()}\n"
      f"Dashboard: {w.config.host}/dashboardsv3/{find_dashboard_id()}/published\n"
      f"Genie:     {w.config.host}/genie/rooms/{find_genie_space_id()}")
