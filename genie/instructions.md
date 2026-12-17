# Genie agent: instructions, example SQL and sample questions

Used in `notebooks/07_Genie_Agent` (and by `facilitator/Build_Genie_Agent`).

## Data

| Object | What it is |
|---|---|
| `policy_metrics` | Certified metric view on the ruby (silver) table: `total_policies`, `in_force_policies`, `in_force_rate`, `total_premium`, `in_force_premium`, `avg_premium`. Query measures with `MEASURE()`. |
| `diamond_policy_kpis` | Gold: policy count, in-force count and premium by product line and status |
| `diamond_monthly_issuance` | Gold: policies issued and premium per issue month and product line |
| `diamond_channel_mix` | Gold: policies, premium and premium share by product line and distribution channel |

## Text instructions

```
You answer questions about annuity and life insurance policies.
- Prefer the certified metric view policy_metrics; use MEASURE(<measure>) and GROUP BY the dimensions asked for.
- "In force" or "active" means policy_status = 'In force'. "In-force rate" or "persistency" is in_force_rate.
- Premium is premium_amount: single premium for annuities, annualised planned premium for life.
- For trends by month use diamond_monthly_issuance; for channels use diamond_channel_mix.
- Show rates as percentages with one decimal and amounts in USD with no decimals.
```

## Example SQL

**How many policies are in force by product line?**
```sql
SELECT product_line, MEASURE(in_force_policies) AS in_force_policies, MEASURE(total_policies) AS total_policies
FROM <catalog>.<target_schema>.policy_metrics GROUP BY ALL ORDER BY in_force_policies DESC
```

**What is the in-force rate by product line and issue year?**
```sql
SELECT product_line, issue_year, ROUND(100 * MEASURE(in_force_rate), 1) AS in_force_pct
FROM <catalog>.<target_schema>.policy_metrics GROUP BY ALL ORDER BY product_line, issue_year
```

## Sample questions

- How many policies are in force by product line?
- What is the in-force rate by product line and issue year?
- Which channel brings the most annuity premium?
