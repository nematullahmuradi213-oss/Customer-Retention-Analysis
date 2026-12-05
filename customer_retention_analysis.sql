-- PROJECT: Customer Behavior & Retention Analysis
-- TOOL: postgreSQL


-- 1. Creating customer Table

CREATE TABLE customers(
	customer_id VARCHAR(32) PRIMARY KEY,
	customer_unique_id VARCHAR(32),
	customer_zip_code_prefix VARCHAR(5),
	customer_city TEXT,
	customer_state VARCHAR(2)
);


-- 2. Validate total customer records

SELECT COUNT(*) AS total_records
FROM customers;


-- 3. Identify unique customers

SELECT COUNT(DIStINCT customer_unique_id) As unique_customers
FROM customers;


-- 4. Creating Orders table

CREATE TABLE orders (
	order_id VARCHAR(32) PRIMARY KEY,
	customer_id VARCHAR(32),
	order_status VARCHAR(20),
	order_purchase_timestamp TIMESTAMP,
	order_approved_at TIMESTAMP,
	order_delivered_carrier_date TIMESTAMP,
	order_delivered_customer_date TIMESTAMP,
	order_estimated_delivery_date TIMESTAMP,

	CONSTRAINT fk_customer
		FOREIGN KEY (customer_id)
		REFERENCES customers(customer_id)
);


-- 5. Creating Order Items table

CREATE TABLE order_items (
	order_id VARCHAR(32),
	order_item_id INTEGER,
	product_id VARCHAR(32),
	seller_id VARCHAR(32),
	shipping_limit_date TIMESTAMP,
	price NUMERIC(10, 2),
	freight_value NUMERIC(10, 2),

	PRIMARY KEY (order_id, order_item_id),

	FOREIGN KEY (order_id)
		REFERENCES orders(order_id)
);


-- 6. Creating Products table
CREATE TABLE products (
	product_id VARCHAR(32) PRIMARY KEY,
	product_category_name TEXT,
	product_name_length INTEGER,
	product_description_length INTEGER,
	product_photos_qty INTEGER,
	product_weight_g NUMERIC,
	product_length_cm NUMERIC,
	product_height_cm NUMERIC,
	product_width_cm NUMERIC
);


-- 7. Establishing relationship between order_items and products

ALTER TABLE order_items
ADD CONSTRAINT fk_product
FOREIGN KEY (product_id)
REFERENCES products(product_id);


-- 8. Creating Order Payments table

CREATE TABLE order_payments (
	order_id VARCHAR(32),
	payment_sequential INTEGER,
	payment_type VARCHAR(30),
	payment_installments INTEGER,
	payment_value NUMERIC(10, 2),

	PRIMARY KEY (order_id, payment_sequential),

	FOREIGN KEY (order_id)
		REFERENCES orders(order_id)	
);


-- 9. Creating Order Reviews table

CREATE TABLE order_reviews (
	review_id VARCHAR(32),
	order_id VARCHAR(32),
	review_score INTEGER,
	review_comment_title TEXT,
	review_comment_message TEXT,
	review_creation_date TIMESTAMP,
	review_naswer_timestamp TIMESTAMP,

	FOREIGN KEY (order_id)
		REFERENCES orders(order_id)
);


-- 10. Creating Sellers table

CREATE TABLE sellers (
	seller_id VARCHAR(32) PRIMARY KEY,
	seller_zip_code_prefix VARCHAR(5),
	seller_city TEXT,
	seller_state VARcHAR(2)
);


-- 11. Establishing realtionship between order_items and sellers

ALTER TABLE order_items
ADD CONSTRAINT fk_seller
FOREIGN KEY (seller_id)
REFERENCES sellers(seller_id);


-- 12. Creating Product Category Translation table

CREATE TABLE product_category_translation (
	product_category_name TEXT PRIMARY KEY,
	producat_category_name_english TEXT	
);


-- 13. Creating Geolocation table

CREATE TABLE geolocation (
	geolocation_zip_code_prefix VARCHAR(5),
	geolocation_lat NUMERIC,
	geolocation_lng NUMERIC,
	geolocation_city TEXT,
	geolocation_state VARCHAR(2)
);


-- 14.Validating record counts across all tables

SELECT 'customers' AS table_name, COUNT(*) AS total_records
FROM customers
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL
SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL
SELECT 'product_category_translation', COUNT(*) FROM product_category_translation
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation
ORDER BY total_records DESC;


-- 15. Identifying missing values in Orders

SELECT
	COUNT(*) AS total_orders,
	COUNT(*) FILTER(
		WHERE order_approved_at IS NULL
	) AS missing_approval_dates,
	COUNT(*) FILTER(
		WHERE order_delivered_carrier_date IS NULL
	) AS missing_carrier_dates,
	COUNT(*) FILTER(
		WHERE order_delivered_customer_date IS NULL
	) AS missing_delivery_date
FROM orders;


-- 16. Investigating messign delivery dates

SELECT 
	order_status,
	COUNT(*) AS missing_delivery_dates
FROM orders
WHERE order_delivered_customer_date IS NULL
GROUP BY order_status
ORDER By missing_delivery_dates DESC;


-- 17. Identifying duplicate review IDs

SELECT 
	review_id,
	COUNT(*) AS occurrences
FROM order_reviews
GROUP BY review_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;


-- 18. Customer retention analysis

WITH customer_orders AS (
	SELECT 
		c.customer_unique_id,
		COUNT(DISTINCT o.order_id) AS total_orders
	FROM customers c
	JOIN orders o
		ON c.customer_id = o.customer_id
	WHERE o.order_status = 'delivered'
	GROUP BY c.customer_unique_id
)
SELECT
	CASE
		WHEN total_orders = 1 THEN 'One-time Customer'
		ELSE 'Repeat Customer'
	END AS customer_type,
	COUNT(*) AS total_customers,
	ROUND(
		100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2
	) AS percentage
FROM customer_orders
GROUP BY customer_type;


-- 19. Analysing time between customer purchases

WITH purchase_history AS (
	SELECT
		c.customer_unique_id,
		o.order_purchase_timestamp,
		LAG(o.order_purchase_timestamp) OVER(
			PARTITION BY c.customer_unique_id
			ORDER BY o.order_purchase_timestamp,
					 o.order_id
		) AS previous_purchase
	FROM customers c 
	JOIN orders o
		ON c.customer_id = o.customer_id
	WHERE o.order_status = 'delivered'
)
SELECT 
	ROUND(AVG(
		EXTRACT(EPOCH FROM
			(order_purchase_timestamp - previous_purchase)
		) / 86400
	), 2) AS avg_days_between_purchases
FROM purchase_history
WHERE previous_purchase IS NOT NULL;


-- 20. Ranking customers by purchase frequency

WITH customer_frequency AS (
	SELECT 
		c.customer_unique_id,
		COUNT(o.order_id) As total_orders
	FROM customers c
	JOIN orders o
		ON c.customer_id = o.customer_id
	WHERE o.order_status = 'delivered'
	GROUP BY c.customer_unique_id
)
SELECT
	customer_unique_id,
	total_orders,
	DENSE_RANK() OVER(
		ORDER BY total_orders DESC
	)  AS customer_rank
FROM customer_frequency
ORDER BY customer_rank, customer_unique_id
LIMIT 10;


-- 21. Calculating customer RFM (Recency, Frequency, Monetary) metrics

WITH order_values AS (
	SELECT 
		order_id,
		SUM(payment_value) AS order_value
		FROM order_payments
		GROUP BY order_id
)
SELECT 
	c.customer_unique_id,
	(
		SELECT MAX(order_purchase_timestamp)::DATE
		FROM orders
		WHERE order_status = 'delivered'
	) - MAX(o.order_purchase_timestamp)::DATE AS recency,
	COUNT(DISTINCT o.order_id) AS frequency,
	ROUND(SUM(p.order_value), 2) AS monetary
FROM customers c
JOIN orders o
	ON c.customer_id = o.customer_id
JOIN order_values p
	ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id
ORDER BY monetary DESC;


-- 22. Calculating customer RFM scores

CREATE OR REPLACE VIEW customer_rfm AS
WITH order_values AS (
	SELECT 
		order_id,
		SUM(payment_value) AS order_value
	FROM order_payments
	GROUP BY order_id
),
rfm AS (
	SELECT
		c.customer_unique_id,
		(
			SELECT MAX(order_purchase_timestamp):: DATE
			FROM orders
			WHERE order_status = 'delivered'
		) - MAX(o.order_purchase_timestamp)::DATE as recency,
		COUNT(DISTINCT o.order_id) AS frequency,
		ROUND(SUM(p.order_value), 2) AS monetary
	FROM customers c 
	JOIN orders o
		ON c.customer_id = o.customer_id
	JOIN order_values p
		ON o.order_id = p.order_id
	WHERE o.order_status = 'delivered'
	GROUP BY c.customer_unique_id
)
SELECT
	*,
	NTILE(5) OVER(ORDER BY recency DESC) AS r_score,
	CASE
		WHEN frequency >= 5 THEN 5
		ELSE frequency
	END AS f_score,
	NTILE(5) OVER(ORDER BY monetary ASC) AS m_score
FROM rfm;


-- 23. Segmenting customers based on RFM scores

CREATE OR REPLACE VIEW customer_segments AS
SELECT 
	customer_unique_id,
	recency,
	frequency,
	monetary,
	r_score,
	f_score,
	m_score,
	CASE
		WHEN r_score >= 4 AND f_score >= 3
			AND m_score >= 4 THEN 'Champions'
		WHEN r_score >= 3 AND f_score >= 2
			THEN 'Loyal Customers'
		WHEN r_score >= 4 AND f_score = 1
			THEN 'Recent Customers'
		WHEN r_score <= 2 AND m_score >= 4
			THEN 'At Risk'
		WHEN r_score = 1 AND f_score = 1
			THEN 'Inactive Customers'
		ELSE 'Regular Customers'
	END AS customer_segment
FROM customer_rfm;


-- 24.Analyzing customer segment distribution

SELECT
	customer_segment,
	COUNT(*) AS total_customers,
	ROUND(
		COUNT(*) * 100.0 /
		SUM(COUNT(*)) OVER(), 2
	) AS percentage
FROM customer_segments
GROUP BY customer_segment
ORDER BY total_customers DESC;


-- 25. Analyzing customer segment profiles

SELECT
	customer_segment,
	COUNT(*) AS total_customers,
	ROUND(AVG(recency), 2) AS avg_recency,
	ROUND(AVG(frequency), 2) AS avg_frequency,
	ROUND(AVG(monetary), 2) AS avg_spending
FROM customer_segments
GROUP BY customer_segment
ORDER BY avg_spending DESC;


-- 26. Monthly cohort retention analysis

WITH customer_activity AS (
	SELECT DISTINCT
		c.customer_unique_id,
		DATE_TRUNC('month',
			o.order_purchase_timestamp
			)::DATE AS purchase_month
	FROM customers c
	JOIN orders o
		ON c.customer_id = o.customer_id
	WHERE o.order_status = 'delivered'
),
customer_cohorts AS (
	SELECT
		customer_unique_id,
		purchase_month,
		MIN(purchase_month) OVER(
			PARTITION BY customer_unique_id
		) AS cohort_month
	FROM customer_activity
),
cohort_retention AS (
	SELECT
		cohort_month,
		(
			EXTRACT(YEAR FROM AGE(purchase_month, cohort_month)) * 12
			+ EXTRACT(MONTH FROM AGE(purchase_month, cohort_month))
		)::INT AS month_number,
		COUNT(*) AS active_customers
	FROM customer_cohorts
	GROUP BY cohort_month, month_number
)
SELECT
	cohort_month,
	month_number,
	active_customers,
	ROUND(
		active_customers * 100.0 /
		FIRST_VALUE(active_customers) OVER(
			PARTItION BY cohort_month
			ORDER BY month_number
		), 2
	) AS retention_rate
FROM cohort_retention
ORDER BY cohort_month, month_number;


-- 27. Analyzing retention by delivery performance

WITH customer_orders AS (
	SELECT
		c.customer_unique_id,
		o.order_id,
		o.order_delivered_customer_date,
		o.order_estimated_delivery_date,
		ROW_NUMBER() OVER(
			PARTITION BY c.customer_unique_id
			ORDER BY o.order_purchase_timestamp, o.order_id
		) AS order_number,
		COUNT(*) OVER(
			PARTITION BY c.customer_unique_id
		) AS total_orders
	FROM customers c
	JOIN orders o
		ON c.customer_id = o.customer_id
	WHERE o.order_status = 'delivered'
),
delivery_analysis AS (
	SELECT
		CASE
			WHEN order_delivered_customer_date::DATE >
				order_estimated_delivery_date::DATE
			THEN 'Late Delivery'
			ELSE 'On-Time Delivery'
		END AS delivery_status,
		total_orders
	FROM customer_orders
	WHERE order_number = 1
		AND order_delivered_customer_date IS NOT NULL
		AND order_estimated_delivery_date IS NOT NULL
)
SELECT
	delivery_status,
	COUNT(*) AS total_customers,
	COUNT(*) FILTER(
		WHERE total_orders > 1
	) AS repeat_customers,
	ROUND(
		COUNT(*) FILTER(WHERE total_orders > 1)
		* 100.0 / COUNT(*), 2
	) AS repeat_purchase_rate
FROM delivery_analysis
GROUP BY delivery_status;


-- 28. Analyzing customer satisfaction and retention

WITH customer_orders AS (
	SELECT
		c.customer_unique_id,
		o.order_id,
		ROW_NUMBER() OVER(
			PARTITION BY c.customer_unique_id
			ORDER BY o.order_purchase_timestamp, o.order_id
		) AS order_number,
		COUNT(*) OVER(
			PARTITION BY c.customer_unique_id
		) AS total_orders
	FROM customers c
	JOIN orders o
		ON c.customer_id = o.customer_id
	WHERE o.order_status = 'delivered'
),
review_scores AS (
	SELECT
		order_id,
		AVG(review_score) AS avg_review_score
	FROM order_reviews
	GROUP BY order_id
),
customer_satisfaction AS (
	SELECT
		CASE
			WHEN r.avg_review_score >= 4 THEN 'Satisfied'
			WHEN r.avg_review_score >= 3 THEN 'Neutral'
			ELSE 'Dissatisfied'
		END AS satisfaction_level,
		c.total_orders
	FROM customer_orders c
	JOIN review_scores r
 		ON c.order_id = r.order_id
	WHERE c.order_number = 1
)
SELECT
	satisfaction_level,
	COUNT(*) AS total_customers,
	COUNT(*) FILTER(
		WHERE total_orders > 1
	) AS repeat_customers,
	ROUND(
		COUNT(*) FILTER(WHERE total_orders > 1)
		* 100.0 / COUNT(*), 2
	) AS repeat_purchase_rate
FROM customer_satisfaction 
GROUP BY satisfaction_level
ORDER BY repeat_purchase_rate DESC;


-- 29. Analyzing customer retention by state

WITH customer_activity AS (
	SELECT
		c.customer_unique_id,
		c.customer_state,
		COUNT(*) OVER(
			PARTITION BY c.customer_unique_id
		) AS total_orders,
		ROW_NUMBER() OVER(
			PARTITION BY c.customer_unique_id
			ORDER BY o.order_purchase_timestamp, o.order_id
		) AS order_number
	FROM customers c
	JOIN orders o
		ON c.customer_id = o.customer_id
	WHERE o.order_status = 'delivered'
)
SELECT
	customer_state,
	COUNT(*) As total_customers,
	COUNT(*) FILTER(
		WHERE total_orders > 1
	) AS repeat_customers,
	ROUND(
		COUNT(*) FILTER(WHERE total_orders > 1)
		* 100.0 / COUNT(*), 2
	) AS retention_rate
FROM customer_activity
WHERE order_number = 1
GROUP BY customer_state
ORDER BY retention_rate DESC;


-- 30. Identifying high-value customers at risk

SELECT 
	customer_unique_id,
	recency,
	frequency,
	monetary,
	customer_segment,
	DENSE_RANK() OVER(
		ORDER BY monetary DESC
	) AS priority_rank
FROM customer_segments
WHERE customer_segment = 'At Risk'
	AND monetary > (
		SELECT AVG(monetary)
		FROM customer_segments
	)
ORDER BY priority_rank, customer_unique_id
LIMIT 20;


-- 31. Analyzing revenue contribution by customer segment

SELECT
	customer_segment,
	COUNT(*) AS total_customers,
	ROUND(SUM(monetary), 2) AS total_revenue,
	ROUND(
		SUM(monetary) * 100.0 / 
		SUM(SUM(monetary)) OVER(), 2
	) AS revenue_percentage
FROM customer_segments
GROUP BY customer_segment
ORDER BY total_revenue DESC;


-- 32. Creating customer retention KPI summary

SELECT
	COUNT(*) AS total_customers,
	COUNT(*) FILTER(
		WHERE frequency = 1
	) AS one_time_customer,
	COUNT(*) FILTER(
		WHERE frequency > 1
	) AS repeat_customers,
	ROUND(
		COUNT(*) FILTER(WHERE frequency > 1)
		* 100.0 / COUNT(*), 2
	) AS repeat_purchase_rate,
	ROUND(SUM(monetary), 2) AS total_revenue,
	ROUND(AVG(monetary), 2) AS avg_customer_value
FROM customer_segments;


-- 33. Validating customer segmentation data

SELECT
	COUNT(*) AS total_records,
	COUNT(DISTINCT customer_unique_id) AS unique_customers,
	COUNT(*) - COUNT(DISTINCT customer_unique_id)
		AS duplicate_records
FROM customer_segments;







