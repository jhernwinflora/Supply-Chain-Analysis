# 🚚 DataCo Global Supply Chain & Operations Analytics

[![Python](https://img.shields.io/badge/Python-Pandas%20%7C%20SQLAlchemy-blue.svg)](https://www.python.org/)
[![SQL](https://img.shields.io/badge/SQL-MySQL-orange.svg)](https://www.mysql.com/)
[![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-yellow.svg)](https://powerbi.microsoft.com/)
[![Status](https://img.shields.io/badge/Status-Complete-success.svg)]()

## 📌 Project Overview & Business Problem
Global supply chain and retail operations generate massive transactional logs across orders, fulfillment tiers, payment channels, and international shipping routes, yet operational bottlenecks—such as chronic late deliveries, order cancellations, and suspected fraud—frequently erode margins behind headline sales figures. This project delivers an end-to-end analytics solution analyzing **180,519 raw transactional records** (cleaned to **180,516 rows** spanning **2015–2018**) from DataCo Global. The objective is to evaluate revenue realization, audit product and regional performance, pinpoint SLA delivery bottlenecks, and uncover fraud/cancellation risk drivers to guide data-backed operational improvements.

---

## 🎯 Project Objectives & Analytical Questions
1. **Revenue Realization & Payment Mix**: How much net revenue is realized (`Complete`/`Closed`) vs. in-pipeline (`Pending`/`Processing`) vs. lost/at-risk (`Cancelled`/`Suspected Fraud`), and how do customer segments and payment methods contribute to total volume?
2. **Product & Geographic Performance**: Which departments, categories, and top products drive net revenue and unit volume, and how do global markets and regions compare across cross-border fulfillment routes?
3. **Supply Chain & SLA Efficiency**: What percentage of shipments experience late delivery risk across shipping modes (`First Class`, `Second Class`, `Same Day`, `Standard Class`), and how do actual vs. scheduled transit days compare?
4. **Seasonality, Customer Retention & Risk**: How do ordering peaks behave across years, months, and days of the week, and how do repeat vs. one-time buyers and fraud/cancellation anomalies impact profitability?

---

## 🛠️ Tools & Technologies Used
- **Python (`pandas`, `numpy`, `sqlalchemy`, `pymysql`)**: Data inspection, column/category standardization, PII/null pruning, datetime parsing, and automated MySQL table ingestion.
- **MySQL**: Analytical querying (`CASE` revenue roll-ups, CTEs, window functions `RANK()` and `LAG()`, cohort aggregations) and creation of the 30-column reporting view `vw_powerbi_supply_chain`.
- **Microsoft Power BI**: 6-page widescreen interactive dashboard (`Executive Overview`, `Product & Merchandising`, `Global Market & Geography`, `Supply Chain & Logistics`, `Seasonality & Ordering Patterns`, and `Customer & Risk Analysis`) with collapsible filter panels, slicers, and dynamic metric breakdowns.
- **Git & GitHub**: Version control and portfolio documentation.

---

## 📊 Dataset Description
The analysis uses the DataCo Global Supply Chain transactional dataset (`2015-01-01` to `2018-01-31`):
- **[DataCoSupplyChainDataset.csv](./DataCoSupplyChainDataset.csv) (180,519 raw rows × 53 columns → 180,516 cleaned rows × 49 columns)**: Transaction-level order, customer, product, geographic, financial, and shipping records covering **20,649 unique customers**, **65,749 unique orders**, and **384,076 total units sold**.

---

## 🔄 Project Workflow
```mermaid
graph TD
    A[Raw CSV: DataCoSupplyChainDataset.csv<br/>180,519 rows x 53 cols] -->|Python Cleaning & Standardization| B[Cleaned DataFrame<br/>180,516 rows x 49 cols]
    B -->|SQLAlchemy Ingestion| C[(MySQL Database:<br/>dataco_supply_chain)]
    C -->|Exploratory & Business Queries| D[Analytical Query Insights]
    C -->|Curated Semantic Layer:<br/>vw_powerbi_supply_chain| E[Power BI 6-Page Dashboard]
    D --> F[Actionable Business Insights & Recommendations]
    E --> F
