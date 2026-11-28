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
```

--- 

## 🧹 Data Cleaning & Preparation (Python)
**[dataco_supply_chain_analysis.ipynb](./dataco_supply_chain_analysis.ipynb)**
```python
# 1. Standardizing column names
df.columns = df.columns.str.lower().str.strip().str.replace(' ', '_')

# 2. # Rename columns using a dictionary
df = df.rename(columns={
    'type': 'payment_type',
    'days_for_shipment_(scheduled)': 'scheduled_shipping_days',
    'days_for_shipping_(real)': 'actual_shipping_days'
})

# 3. Standardize payment type values in 'payment_type'
df['payment_type'] = df['payment_type'].replace({
    'DEBIT': 'Debit',
    'CREDIT': 'Credit',
    'CASH': 'Cash',
    'PAYMENT': 'Payment',
    'TRANSFER': 'Transfer'
})

# 4. Standardize all 9 order_status values 
df['order_status'] = df['order_status'].replace({
    'CANCELED': 'Cancelled',
    'CLOSED': 'Closed',
    'COMPLETE': 'Complete',
    'ON_HOLD': 'On Hold',
    'PAYMENT_REVIEW': 'Payment Review',
    'PENDING': 'Pending',
    'PENDING_PAYMENT': 'Pending Payment',
    'PROCESSING': 'Processing',
    'SUSPECTED_FRAUD': 'Suspected Fraud',
})

# 5. Standardize delivery_status value
df['delivery_status'] = df['delivery_status'].replace({
    'Shipping canceled': 'Shipping cancelled'
})

# 6. Drop 'product_description', 'product_status','customer_email', and 'customer_password'
df = df.drop(columns=['product_description', 'product_status', 'customer_email', 'customer_password'])

# 7. Replace 'EE. UU.' with 'United States' in the customer_country column
df['customer_country'] = df['customer_country'].replace('EE. UU.', 'Estados Unidos')

# 8. Fill missing values in 'order_zipcode' and customer_lname correctly
df['order_zipcode'] = df['order_zipcode'].fillna('Unknown')
df['customer_lname'] = df['customer_lname'].fillna('Unknown')

# 9. Handle customer_zipcode (drop the 3 missing rows instead of dropping the whole column)
df = df.dropna(subset=['customer_zipcode'])

# 10. Verify it worked by checking df.head() on the whole dataframe
print(df.shape)
df.head
```

## IMPORTING THE CLEANED DATASET TO MYSQL
```python
from sqlalchemy import create_engine

# 1. MySQL connection parameters (using your configured credentials)
username = "root"
password = "jjflora08"
host = "localhost"
port = "3306"
database = "dataco_supply_chain"

# 2. Create the SQLAlchemy engine
engine = create_engine(f"mysql+pymysql://root:jjflora08@localhost:3306/dataco_supply_chain")

# 3. Write your DataFrame to MySQL (replace 'df' with your actual cleaned dataframe variable name if different)
# Make sure index=False is included so pandas doesn't add an extra unnamed index column to your SQL table
df.to_sql("dataco_supply_chain", engine, if_exists="replace", index=False)
```

--- 

## 💻 SQL Analysis & Core Queries
**[dataco_supply_chain_analysis.sql](./dataco_supply_chain_analysis.sql)**
```sql
-- 1. EXECUTIVE ROLL-UP: Realized vs. Pipeline vs. Lost/At-Risk Revenue
SELECT 
    CASE 
        WHEN UPPER(order_status) IN ('COMPLETE', 'CLOSED') THEN '1. Realized Revenue (Completed/Closed)'
        WHEN UPPER(order_status) IN ('PENDING_PAYMENT', 'PENDING PAYMENT', 'PROCESSING', 'PENDING', 'ON_HOLD', 'ON HOLD', 'PAYMENT_REVIEW', 'PAYMENT REVIEW') THEN '2. In-Pipeline / Pending Revenue'
        WHEN UPPER(order_status) IN ('CANCELED', 'CANCELLED', 'SUSPECTED_FRAUD', 'SUSPECTED FRAUD') THEN '3. At-Risk / Lost Revenue (Canceled/Fraud)'
    END AS revenue_bucket,
    ROUND(SUM(order_item_total), 2) AS net_revenue,
    ROUND(SUM(order_item_total) * 100.0 / SUM(SUM(order_item_total)) OVER (), 2) AS revenue_pct
FROM dataco_supply_chain
GROUP BY revenue_bucket
ORDER BY revenue_bucket ASC;

-- 2. CORE KPIs: Customers, Orders, Line Items, Gross Sales, Net Revenue & Profit
SELECT
    COUNT(DISTINCT customer_id) AS total_unique_customers,
    COUNT(DISTINCT order_id) AS total_unique_orders,
    COUNT(order_item_id) AS total_line_items,
    ROUND(SUM(sales), 2) AS total_gross_sales,
    ROUND(SUM(order_item_total), 2) AS total_net_revenue,
    ROUND(SUM(order_profit_per_order), 2) AS total_profit
FROM dataco_supply_chain;

-- 3. CUSTOMER SEGMENTATION & AVERAGE ORDER VALUE (AOV)
SELECT 
    customer_segment,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(SUM(order_item_total), 2) AS net_revenue,
    ROUND(SUM(order_item_total) * 100.0 / SUM(SUM(order_item_total)) OVER (), 2) AS revenue_share_pct,
    ROUND(SUM(order_item_total) / COUNT(DISTINCT order_id), 2) AS average_order_value
FROM dataco_supply_chain
GROUP BY customer_segment
ORDER BY net_revenue DESC;

-- 4. GLOBAL MARKETS & REGIONAL PERFORMANCE TIERS (Window RANK())
WITH region_sales AS (
    SELECT 
        market,
        order_region,
        SUM(order_item_total) AS net_revenue,
        SUM(order_profit_per_order) AS total_profit,
        RANK() OVER (PARTITION BY market ORDER BY SUM(order_item_total) DESC) AS top_rank,
        RANK() OVER (PARTITION BY market ORDER BY SUM(order_item_total) ASC) AS bottom_rank
    FROM dataco_supply_chain
    GROUP BY market, order_region
)
SELECT 
    market,
    order_region,
    ROUND(net_revenue, 2) AS net_revenue,
    ROUND(total_profit, 2) AS total_profit,
    CASE WHEN top_rank = 1 THEN 'Top Region' ELSE 'Bottom Region' END AS performance_tier
FROM region_sales
WHERE top_rank = 1 OR bottom_rank = 1
ORDER BY market, net_revenue DESC;

-- 5. SUPPLY CHAIN SLA AUDIT: Scheduled vs. Actual Shipping Days & Late Risk Rate
SELECT 
    shipping_mode,
    COUNT(order_item_id) AS total_shipments,
    ROUND(AVG(scheduled_shipping_days), 2) AS avg_scheduled_days,
    ROUND(AVG(actual_shipping_days), 2) AS avg_actual_days,
    ROUND(AVG(actual_shipping_days - scheduled_shipping_days), 2) AS avg_variance_days,
    ROUND(AVG(late_delivery_risk) * 100, 2) AS late_delivery_rate_pct
FROM dataco_supply_chain
GROUP BY shipping_mode
ORDER BY late_delivery_rate_pct DESC;

-- 6. COHORT ANALYSIS: One-Time vs. Repeat Buyers (2+ Orders)
WITH customersummary AS (
    SELECT 
        customer_id,
        COUNT(DISTINCT order_id) AS order_count,
        SUM(order_item_total) AS total_revenue,
        SUM(order_profit_per_order) AS total_profit
    FROM dataco_supply_chain
    GROUP BY customer_id
)
SELECT 
    CASE WHEN order_count = 1 THEN 'One-Time Buyer' ELSE 'Repeat Buyer (2+ Orders)' END AS buyer_type,
    COUNT(customer_id) AS customer_count,
    ROUND(COUNT(customer_id) * 100.0 / SUM(COUNT(customer_id)) OVER (), 2) AS customer_share_pct,
    ROUND(AVG(order_count), 2) AS avg_orders_per_customer,
    ROUND(AVG(total_profit), 2) AS avg_lifetime_profit
FROM customersummary
GROUP BY buyer_type;

-- 7. SEMANTIC REPORTING VIEW FOR POWER BI
DROP VIEW IF EXISTS vw_powerbi_supply_chain;
CREATE VIEW vw_powerbi_supply_chain AS
SELECT 
    order_id, order_item_id, customer_id,
    CONCAT(customer_fname, ' ', customer_lname) AS customer_name,
    customer_segment, customer_country, customer_state, customer_city,
    `order_date_(dateorders)` AS order_date_dateorders,
    `shipping_date_(dateorders)` AS shipping_date_date_orders,
    sales, order_item_total, order_item_discount, order_item_discount_rate,
    order_item_quantity, order_profit_per_order, order_item_profit_ratio,
    product_name, category_name, department_name,
    market, order_region, order_country,
    shipping_mode, delivery_status, late_delivery_risk,
    actual_shipping_days, scheduled_shipping_days,
    order_status, type AS payment_type
FROM dataco_supply_chain;
```

---

## 📈 Power BI Dashboard Preview
**[dataco_supply_chain_dax_and_dashboard.pbix](./dataco_supply_chain_dax_and_dashboard.pbix)**
* Interactivity & NavigationLeft-Hand Navigation Rail: Provides seamless switching across all six analytical views (Executive Overview, Product & Merchandising, Global Market & Geography, Supply Chain & Logistics, Seasonality & Ordering Patterns, and Customer & Risk Analysis).   

* Collapsible Slicer Panel & Reset Action: Users can filter dynamically by Year, Revenue Type, Market, Customer Segment, and additional attributes, or click Reset Filters to return to the global baseline.

<img width="891" height="498" alt="image" src="https://github.com/user-attachments/assets/fd53a624-4151-4fe3-b7c1-49d0300a731d" />
<img width="890" height="499" alt="image" src="https://github.com/user-attachments/assets/7fd63765-d237-4609-abad-7f54ef8ad80c" />
<img width="887" height="496" alt="image" src="https://github.com/user-attachments/assets/3ddc086a-3b2c-4a13-904d-db01b7169ac5" />
<img width="892" height="498" alt="image" src="https://github.com/user-attachments/assets/42428a7d-5982-4b62-be44-06c1e72b9465" />
<img width="888" height="496" alt="image" src="https://github.com/user-attachments/assets/af2e780c-fbfc-4d88-888b-91ac6447d781" />
<img width="891" height="500" alt="image" src="https://github.com/user-attachments/assets/2310846b-0585-4753-bca7-981d4d96bf91" />

---

## 🔍 Key Findings & Insights
This 6-page Power BI solution provides an end-to-end operational and commercial view of DataCo Global (2015–2018). Across 65,749 unique orders and 20,649 customers, the business generated $36.78M in Gross Potential Revenue, $33.05M in Possible Net Revenue, and $3.97M in Possible Profit across 384,076 total units sold.

**1. Executive Revenue Realization & Segment Mix**
* **High In-Pipeline & At-Risk Exposure**: Out of $33.05M in net revenue, $14.48M is fully realized (Complete/Closed), while $17.17M sits in pipeline/pending statuses and $1.41M is tied up in canceled or suspected fraud orders.
* 
* **Consumer & Transfer Dominance**: The Consumer segment generates $17.16M in net revenue (AOV $503.09), outpacing Corporate ($10.03M) and Home Office ($5.86M, AOV $497.54). By payment channel, Transfer ($12.64M, 38.24%) and Debit ($9.17M, 27.73%) account for nearly two-thirds of total volume.

**2. Product Merchandising & Global Market Concentration**
* **High-Ticket Leaders vs. High-Volume Staples**: Field & Stream Sportsman 16 Gun Fire Safe leads net revenue at $6.2M, whereas Perfect Fitness Perfect Rip Deck leads unit volume with 73,698 units sold.

* **Europe & LATAM Lead Global Markets**: Europe ($9.8M, led by Western Europe at $5.30M) and LATAM ($9.2M, led by Central America at $5.09M) represent the top revenue markets, ahead of Pacific Asia ($7.4M), USCA ($4.6M), and Africa ($2.1M).

**3. Supply Chain SLA & Delivery Bottlenecks**
* **Over Half of Shipments Run Late**: 54.83% (98,976 line items) are flagged for late delivery risk, compared to 23.04% (Advance shipping), 17.83% (Shipping on time), and 4.30% (Shipping cancelled).

* **Expedited Shipping Modes Miss SLAs Most Frequently**: First Class (95.27% late rate) and Second Class (76.72% late rate) suffer severe SLA misses relative to Standard Class (38.13% late rate), showing that promised transit windows on expedited tiers are consistently outpaced by real fulfillment times.

**4. Seasonality, Customer Loyalty & Risk Profiling**
* **Consistent Multi-Year Run Rate**: Full-year net revenue held steady at ~$11.1M in 2015 and ~$11.1M in 2016, followed by $10.6M in 2017 (with 2018 reflecting partial January data).

* **Repeat Buyers & Fraud/Cancellation Exposure**: Repeat buyers (56.99%) outnumber one-time buyers (43.01%)[cite: 10]. Across 7,754 canceled and suspected fraud orders, Suspected Fraud accounts for $741,492.32 and Cancelled accounts for $668,244.99 in revenue at risk—heavily concentrated in Transfer transactions.

---

## 💡 Strategic Business Recommendations
* **Recalibrate Expedited Shipping SLAs**: Audit fulfillment handoffs and carrier transit schedules for First Class (95.27% late) and Second Class (76.72% late) shipments, or adjust promised delivery windows to align customer expectations with operational capacity.

* **Tighten Fraud & Cancellation Controls on Transfers**: Implement automated payment verification and risk scoring on high-value Transfer orders to protect the $1.41M ($741.5K suspected fraud + $668.2K canceled) currently lost to order friction.

* **Convert One-Time Buyers into Repeat Cohorts**: Launch post-purchase retention offers targeting the 43.01% one-time buyer cohort—focusing on high-volume staples (Perfect Fitness Perfect Rip Deck) and top-performing regions (Western Europe, Central America).

* **Prioritize High-Margin Department Expansion**: Scale merchandising visibility for strong-margin categories within Apparel and Fan Shop ($15.38M net revenue, 11.93% profit margin) to expand overall bottom-line profitability.

---

## 👤 15. Author & Acknowledgments
* Jhernwin E. Flora

* Aspiring Data Analyst | BS Mathematics Graduate

* [GitHub Profile](https://github.com/jhernwinflora)
  
* [LinkedIn Profile](https://www.linkedin.com/in/jhernwin-flora-8a972a3a7/?isSelfProfile=true)




