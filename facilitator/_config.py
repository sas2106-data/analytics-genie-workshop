# Databricks notebook source
# MAGIC %md
# MAGIC # Facilitator settings (shared)
# MAGIC The facilitator notebooks start with `%run ./_config`. Use the same three values as the participant notebooks.

# COMMAND ----------

dbutils.widgets.text("catalog", "main", "1 · Catalog")
dbutils.widgets.text("source_schema", "onyx", "2 · Source schema")
dbutils.widgets.text("target_schema", "policy_tables", "3 · Target schema")
dbutils.widgets.text("warehouse_id", "", "4 · SQL warehouse ID (blank = first serverless)")

# COMMAND ----------

import json, os, re, time
from databricks.sdk import WorkspaceClient

w = WorkspaceClient()
me = w.current_user.me().user_name
suffix = re.sub(r"[^a-z0-9]", "-", me.split("@")[0].lower())[:16].strip("-")

catalog = dbutils.widgets.get("catalog").strip()
source_schema = dbutils.widgets.get("source_schema").strip()
target_schema = dbutils.widgets.get("target_schema").strip()
warehouse_id = dbutils.widgets.get("warehouse_id").strip() or next(
    (wh.id for wh in w.warehouses.list() if wh.enable_serverless_compute), None)
gold = f"{catalog}.{target_schema}"
nb_args = {"catalog": catalog, "source_schema": source_schema, "target_schema": target_schema}

nb_path = dbutils.notebook.entry_point.getDbutils().notebook().getContext().notebookPath().get()
repo_root = os.path.dirname(os.path.dirname(nb_path))
repo_root = repo_root if repo_root.startswith("/Workspace") else f"/Workspace{repo_root}"

job_name = f"Policy ETL ({suffix})"
dashboard_name = f"Policy Overview ({suffix})"
genie_title = f"Policies — Genie ({suffix})"

def find_job_id():
    return next((j.job_id for j in w.jobs.list(name=job_name)), None)

def find_dashboard_id():
    return next((d.dashboard_id for d in w.lakeview.list() if d.display_name == dashboard_name), None)

def find_genie_space_id():
    spaces = w.api_client.do("GET", "/api/2.0/genie/spaces").get("spaces", [])
    return next((s["space_id"] for s in spaces if s.get("title") == genie_title), None)

print(f"you:       {me}\nsources:   {catalog}.{source_schema}\ntarget:    {gold}\nwarehouse: {warehouse_id}\n"
      f"job:       {job_name}\ndashboard: {dashboard_name}\ngenie:     {genie_title}")
