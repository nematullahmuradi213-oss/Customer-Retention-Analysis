# Customer Behavior and Retention Analysis

## Project Overview

In this project, I used PostgreSQL to analyze customer behavior and retention. The main goal was to understand how often customers make purchases, how much they spend, and how businesses can improve customer retention.

## Dataset

I used the Brazilian E-Commerce dataset from Olist. It contains information about customers, orders, payments, deliveries, and customer reviews from 2016 to 2018.

[Dataset Source – Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

## Tools and SQL Skills

- PostgreSQL
- pgAdmin 4
- Joins and subqueries
- Common Table Expressions (CTEs)
- Window functions
- Aggregate functions
- CASE statements
- Views
- Data validation

## Analysis Performed

- Customer purchasing behavior
- Customer spending and purchase frequency
- One-time and repeat customers
- RFM customer segmentation
- Cohort retention analysis
- Delivery performance and customer satisfaction
- Customer retention by location
- Revenue by customer segment
- High-value at-risk customers

## Key Metrics

| Metric | Result |
|---|---:|
| Total Customers | 93,357 |
| One-Time Customers | 90,556 |
| Repeat Customers | 2,801 |
| Repeat Purchase Rate | 3.00% |
| Total Revenue | R$15,422,461.77 |
| Average Customer Value | R$165.20 |
| Average Time Between Purchases | 79.15 days |

## Key Findings

- Around 97% of customers made only one purchase during the period studied.
- At-risk customers made up 15.55% of all customers but generated 29.21% of total revenue.
- Recent customers were the largest customer segment.
- Customers who received their orders on time had a slightly higher repeat purchase rate.
- Satisfied customers were slightly more likely to purchase again.
- Very few customers returned after their first purchase month.

## Recommendations

- Encourage first-time customers to make another purchase.
- Offer special discounts to valuable customers who have not purchased recently.
- Improve delivery services and customer experience.
- Create loyalty programs to encourage repeat purchases.

## Data Limitations

The analysis mainly focuses on delivered orders. Since the dataset covers a limited period, it may not show the full purchasing history of every customer.

## Project Files

- customer_retention_analysis.sql – Contains all 33 SQL queries.
- README.md – Contains the project overview and findings.

## Conclusion

Through this project, I improved my SQL skills and learned how to analyze customer behavior, measure customer retention, and use data to make better business decisions.
