# Databricks notebook source
# MAGIC %md
# MAGIC # Facilitator · Build the ETL job
# MAGIC Participants create this job in the UI (`notebooks/02_Ruby_Silver_ETL`, Step 4). This notebook creates (or updates)
# MAGIC the same job, two tasks on serverless: `ruby_silver` → `diamond_gold`, runs it, and waits.

# COMMAND ----------

# MAGIC %pip install -q --upgrade "databricks-sdk>=0.60"

# COMMAND ----------

dbutils.library.restartPython()

# COMMAND ----------

# MAGIC %run ./_config

# COMMAND ----------

from databricks.sdk.service import jobs

def task(key, notebook, depends=None):
    return jobs.Task(task_key=key, depends_on=[jobs.TaskDependency(task_key=depends)] if depends else None,
                     notebook_task=jobs.NotebookTask(notebook_path=f"{repo_root}/notebooks/{notebook}",
                                                     source=jobs.Source.WORKSPACE))

settings = dict(name=job_name,
                tasks=[task("ruby_silver", "02_Ruby_Silver_ETL"), task("diamond_gold", "03_Diamond_Gold", "ruby_silver")],
                parameters=[jobs.JobParameterDefinition(name=k, default=v) for k, v in nb_args.items()])
job_id = find_job_id()
if job_id:
    w.jobs.reset(job_id, new_settings=jobs.JobSettings(**settings))
else:
    job_id = w.jobs.create(**settings).job_id
print(f"Job: {w.config.host}/jobs/{job_id}")

run = w.jobs.run_now(job_id).result()
print("Run:", run.state.result_state.value, run.run_page_url)
assert run.state.result_state == jobs.RunResultState.SUCCESS
