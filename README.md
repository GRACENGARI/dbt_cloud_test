# Olist E-commerce Analytics: dbt Cloud + BigQuery + Lightdash

![dbt Cloud](https://img.shields.io/badge/dbt-Cloud-FF694B?logo=dbt&logoColor=white)
![BigQuery](https://img.shields.io/badge/Warehouse-BigQuery-4285F4?logo=googlebigquery&logoColor=white)
![Lightdash](https://github.com/GRACENGARI/olist-ecommerce-analytics/blob/main/slack-image-notification--sdYydVGvHtbBw9v24sR6.png)
![CI](https://img.shields.io/badge/CI-dbt%20Cloud%20on%20PR-brightgreen)
![Tests](https://img.shields.io/badge/dbt%20tests-69%20passing-success)

An end-to-end analytics engineering project built on the **Olist Brazilian e-commerce dataset**. Raw CSVs are loaded into BigQuery, then transformed with dbt Cloud through staging, intermediate and mart layers into a star schema. A semantic layer (MetricFlow) exposes business metrics, and CI/CD runs automatically with no manual steps. A Lightdash dashboard on top of the dbt models presents sales performance.

---

## Table of contents
1. [Project overview](#project-overview)
2. [Architecture](#architecture)
3. [Data model](#data-model)
4. [Lineage](#lineage)
5. [Semantic layer and metrics](#semantic-layer-and-metrics)
6. [Sales dashboard](#sales-dashboard-lightdash)
7. [Testing and data quality](#testing-and-data-quality)
8. [CI/CD](#cicd)
9. [Git workflow](#git-workflow)
10. [Project structure](#project-structure)
11. [How to run](#how-to-run)
12. [Author](#author)

---

## Project overview

| | |
|---|---|
| **Dataset** | Olist Brazilian e-commerce (Kaggle), 9 raw tables |
| **Warehouse** | Google BigQuery (`olist_raw` dataset for raw data) |
| **Transformation** | dbt Cloud (dbt version: Latest) |
| **Version control** | GitHub, one branch per layer, merged to `main` by pull request |
| **Dashboard** | Lightdash |
| **Orchestration** | dbt Cloud jobs: scheduled deploy plus CI on pull requests |
| **Goal** | Turn normalized transactional data into analytics-ready facts, dimensions and governed metrics |

---

## Architecture

```mermaid
flowchart LR
    A[Olist CSVs<br/>Kaggle] --> B[(BigQuery<br/>olist_raw)]
    B --> C[Staging<br/>stg_olist_*]
    C --> D[Intermediate<br/>int_*]
    D --> E[Marts<br/>fct_* and dim_*]
    E --> F[Semantic layer<br/>MetricFlow metrics]
    G[GitHub PR] -->|triggers| H[CI_Check job]
    I[Cron 06:00 EAT] -->|triggers| J[Production_Build job]
    E --> K[(BigQuery prod)]
    F --> L[Lightdash<br/>sales dashboard]
```

---

## Data model

### Source schema (raw Olist)
The raw data is normalized across 9 tables: orders, order_items, order_payments, order_reviews, customers, sellers, products, product_category and geolocation.

### Mart star schema
The marts reshape this into a star schema: two fact tables and three dimensions.

![Mart ERD](erd%20marts%20.png)



### Layers

| Layer | Purpose | Models |
|---|---|---|
| **Staging** | 1:1 with sources: rename, cast, clean | `stg_olist__orders`, `stg_olist__order_items`, `stg_olist__order_payments`, `stg_olist__order_reviews`, `stg_olist__customers`, `stg_olist__sellers`, `stg_olist__products`, `stg_olist__product_category`, `stg_olist__geolocation` |
| **Intermediate** | Joins and business logic | `int_order_items_enriched`, `int_order_payments_agg`, `int_order_reviews_agg`, `int_orders_enriched` |
| **Marts** | Analytics-ready facts and dimensions | `fct_orders`, `fct_order_items`, `dim_customers`, `dim_products`, `dim_sellers`, |

---

## Lineage

Full DAG from raw sources through staging, intermediate and marts to the semantic model and its metrics.

![dbt lineage graph](updated%20DAG.png)




---

## Semantic layer and metrics



| Metric | What it measures |
|---|---|
| `total_revenue` | Sum of item prices |
| `total_freight` | Sum of freight value |
| `order_count` | Number of orders |
| `item_count` | Number of items sold |
| `avg_item_price` | Average item price |
| `max_item_price` | Highest item price |
| `total_customers` | Unique customers |
| `repeat_customers` | Customers with more than one order |
| `total_lifetime_value` | Sum of customer lifetime value |
| `avg_lifetime_value` | Average lifetime value per customer |
| `repeat_customer_rate` | Share of customers who ordered more than once |
| `average_order_value` | Revenue divided by orders |
| `cumulative_revenue` | Running total of revenue over time |

Defining metrics once means every dashboard and query uses the same business definitions.

---

## Sales dashboard (Lightdash)

I built this dashboard in Lightdash on top of my dbt models, using the Olist e-commerce data.

![Olist Sales Overview](slack-image-notification--sdYydVGvHtbBw9v24sR6.png)

**It shows** (January 2017 to August 2018):
- Total revenue, order count and average order value
- Monthly revenue, orders and freight
- Top 10 sellers by revenue

---

## Testing and data quality

- The latest `dbt test` run passed **69 of 69** tests, with 0 warnings and 0 errors.
- Tests cover keys (`unique`, `not_null`) and relationships between staging, intermediate and mart models.
<!-- TODO: add singular tests, accepted_values tests or dbt_utils/dbt_expectations tests if used -->

<!-- TODO: add a "Snapshots" section here: which tables are snapshotted, the strategy (timestamp/check) and the unique key -->

<!-- TODO: add a "Model contracts" section here: which models enforce contracts, with a short yml example -->

---

## CI/CD

Two dbt Cloud jobs run with no human intervention.

| Job | Type | Trigger | Command |
|---|---|---|---|
| `CI_Check` | Continuous integration | Every pull request | `dbt build --select state:modified+` |
| `Production_Build` | Deploy | Daily at 06:00 EAT (`0 3 * * *` UTC) | `dbt build` |

**How it works**
1. A pull request opens against `main`.
2. `CI_Check` builds and tests only the changed models and their downstream dependencies in a temporary PR schema, and reports pass or fail on the PR.
3. After the merge, `Production_Build` deploys `main` to the production environment (`dbt_prod`) on its next scheduled run.

<!-- Add screenshots: docs/images/ci_check_pr.png and docs/images/production_build_run.png -->
<!-- ![CI check on pull request](docs/images/ci_check_pr.png) -->
<!-- ![Scheduled production run](docs/images/production_build_run.png) -->

---

## Git workflow

- `main` is the production branch.
- Work happens on one branch per layer (staging, intermediate, marts, semantic layer, CI/CD), each merged through a pull request.
- Every PR is validated by `CI_Check` before merging.

---

## Project structure

```
dbt_cloud_test/
├── analyses/
├── macros/
├── models/
│   ├── staging/         # stg_olist_*
│   ├── intermediate/    # int_*
│   ├── marts/           # fct_*, dim_*, semantic models and metrics
│   └── overview.md      # docs landing page
├── seeds/
├── snapshots/
├── tests/
├── docs/images/         # README images
├── dbt_project.yml
├── packages.yml
└── README.md
```

---

## How to run

**In dbt Cloud **
1. Connect the BigQuery project and this GitHub repo to a dbt Cloud project.
2. Load the 9 Olist CSVs into a BigQuery dataset named `olist_raw`.
3. In the dbt Cloud IDE, run:
   ```bash
   dbt deps
   dbt build
   ```
4. To generate docs and lineage: `dbt docs generate`.

---

## Author

**Grace Ngari**:
GitHub: [@GRACENGARI](https://github.com/GRACENGARI)