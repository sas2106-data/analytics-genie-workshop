# Databricks notebook source
# MAGIC %md
# MAGIC # Facilitator · Build the Genie agent
# MAGIC Participants build this in the Genie editor (`notebooks/07_Genie_Agent`). This notebook creates (or updates) the
# MAGIC same agent: the metric view and the three gold tables, the text instructions, example SQL and sample questions.

# COMMAND ----------

# MAGIC %pip install -q --upgrade "databricks-sdk>=0.60"

# COMMAND ----------

dbutils.library.restartPython()

# COMMAND ----------

# MAGIC %run ./_config

# COMMAND ----------

description = "Ask about policy counts, in-force rate and premium by product line, status, channel and issue month."
text_instructions = """You answer questions about annuity and life insurance policies.
- Prefer the certified metric view policy_metrics; use MEASURE(<measure>) and GROUP BY the dimensions asked for.
- "In force" or "active" means policy_status = 'In force'. "In-force rate" or "persistency" is in_force_rate.
- Premium is premium_amount: single premium for annuities, annualised planned premium for life.
- For trends by month use diamond_monthly_issuance; for channels use diamond_channel_mix.
- Show rates as percentages with one decimal and amounts in USD with no decimals."""
example_sql = {
    "How many policies are in force by product line?":
        f"SELECT product_line, MEASURE(in_force_policies) AS in_force_policies, MEASURE(total_policies) AS total_policies\n"
        f"FROM {gold}.policy_metrics GROUP BY ALL ORDER BY in_force_policies DESC",
    "What is the in-force rate by product line and issue year?":
        f"SELECT product_line, issue_year, ROUND(100 * MEASURE(in_force_rate), 1) AS in_force_pct\n"
        f"FROM {gold}.policy_metrics GROUP BY ALL ORDER BY product_line, issue_year",
}
sample_questions = list(example_sql) + ["Which channel brings the most annuity premium?"]
tables = {
    "policy_metrics": "Certified metric view on the ruby (silver) table: total_policies, in_force_policies, in_force_rate, "
                      "total_premium, in_force_premium, avg_premium. Query measures with MEASURE().",
    "diamond_policy_kpis": "Gold: policy count, in-force count and premium by product line and status.",
    "diamond_monthly_issuance": "Gold: policies issued and premium per issue month and product line.",
    "diamond_channel_mix": "Gold: policies, premium and premium share by product line and distribution channel.",
}

nid = iter(f"{i:032x}" for i in range(1, 100))   # Genie needs 32-hex ids, sorted within each list
space = {
    "version": 2,
    "config": {"sample_questions": [{"id": next(nid), "question": [q]} for q in sample_questions]},
    "data_sources": {"tables": sorted([{"identifier": f"{gold}.{t}", "description": [d]} for t, d in tables.items()],
                                      key=lambda x: x["identifier"])},
    "instructions": {
        "text_instructions": [{"id": next(nid), "content": [text_instructions]}],
        "example_question_sqls": [{"id": next(nid), "question": [q], "sql": [s]} for q, s in example_sql.items()]},
}
body = {"title": genie_title, "description": description, "warehouse_id": warehouse_id, "serialized_space": json.dumps(space)}
space_id = find_genie_space_id()
if space_id:
    w.api_client.do("PATCH", f"/api/2.0/genie/spaces/{space_id}", body=body)
else:
    space_id = w.api_client.do("POST", "/api/2.0/genie/spaces", body=body)["space_id"]
print(f"✅ Genie agent: {w.config.host}/genie/rooms/{space_id}")
