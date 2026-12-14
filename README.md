# Olist E-Commerce Analysis with SQL (MySQL)

A business analysis of a real Brazilian online marketplace (Olist), built in MySQL. I loaded 8 related tables, joined them, and answered business questions about growth, customers, delivery, products, sellers and payments. The script contains 20 queries, and the key findings are below.

> **How this was built:** I worked through this project with a mentor and used AI to learn the concepts. I checked every result myself, including catching and fixing a data-loading problem (see "Data quality notes").

## Headline findings

1. **Late delivery is the biggest driver of unhappy customers.** Only about 8% of orders arrive late, but they average 2.57 stars against 4.29 for on-time orders, and 54% of them get 1 or 2 stars.
2. **Customers do not come back.** Only about 3% of customers ever ordered a second time.
3. **The business is concentrated.** São Paulo alone brings about 42% of orders, and the top 3 states bring about two thirds.
4. **Remote states are hit twice.** The North and Northeast have the highest late-delivery rates and the highest shipping costs relative to price.
5. **Unit sales and revenue tell different stories.** Bed & bath sells the most units, but health & beauty and watches & gifts earn more money.

## Business problem

Olist is a marketplace where sellers list products and customers buy them. The owner wants to know:

1. Where does the business come from, and is it growing?
2. Do customers come back?
3. Is delivery good, and does late delivery hurt customer happiness?
4. Which products and sellers earn the most, and which are weak?
5. How do customers pay?

## Dataset

- Source: [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle)
- About 99,000 orders, from September 2016 to October 2018
- 8 tables used: customers, orders, order items, products, category translation, reviews, sellers, payments

| Table | What it holds | Joins on |
|---|---|---|
| orders | One row per order, status and dates | `customer_id`, `order_id` |
| customers | Customer city and state | `customer_id` |
| order_items | Products in each order, price, freight | `order_id`, `product_id`, `seller_id` |
| products | Product category and size | `product_id` |
| category translation | Portuguese to English category names | `product_category_name` |
| reviews | Review score per order | `order_id` |
| sellers | Seller city and state | `seller_id` |
| payments | Payment type, installments, value | `order_id` |

`customer_id` changes with every order, so repeat-customer questions use `customer_unique_id`, which identifies the real person.

## Tools

MySQL 8, MySQL Workbench, GitHub

## SQL skills shown

Multi-table JOINs (up to 4 tables), GROUP BY and HAVING, CASE WHEN, subqueries, CTEs, window functions (LAG, ROW_NUMBER, running totals), date functions, NULL handling, and bulk loading with `LOAD DATA INFILE`.

## Findings in detail

### 1. Where the business is

| State | Orders | Share of all orders |
|---|---|---|
| SP (São Paulo) | 41,746 | 41.98% |
| RJ (Rio de Janeiro) | 12,852 | 12.92% |
| MG (Minas Gerais) | 11,635 | 11.70% |
| RS (Rio Grande do Sul) | 5,466 | 5.50% |
| PR (Paraná) | 5,045 | 5.07% |

São Paulo alone brings about 42% of orders, and SP, RJ and MG together bring about 67%. The business is concentrated in the Southeast.

**Recommendation:** protect delivery quality in the top states, and test whether the smaller states order less because of slow delivery or weak marketing.

### 2. Growth over time

| Year | Orders | Revenue |
|---|---|---|
| 2016 (from Sept) | 299 | 46,734 |
| 2017 | 44,375 | 6,108,492 |
| 2018 (to mid-Oct) | 53,531 | 7,341,182 |

- The data runs from 4 September 2016 to 17 October 2018, so 2016 and 2018 are partial years.
- 2018 revenue already exceeds all of 2017. Average monthly revenue in 2018 was at least about 50% higher than in 2017.
- The best month was November 2017 (about 1.00 million, likely a Black Friday effect). April and May 2018 were close behind at about 0.99 million each.

### 3. Do customers come back?

- 95,560 customers placed orders, and only 2,924 (3.06%) ordered more than once.
- A simple segmentation of customers with a delivered order (rules explained in the SQL file):

| Segment | Customers | Share | Revenue | Avg spend |
|---|---|---|---|---|
| Loyal (repeat, recent) | 907 | 1.0% | 250,203 | 275.86 |
| Repeat but lapsing | 1,894 | 2.0% | 478,206 | 252.48 |
| New and recent | 9,060 | 9.7% | 1,226,484 | 135.37 |
| One-time and lapsed | 81,497 | 87.3% | 11,266,606 | 138.25 |

About 87% of customers bought once and never returned, and they brought about 85% of revenue.

**Recommendation:** test a win-back offer for one-time buyers. Even a small share returning would add a lot of revenue.

### 4. Delivery and customer happiness

- Of 96,470 delivered orders with a delivery date, 7,826 (8.11%) arrived after the promised date.
- Late orders get far worse reviews:

| Delivery | Reviewed orders | Avg stars | 1 or 2 star reviews |
|---|---|---|---|
| On time | 88,653 | 4.29 | 9.2% |
| Late | 7,700 | 2.57 | 54.0% |

- Late orders are only about 8% of orders but account for about a third of all 1 and 2 star reviews.
- Worst states for late delivery (states with at least 100 orders):

| State | Delivered orders | Late | Avg delivery days |
|---|---|---|---|
| AL | 397 | 23.93% | 24.5 |
| MA | 717 | 19.67% | 21.5 |
| PI | 476 | 15.97% | 19.4 |
| CE | 1,279 | 15.32% | 21.2 |
| SE | 335 | 15.22% | 21.5 |

All five are in the Northeast, and customers there wait about three weeks on average.

**Recommendation:** improve delivery in the Northeast first, because late delivery is strongly linked to bad reviews.

### 5. Products

- Most units sold: bed_bath_table (11,115), health_beauty (9,670), sports_leisure (8,641).
- Most revenue:

| Category | Items sold | Revenue | Share of revenue |
|---|---|---|---|
| health_beauty | 9,670 | 1,258,681 | 9.26% |
| watches_gifts | 5,991 | 1,205,006 | 8.87% |
| bed_bath_table | 11,115 | 1,036,989 | 7.63% |
| sports_leisure | 8,641 | 988,049 | 7.27% |
| computers_accessories | 7,827 | 911,954 | 6.71% |

- The top 5 categories bring about 40% of revenue, so revenue is spread across many categories.
- Watches & gifts earns almost as much as health & beauty from about 40% fewer units, because its items cost more.
- Lowest sales: security_and_services (2 items), fashion_childrens_clothes (8) and cds_dvds_musicals (14). These look niche, and security_and_services has too few sales to judge.

**Recommendation:** judge categories by revenue, not just units, when deciding stock and marketing.

### 6. Sellers and shipping cost

- Among sellers with at least 30 orders, the five lowest-rated have average reviews between 2.20 and 2.95 stars. One seller with 198 orders and about 41,000 in revenue averages only 2.71 stars, so a high-revenue seller is hurting customer experience.
- Shipping is about 24% to 28% of the item price in the five most affected states, all in the North or Northeast. Maranhão (MA) and Piauí (PI) also appear in the late-delivery list above, so customers there pay more and wait longer.

**Recommendation:** review the low-rated, high-volume sellers first, and improve logistics for the North and Northeast.

### 7. Payments

| Payment type | Orders | Share of orders | Avg payment |
|---|---|---|---|
| credit_card | 76,505 | 76.94% | 163.32 |
| boleto | 19,784 | 19.90% | 145.03 |
| voucher | 3,866 | 3.89% | 65.70 |
| debit_card | 1,528 | 1.54% | 142.57 |

(Shares add up to slightly more than 100% because some orders used two payment types.)

Among credit card payments, spending rises with installments:

| Installments | Payments | Avg payment |
|---|---|---|
| Paid at once | 25,455 | 95.87 |
| Two to five | 35,213 | 147.55 |
| Six or more | 16,127 | 304.21 |

**Recommendation:** keep card payments and installment options prominent at checkout. This shows a link between installments and larger purchases, not proof that installments cause bigger spending.

## Data quality notes

- **Duplicate rows caught and fixed.** After loading, a review-by-delivery query returned about 385,000 orders, which was impossible because the reviews table has only 99,224 rows. A row-count check showed the orders table held every order 4 times (397,764 rows instead of 99,441). I emptied and reloaded the table. Averages were unaffected, but counts were 4 times too high. `rebuild_all_tables.sql` now empties each table before loading, so it can be run safely more than once.
- **Reviews file.** Some review comments contain backslashes that shifted columns during loading. Adding `ESCAPED BY ''` fixed it.
- **Late delivery** means delivered after the estimated delivery date.
- **Segment rules** in the customer segmentation (180 and 90 day cut-offs) are my own simple choices, not a standard.
- **Correlation is not causation.** The links between late delivery and low reviews, and between installments and spending, are associations in the data.

## How to run

1. Install MySQL Server and MySQL Workbench.
2. Download the dataset from Kaggle and copy the CSV files into MySQL's `Uploads` folder.
3. Open `rebuild_all_tables.sql` in Workbench and run it once. The last result tab should show OK for every table.
4. Open `olist_sql_analysis.sql` and run the queries in Part 2 one at a time.

## What I would do next

- Build a Power BI dashboard on the same data.
- Run a deeper cohort analysis of repeat customers.
- Test whether faster delivery increases repeat purchases.

## Author

Atharva Belkhode

LinkedIn: https://www.linkedin.com/in/atharva-belkhode-016b19419

GitHub: https://github.com/atharvabelkhode-bit
