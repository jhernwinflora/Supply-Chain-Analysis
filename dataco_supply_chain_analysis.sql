-- Executive Overview
-- Executive Roll-Up: Realized vs. Pipeline vs. Lost/At-Risk Revenue
SELECT 
    CASE 
        WHEN order_status IN ('COMPLETE', 'CLOSED') THEN '1. Realized Revenue (Completed/Closed)'
        WHEN order_status IN ('PENDING_PAYMENT', 'PROCESSING', 'PENDING', 'ON_HOLD', 'PAYMENT_REVIEW') THEN '2. In-Pipeline / Pending Revenue'
        WHEN order_status IN ('CANCELED', 'SUSPECTED_FRAUD') THEN '3. At-Risk / Lost Revenue (Canceled/Fraud)'
    END AS revenue_bucket,
    ROUND(SUM(order_item_total), 2) AS net_revenue,
    ROUND(SUM(order_item_total) * 100.0 / SUM(SUM(order_item_total)) OVER (), 2) AS revenue_pct
FROM dataco_supply_chain
GROUP BY revenue_bucket
ORDER BY revenue_bucket ASC;


-- Core Sales & Revenue Performance (Foundational)
-- 1. Total customers, Total Unique Orders, Total Line Items, Total gross sales, Total net revenue, Total discounts given
SELECT
	COUNT(DISTINCT customer_id) AS total_unique_customers,
    COUNT(DISTINCT order_id) AS total_unique_orders,
    COUNT(order_item_id) AS total_line_items,
	ROUND(SUM(sales),2) AS total_gross_sales,
    ROUND(SUM(order_item_total),2) AS total_net_revenue,
    ROUND(SUM(order_profit_per_order),2) AS total_profit
FROM dataco_supply_chain;

-- 2. How does revenue break down across our three Customer Segments (Consumer, Corporate, Home Office), 
-- and what is the average order value (AOV) for each segment?
SELECT 
    customer_segment,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(SUM(sales),2) AS total_sales,
    ROUND(SUM(order_item_total),2) AS net_revenue,
    ROUND(SUM(order_item_total) * 100.0 / SUM(SUM(order_item_total)) OVER (), 2) AS revenue_share_pct,
    ROUND(SUM(order_item_total) / COUNT(DISTINCT order_id),2) AS average_order_value
FROM dataco_supply_chain
GROUP BY customer_segment
ORDER BY net_revenue DESC;


-- 3. Which Payment Types (DEBIT, TRANSFER, CASH, PAYMENT) are most popular among our customers, 
-- and how does total revenue distribute across them?
SELECT 
    type AS payment_type,
    COUNT(DISTINCT customer_id) AS total_unique_customers,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(order_item_id) AS total_items,
    ROUND(SUM(sales),2) AS total_sales,
    ROUND(SUM(order_item_total),2) AS net_revenue,
    ROUND((SUM(order_item_total) / (SELECT SUM(order_item_total) FROM dataco_supply_chain)) * 100, 2) AS revenue_share_pct
FROM dataco_supply_chain
GROUP BY type
ORDER BY net_revenue DESC;

-- 4. What percentage of our total orders end up in each Order Status (e.g., COMPLETE, CLOSED, PENDING, CANCELED, SUSPECTED_FRAUD), 
-- and how much potential revenue is tied up in canceled or suspected fraud orders?
SELECT 
    order_status,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(COUNT(DISTINCT Order_Id) * 100.0 / SUM(COUNT(DISTINCT Order_Id)) OVER (), 2) AS order_pct,
    ROUND(SUM(order_item_total),2) AS potential_revenue
FROM dataco_supply_chain
GROUP BY order_status
ORDER BY potential_revenue DESC;

-- Product & Merchandising
-- 1. Top Departments and Categories by revenue and profit
-- By Department
SELECT 
    department_name,
    category_name,
    ROUND(SUM(order_item_total),2) AS net_revenue,
    ROUND(SUM(order_profit_per_order),2) AS total_profit,
    ROUND(SUM(order_profit_per_order) * 100.0 / NULLIF(SUM(order_item_total), 0), 2) AS profit_margin_pct
FROM dataco_supply_chain
GROUP BY department_name, category_name
ORDER BY department_name, category_name, total_profit DESC;

-- 2. What are our top 10 Products by total units sold (Order Item Quantity) and by total net sales?
-- A. Top 10 Products by net revenue
SELECT
	product_name,
    SUM(order_item_quantity) AS total_units_sold,
    ROUND(SUM(order_item_total),2) AS net_revenue,
    ROUND(SUM(order_profit_per_order),2) AS total_profit
FROM dataco_supply_chain
GROUP BY product_name
ORDER BY net_revenue DESC
LIMIT 10;


-- B. Top 10 Products by units sold
SELECT
	product_name,
    SUM(order_item_quantity) AS total_units_sold,
    ROUND(SUM(order_item_total),2) AS net_revenue,
    ROUND(SUM(order_profit_per_order),2) AS total_profit
FROM dataco_supply_chain
GROUP BY product_name
ORDER BY total_units_sold DESC
LIMIT 10;

-- 3. Geographical & Market Performance
-- 1. How do our five global Markets (USCA, Europe, LATAM, Pacific Asia, Africa) compare in terms of total orders, net sales, and total profit?
SELECT 
	market,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(order_item_total),2) AS net_revenue,
    ROUND(SUM(order_profit_per_order),2) AS total_profit,
    ROUND(SUM(order_profit_per_order) * 100.0 / NULLIF(SUM(order_item_total), 0), 2) AS profit_margin_pct
FROM dataco_supply_chain
GROUP BY market
ORDER BY net_revenue DESC;

-- 2. Top and bottom Order Regions within each Market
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
    ROUND(net_revenue,2) AS net_revenue,
    ROUND(total_profit, 2) AS total_profit,
    CASE WHEN top_rank = 1 THEN 'Top Region' ELSE 'Bottom Region' END AS performance_tier
FROM region_sales
WHERE top_rank = 1 OR bottom_rank = 1
ORDER BY market, net_revenue DESC;

-- 3. Customer concentration vs. Order destination (cross-border fulfillment)
-- A. Top Customer Locations
SELECT 
    customer_country,
    customer_state,
    customer_city,
    COUNT(DISTINCT customer_id) AS unique_customers,
    COUNT(DISTINCT order_id) AS total_orders
FROM dataco_supply_chain
GROUP BY customer_country, customer_state, customer_city
ORDER BY total_orders DESC
LIMIT 10;

-- B. Cross-border origin-to-destination flow
SELECT 
    customer_country AS customer_origin_country,
    order_country AS destination_country,
    order_region AS destination_region,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(order_item_total),2) AS net_revenue
FROM dataco_supply_chain
GROUP BY customer_country, order_country, order_region
ORDER BY total_orders DESC
LIMIT 20;

-- Supply Chain & Operational Efficiency
-- 1. Total Line Items by delivery status
SELECT
	delivery_status,
    late_delivery_risk,
    COUNT(order_item_id) AS shipment_items,
    ROUND(COUNT(order_item_Id) * 100.0 / SUM(COUNT(order_item_id)) OVER (), 2) AS share_pct
FROM dataco_supply_chain
GROUP BY delivery_status, late_delivery_risk
ORDER BY shipment_items DESC;

-- 2. Actual vs. Scheduled shipping days by Shipping Mode
SELECT 
    shipping_mode,
    COUNT(order_item_id) AS total_shipments,
    ROUND(AVG(scheduled_shipping_days), 2) AS avg_scheduled_days,
    ROUND(AVG(actual_shipping_days), 2) AS avg_actual_days,
    ROUND(AVG(actual_shipping_days - scheduled_shipping_days), 2) AS avg_variance_days
FROM dataco_supply_chain
GROUP BY shipping_mode
ORDER BY avg_variance_days DESC;

-- 3. Late delivery rates by Shipping Mode, Region, and Country
-- By Shipping Mode
SELECT 
    shipping_mode,
    COUNT(*) AS total_shipments,
    SUM(late_delivery_risk) AS late_shipments,
    ROUND(AVG(late_delivery_risk) * 100, 2) AS late_delivery_rate_pct
FROM dataco_supply_chain
GROUP BY shipping_mode
ORDER BY late_delivery_rate_pct DESC;


-- 4: Shipment cancellation frequency and drivers
SELECT 
    shipping_mode,
    type AS payment_type,
    order_status,
    COUNT(*) AS total_items,
    SUM(CASE WHEN delivery_status = 'Shipping canceled' THEN 1 ELSE 0 END) AS canceled_shipments,
    ROUND(SUM(CASE WHEN delivery_status = 'Shipping canceled' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS cancel_rate_pct
FROM dataco_supply_chain
GROUP BY shipping_mode, type, order_status
HAVING SUM(CASE WHEN delivery_status = 'Shipping canceled' THEN 1 ELSE 0 END) > 0
ORDER BY canceled_shipments DESC;

-- Trends, Seasonality & Growth Patterns
-- 1. Year-over-Year (YoY) and Month-over-Month (MoM) growth trends
WITH yearly_summary AS (
    SELECT
        YEAR(`order_date_(dateorders)`) AS order_year,
        COUNT(DISTINCT order_id) AS total_orders,
        ROUND(SUM(order_profit_per_order), 2) AS total_profit,
        ROUND(SUM(order_item_total), 2) AS net_revenue
    FROM dataco_supply_chain
    GROUP BY order_year
)
SELECT
    order_year,
    total_orders,
    total_profit,
    net_revenue,
    LAG(net_revenue, 1) OVER (ORDER BY order_year ASC) AS previous_year_net_revenue,
    -- True YoY Growth Percentage formula with division-by-zero protection
    ROUND(
        ((net_revenue - LAG(net_revenue, 1) OVER (ORDER BY order_year ASC)) 
        / NULLIF(LAG(net_revenue, 1) OVER (ORDER BY order_year ASC), 0)) * 100, 
    2) AS yoy_revenue_growth_pct
FROM yearly_summary
ORDER BY order_year ASC;

-- MoM growth trends
WITH monthly_summary AS (
    SELECT
        MONTH(`order_date_(dateorders)`) AS order_month,
        MONTHNAME(`order_date_(dateorders)`) AS `month`,
        COUNT(DISTINCT order_id) AS total_orders,
        ROUND(SUM(order_profit_per_order), 2) AS total_profit,
        ROUND(SUM(order_item_total), 2) AS net_revenue
    FROM dataco_supply_chain
    GROUP BY order_month, `month`
)
SELECT
    order_month,
    `month`,
    total_orders,
    total_profit,
    net_revenue,
    LAG(net_revenue, 1) OVER (ORDER BY order_month ASC) AS previous_month_net_revenue,
    ROUND(
		((net_revenue - LAG(net_revenue, 1) OVER (ORDER BY order_month ASC)) 
		/ NULLIF(LAG(net_revenue, 1) OVER (ORDER BY order_month ASC), 0)) * 100, 
    2) AS mom_revenue_growth_pct
FROM monthly_summary
ORDER BY order_month, `month` ASC;

-- 2. Day-of-week and hourly ordering peaks vs. fulfillment speed
-- A. By Day of week
SELECT
	DAYNAME(`order_date_(dateorders)`) AS day_of_the_week,
	COUNT(DISTINCT order_id) AS total_orders,
    ROUND(AVG(actual_shipping_days), 2) AS avg_actual_shipping_days
FROM dataco_supply_chain
GROUP BY day_of_the_week
ORDER BY total_orders DESC;


-- 6. Customer Behavior, Risk & Strategic Opportunities
-- 1. Top 10 Highest-Value Repeat Customers
SELECT 
    customer_id,
    customer_fname,
    customer_lname,
    customer_segment,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(order_item_total),2) AS lifetime_net_revenue,
    ROUND(SUM(order_profit_per_order),2) AS lifetime_profit
FROM dataco_supply_chain
GROUP BY customer_id, customer_fname, customer_lname, customer_segment
ORDER BY lifetime_net_revenue DESC
LIMIT 10;

-- 2. Cohort Comparison: One-Time vs. Repeat Buyers
WITH customersummary AS (
    SELECT 
        customer_id,
        COUNT(DISTINCT order_id) AS order_count,
        SUM(order_item_total) AS total_revenue,
        SUM(order_profit_per_order) AS total_profit,
        AVG(order_item_discount_rate) AS avg_discount
    FROM dataco_supply_chain
    GROUP BY customer_id
)
SELECT 
    CASE WHEN order_count = 1 THEN 'One-Time Buyer' ELSE 'Repeat Buyer (2+ Orders)' END AS buyer_type,
    COUNT(customer_id) AS customer_count,
    ROUND(COUNT(customer_id) * 100.0 / SUM(COUNT(customer_id)) OVER (), 2) AS customer_share_pct,
    ROUND(AVG(order_count), 2) AS avg_orders_per_customer,
    ROUND(AVG(avg_discount) * 100, 2) AS avg_discount_rate_pct,
    ROUND(AVG(total_profit), 2) AS avg_lifetime_profit
FROM customersummary
GROUP BY buyer_type;

-- 3. Fraud and Cancellation anomaly profiling
SELECT 
    order_status,
    payment_type,
    market,
    customer_segment,
    COUNT(DISTINCT order_id) AS flagged_orders,
    ROUND(SUM(order_item_total),2) AS revenue_at_risk
FROM dataco_supply_chain
WHERE order_status IN ('SUSPECTED_FRAUD', 'CANCELED')
GROUP BY order_status, type, market, customer_segment
ORDER BY flagged_orders DESC;

-- 4. Profitability & Cancellation Impact
SELECT 
    delivery_status,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(AVG(order_profit_per_order), 2) AS avg_profit_per_item,
    ROUND(AVG(order_item_profit_ratio) * 100, 2) AS avg_profit_ratio_pct,
    ROUND(SUM(CASE WHEN order_status = 'CANCELED' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS canceled_pct
FROM dataco_supply_chain
GROUP BY delivery_status;

-- 5. Revenue at Risk by Order Status and Payment Type
SELECT
	order_status,
    type,
	SUM(order_item_total) AS revenue_at_risk
FROM dataco_supply_chain
WHERE order_status IN ('SUSPECTED_FRAUD', 'CANCELED')
GROUP BY order_status, type;


DROP VIEW IF EXISTS vw_powerbi_supply_chain;
CREATE VIEW vw_powerbi_supply_chain AS
SELECT 
    -- 1. Primary & Foreign Keys
    order_id,
    order_item_id,
    customer_id,
    
    -- 2. Customer Attributes (With Concatenated Name)
    CONCAT(customer_fname, ' ', customer_lname) AS customer_name,
    customer_segment,
    customer_country,
    customer_state,
    customer_city,
    
    -- 3. Dates
    `order_date_(dateorders)` AS order_date_dateorders,
    `shipping_date_(dateorders)` AS shipping_date_date_orders,
    
    -- 4. Financial Metrics
    sales,
    order_item_total,
    order_item_discount,
    order_item_discount_rate,
    order_item_quantity,
    order_profit_per_order,
    order_item_profit_ratio,
    
    -- 5. Product, Category & Department
    product_name,
    category_name,
    department_name,
    
    -- 6. Geography & Market
    market,
    order_region,
    order_country,
    
    -- 7. Operations & Logistics
    shipping_mode,
    delivery_status,
    late_delivery_risk,
    actual_shipping_days,
    scheduled_shipping_days,
    
    -- 8. Status & Payment
    order_status,
    type AS payment_type

FROM dataco_supply_chain;