# Databricks notebook source
# MAGIC %md
# MAGIC # Facilitator · Build the Policy Overview dashboard
# MAGIC Participants build this in the dashboard editor (`notebooks/06_AIBI_Dashboard`). This notebook creates (or updates)
# MAGIC the finished dashboard from `dashboards/policy_overview.lvdash.json`, points its datasets at the target schema, and
# MAGIC publishes it without embedded credentials.

# COMMAND ----------

# MAGIC %pip install -q --upgrade "databricks-sdk>=0.60"

# COMMAND ----------

dbutils.library.restartPython()

# COMMAND ----------

# MAGIC %run ./_config

# COMMAND ----------

import base64
from databricks.sdk.service.dashboards import Dashboard
from databricks.sdk.service.workspace import ExportFormat

dash_path = f"{repo_root}/dashboards/policy_overview.lvdash.json"
try:
    spec = json.load(open(dash_path))
except Exception:   # in Git folders, .lvdash.json files are dashboard objects: read them through the export API
    spec = json.loads(base64.b64decode(
        w.workspace.export(dash_path.removeprefix("/Workspace"), format=ExportFormat.SOURCE).content))
for ds in spec["datasets"]:   # the file uses unqualified table names; point them at the target schema
    ds["catalog"], ds["schema"] = catalog, target_schema

body = Dashboard(display_name=dashboard_name, warehouse_id=warehouse_id,
                 serialized_dashboard=json.dumps(spec), parent_path=os.path.dirname(nb_path))
dashboard_id = find_dashboard_id()
if dashboard_id:
    w.lakeview.update(dashboard_id, dashboard=body)
else:
    dashboard_id = w.lakeview.create(dashboard=body).dashboard_id
w.lakeview.publish(dashboard_id, embed_credentials=False, warehouse_id=warehouse_id)
print(f"✅ Dashboard: {w.config.host}/dashboardsv3/{dashboard_id}/published")
