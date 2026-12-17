# Two Tables → Ruby → Diamond → Certified Metrics → Dashboard + Genie: step-by-step

**Audience:** report developers · **Duration:** 3.5 hours with 2 breaks · **Compute:** serverless notebooks + a serverless SQL warehouse · **Architecture:** [`docs/architecture.png`](docs/architecture.png)

Everything participants run is **SQL**. Each module is one SQL notebook: numbered steps, the SQL to run, and what to
do in the UI where SQL doesn't reach (the dashboard editor and the Genie editor).

The flow:
- **① Layered architecture:** union two tables into the **ruby** table, pare it down to 5 columns in the **diamond** table.
- **② After the table:** documentation, lineage and data quality.
- **③ Certified metric view:** the KPIs defined once in Unity Catalog.
- **④ AI/BI dashboard** for report developers.
- **⑤ Genie Agent** for business self-serve, on the same data.
- **⑥ Governance, sharing and access control.**

![Architecture](docs/architecture.png)

## What's in this repo

| Path | Who | What it is |
|---|---|---|
| `notebooks/00_Setup` … `06_Governance` | Participants | **One SQL notebook per module**, top to bottom |
| `notebooks/07_Cleanup` | Participants | Drop your schema at the end |
| `sql/01_explore_sources.sql`, `sql/03_metric_view.sql` | Participants | The same SQL for the SQL Editor, if you prefer it to notebooks |
| `dashboards/policy_overview.lvdash.json` | Participants | The finished dashboard (answer key) |
| `genie/instructions.md` | Participants | Genie instructions, example SQL and sample questions |
| `facilitator/Run_All` | Facilitator | Dry run: every SQL notebook in order, plus the dashboard and Genie Agent |
| `facilitator/Build_Dashboard`, `facilitator/Build_Genie_Agent` | Facilitator | Build the dashboard or the Genie Agent for someone who fell behind |

---

## Step 0 · Before the day (admins, about one week ahead)

**Account admin**
1. Attach the workspace to a Unity Catalog metastore.
2. Turn on **partner-powered AI features** at account and workspace level. Genie needs this.
3. Turn on **cross-Geo processing** if the workspace's Geo requires it for Genie.
4. Sync an Entra ID group for attendees and viewers into the **account**, e.g. `workshop-users`, and assign it to the workspace. Unity Catalog grants only accept account-level groups.

**Workspace admin**
5. Make sure **serverless notebooks** are available.
6. Make sure there's a **serverless (or pro) SQL warehouse**, and give the group `CAN USE` on it.
7. **Entitlements:** **Databricks SQL** for report developers (SQL Editor, dashboards, creating Genie Agents); **consumer access** or Databricks SQL for viewers.
8. **Unity Catalog grants:**
   - `USE CATALOG`, `USE SCHEMA` and `SELECT` on the source schema `onyx` (tables `annuity_policy`, `life_policy`);
   - `USE CATALOG` and `CREATE SCHEMA` on the **target** catalog, or pre-create a schema per attendee. The target can be a different catalog from the sources.
9. **Optional:** grant `ASSIGN` on the `system.certification_status` governed tag, so attendees can mark the metric view as certified.
10. Make this repo available in your Git provider. Attendees clone it as a **Git folder** and need Git credentials set under **Settings → Linked accounts**.

> **Not needed:** pipelines, Databricks Apps, or any separate BI tool.

**Source data**
- Two related tables, already sourced, in the **`onyx`** schema: `annuity_policy` and `life_policy`.
- They describe the same thing (a policy) with **different column names** and **different status values**. That's what the ruby table resolves.
- **Different column names in your copy?** Only the two `SELECT`s in Module 1 Step 2 change: map each column to the ruby names and adjust the status mapping. Everything after ruby stays the same.
- **No data yet?** `00_Setup` has an optional cell that creates about 3,000 annuity and 5,000 life policies, with inconsistent status spellings and a few rows with no policy number.

**Dry run (facilitator)**
1. Open `facilitator/Run_All` and set the widgets: the source catalog and schema (`onyx`), the target catalog and schema, `warehouse_id` and `group_name`.
2. Click **Run all**. It takes about 5 minutes and ends with links to the dashboard and the Genie Agent.
3. Open both and check that they agree, for example on in-force policies by product line.
4. Run `notebooks/07_Cleanup`, then delete the dashboard and the Genie Agent.

---

## 0:00 · Welcome & objectives (5 min)

Introductions and goals for the day. Check that everyone can log in, open the **SQL Editor**, and see the Git folder.

## 0:05 · Overview of Databricks (10 min)

| Platform area | What it does | Today |
|---|---|---|
| **Delta tables** | Governed tables you build and refresh with plain SQL, with constraints that protect every load | Module 1 |
| **Unity Catalog** | One governance layer: grants, row filters, column masks, lineage, audit, certified assets | Modules 2, 3 and 6 |
| **Metric views** | Business measures defined once in Unity Catalog and reused by dashboards, Genie and SQL | Module 3 |
| **Databricks SQL** | Serverless SQL warehouses, the SQL Editor and SQL notebooks | Modules 1–6 |
| **AI/BI dashboards** | Governed, shareable dashboards built into the workspace | Module 4 |
| **Genie** | Natural-language questions over governed data (Genie Agents and Genie One) | Module 5 |

End on the architecture diagram: **source → ruby → diamond**, then one diamond table feeding two surfaces.

**Every notebook starts the same way:** attach to **Serverless**, run the first cell, and type the same four widget
values: `source_catalog`, `source_schema` (`onyx`), `target_catalog`, `target_schema` (e.g. `policy_tables_jane`).

## 0:15 · Module 1 — Layered architecture: the ruby and diamond tables (30 min)

**Notebook:** `notebooks/01_Ruby_and_Diamond`

| Layer | Table | What it's for |
|---|---|---|
| Source | `annuity_policy`, `life_policy` | Already sourced. Left as they are |
| **Ruby** | `policy_ruby` | Both tables **unioned** into one table: shared column names, a `product_line` column, standardised status. Rows without a policy number are left out |
| **Diamond** | `policy_diamond` | Pared down to the **5 columns** reporting needs: `policy_number`, `product_line`, `policy_status`, `issue_date`, `premium_amount` |

1. **Look at the sources:** different column names (`policy_number` / `policy_no`, `contract_status` / `policy_status`), different status spellings, and a few rows with no policy number.
2. **Build ruby:** `CREATE OR REPLACE TABLE` with a comment on every column, then `INSERT INTO … SELECT … UNION ALL SELECT …`. Add two `CHECK` constraints (`known_status`, `positive_premium`) so a bad future load fails instead of corrupting reports.
3. **Build diamond:** the same pattern, 5 columns, `SELECT`ed from ruby.
4. **Check the layers:** 3,000 + 5,000 source rows → 7,972 in ruby and diamond (28 rows had no policy number).
5. **Keep it fresh:** the notebook *is* the refresh. **Schedule** it (e.g. daily at 06:00) and everything downstream always shows the latest data.

## 0:45 · Module 2 — What happens after you've built a table you like (20 min)

**Notebook:** `notebooks/02_After_the_Table`

1. **Documentation:** Catalog Explorer → `policy_diamond` → **Overview**. The comments came from Module 1's SQL; query them from `information_schema.columns`; try **AI generate** on ruby; `COMMENT ON TABLE` in SQL.
2. **Lineage:** the **Lineage** tab, down to column level, and the same in `system.access.table_lineage`.
3. **Data quality:** three checks that must return 0 (missing key, duplicate key, non-positive premium); the constraints in `SHOW TBLPROPERTIES`; then try an insert that breaks `positive_premium` and watch Delta reject it.

## 1:05 · Module 3 — The certified metric view (25 min)

**Notebook:** `notebooks/03_Metric_View`

1. **Why a metric view:** the overall in-force rate computed two ways (average of line rates 57.78% vs true rate 57.66%).
2. **Create `policy_metrics`:** `CREATE OR REPLACE VIEW … WITH METRICS LANGUAGE YAML`, or paste the same YAML in **Catalog → Create → Metric view**.
3. **Query it** with `MEASURE()`; with no `GROUP BY` you get the true overall rate.
4. **Extend it:** add `issue_quarter` and the filtered measure `in_force_premium`. Nothing downstream breaks.
5. **Certify it:** `ALTER VIEW policy_metrics SET TAGS ('system.certification_status' = 'certified')` (needs `ASSIGN` on the tag).

## 1:30 · Break (10 min)

## 1:40 · Module 4 — Build the AI/BI dashboard (50 min)

**Notebook:** `notebooks/04_AIBI_Dashboard` (the SQL to paste, and the final check)

1. **Dashboards → Create dashboard**, then **Data → Create from SQL** twice: *Policies (diamond)* and *Certified metrics*. The notebook prints both queries with your catalog and schema filled in.
2. Build the visuals: four counters, a monthly trend by product line, bars by status and product line, and the certified-metrics table.
3. Add `product_line` and `policy_status` filters connected to both datasets.
4. **Parameter exercise:** a cloned dataset with `WHERE issue_date >= :from_date` and a date-picker filter.
5. **Publish** with **embed credentials off**, **Share** with the group as **Can run**, copy the link.
6. **Check:** the notebook's last query shows the counters and the metric view agree.

**Fell behind?** Open `dashboards/policy_overview.lvdash.json` in the Git folder, set each dataset's catalog and schema, and publish. Or the facilitator runs `facilitator/Build_Dashboard`.

## 2:30 · Module 5 — Create the Genie Agent (30 min)

**Notebook:** `notebooks/05_Genie_Agent` (the text and SQL to paste, and queries to check Genie's answers)

1. **Genie → New**, add `policy_diamond` and `policy_metrics`, choose the serverless warehouse.
2. Paste the text instructions; add the two example SQL queries and the four sample questions.
3. Ask business-style questions, click **Show code**, and compare with the notebook's check queries and the dashboard.
4. **Monitoring:** review what was asked; turn a good answer into an instruction.

**Fell behind?** The facilitator runs `facilitator/Build_Genie_Agent`.

## 3:00 · Break (10 min)

## 3:10 · Module 6 — Governance, sharing & access control (20 min)

**Notebook:** `notebooks/06_Governance` (a fifth widget: `group_name`)

1. **Grants:** `USE CATALOG`, `USE SCHEMA`, and `SELECT` on **`policy_diamond` and `policy_metrics` only**; `SHOW GRANTS` shows the group on diamond and the metric view, not on ruby.
2. **Share** the dashboard and the Genie Agent as **Can run**.
3. **Embedded credentials:** off means each viewer's Unity Catalog permissions apply; Genie always uses the viewer's data access.
4. **Demo, different rows per viewer:** create `product_filter`, then `ALTER TABLE policy_diamond SET ROW FILTER product_filter ON (product_line)`. Group members now see only Life policies in the dashboard and Genie. `ALTER TABLE policy_diamond DROP ROW FILTER` undoes it.

Wrap up: two sources, two layers, one governed table, two surfaces, one set of numbers.

**Clean up:** run `notebooks/07_Cleanup`, then delete your dashboard and Genie Agent.

---

## Troubleshooting

| Symptom | Fix |
|---|---|
| *TABLE_OR_VIEW_NOT_FOUND* on a source | Check the `source_catalog` and `source_schema` widgets (`onyx`), and that you have `SELECT` on the sources. |
| *UNRESOLVED_COLUMN* in Module 1 Step 2 | Your source columns have different names. Map them in the two `SELECT`s. |
| `DELTA_VIOLATE_CONSTRAINT_WITH_VALUES` on `known_status` | A status value isn't in the mapping, so it became `Unknown`. Add the value to the `CASE` and run the cell again. |
| A widget value seems ignored | Widgets are per notebook. Type the same values at the top of each notebook. |
| `MEASURE` errors such as *cannot resolve* | Every measure from a metric view must be wrapped in `MEASURE(<name>)`. Dimensions are not. |
| Dashboard viewers see *Permission denied* | Embed credentials is off, so grant the viewer `SELECT` on `policy_diamond` and `policy_metrics`, or turn embedding on. |
| The Genie sidebar icon shows but Genie won't open | Partner-powered AI features are off (account admin). |
| `GRANT … TO workshop-users` fails with *PRINCIPAL_DOES_NOT_EXIST* | The group is workspace-local. Use an account-level group. |
| `SET TAGS ('system.certification_status' …)` is denied | You need `ASSIGN` on that governed tag. Skip it, or ask an admin. |
