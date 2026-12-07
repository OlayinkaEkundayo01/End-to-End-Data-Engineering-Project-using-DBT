# E-Commerce Analytics with dbt (Medallion Architecture)

A dbt project that turns raw e-commerce sales data into a clean, analytics-ready star schema using a **bronze → silver → gold** medallion layout.

## Overview

Raw transactions are loaded from a CSV seed, lightly staged, cleaned and de-duplicated, then modelled into dimension and fact tables ready for BI tools or ad-hoc SQL analysis.

```
ecommerce_sales.csv (seed)
        │
        ▼
   🥉 Bronze  ── br_ecommerce_sales   (view)   raw passthrough
        │
        ▼
   🥈 Silver  ── sl_ecommerce_sales   (table)  cleaned + de-duplicated
        │
        ▼
   🥇 Gold    ── dim_customer, dim_product, fact_order   (tables)
```

## Tech Stack

- **dbt Core**: transformations, dependency management, testing
- **Docker / Docker Compose**: local database environment
- **SQL**: PostgreSQL-style syntax (e.g. `::NUMERIC` casts)

## Project Structure

```
e-comm/
├── data-source/              # Source data files
├── docker-compose.yml        # Local database container
└── dbt_project/
    └── dbt_ecomm/
        ├── dbt_project.yml
        ├── seeds/
        │   └── ecommerce_sales.csv
        ├── models/
        │   ├── bronze/
        │   │   └── br_ecommerce_sales.sql
        │   ├── silver/
        │   │   └── sl_ecommerce_sales.sql
        │   └── gold/
        │       ├── dim_customer.sql
        │       ├── dim_product.sql
        │       └── fact_order.sql
        ├── analyses/
        ├── macros/
        ├── snapshots/
        └── tests/
```

## Data Models

### 🥉 Bronze: `br_ecommerce_sales` (view)
A direct `SELECT *` over the `ecommerce_sales` seed. No transformations, so the raw data stays traceable.

### 🥈 Silver: `sl_ecommerce_sales` (table)
Applies cleaning and business rules:

| Rule | Treatment |
|---|---|
| `order_date` | Cast to `DATE`; rows with future dates are removed |
| `customer_id` | Rows with a null `customer_id` are removed |
| `country` | Kept only if in `US, UK, IN, DE, FR, CA, AU`; otherwise set to `'Unknown'` |
| `quantity` | Values ≤ 0 are replaced with `1` |
| `price` | Values ≤ 0 are replaced with `0` |
| Duplicate transactions | One row kept per `transaction_id` (most recent `order_date`) |
| Customer de-duplication | One row kept per `customer_id` (latest `order_date`, with `transaction_id` as tie-breaker) |

### 🥇 Gold

| Model | Grain | Description |
|---|---|---|
| `dim_customer` | One row per customer | `customer_id`, `customer_name`, `country` |
| `dim_product` | One row per product | `product_id`, `product_category` |
| `fact_order` | One row per transaction | `transaction_id`, `customer_id`, `product_id`, `order_date`, `quantity`, `price`, `total_amount` (`quantity × price`, rounded to 2 dp), `order_status` |

## Getting Started

### Prerequisites
- Docker & Docker Compose
- Python 3.9+ with `dbt-core` and the adapter for your database (e.g. `dbt-postgres`)

### Setup

```bash
# 1. Clone the repository
git clone https://github.com/OlayinkaEkundayo01/e-comm.git
cd e-comm

# 2. Start the database
docker compose up -d

# 3. Install dbt
pip install dbt-core dbt-postgres

# 4. Configure your connection in ~/.dbt/profiles.yml
#    (profile name must match the one in dbt_project.yml)

# 5. Run the project
cd dbt_project/dbt_ecomm
dbt debug      # verify the connection
dbt seed       # load ecommerce_sales.csv
dbt run        # build bronze → silver → gold
dbt test       # run data tests
```

To build a single layer:

```bash
dbt run --select bronze
dbt run --select silver
dbt run --select gold
```

### Documentation

```bash
dbt docs generate
dbt docs serve
```

## Example Query

```sql
-- Revenue by country
select
    c.country,
    round(sum(f.total_amount), 2) as revenue
from fact_order f
join dim_customer c using (customer_id)
group by c.country
order by revenue desc;
```

## Roadmap

- [ ] Add `schema.yml` tests (`unique`, `not_null`, `relationships`)
- [ ] Add a `dim_date` dimension
- [ ] Add source freshness and documentation descriptions
- [ ] Add CI to run `dbt build` on pull requests

## Author

**Olayinka Ekundayo**
- GitHub: [OlayinkaEkundayo01](https://github.com/OlayinkaEkundayo01)
- LinkedIn: [olayinka-ekundayo](https://linkedin.com/in/olayinka-ekundayo-3b149094)
- Email: olayinkaekundayo2@gmail.com
