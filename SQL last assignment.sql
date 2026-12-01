
--  Question 1 — Aggregate as a Window Function

-- Part a:
SELECT
    product_name,
    list_price,
    AVG(list_price) OVER () AS overall_avg
FROM production.products;

-- Part b:
SELECT
    product_name,
    list_price,
    AVG(list_price) OVER () AS overall_avg,
    list_price - AVG(list_price) OVER () AS price_difference
FROM production.products;

-- Part c 

--  Question 2 —

-- Part a:
SELECT
    product_name,
    category_id,
    list_price,
    CAST(AVG(list_price) OVER (PARTITION BY category_id) AS DECIMAL(10, 2)) AS category_avg_price
FROM production.products;

-- Part b:
SELECT
    product_name,
    brand_id,
    list_price,
    MAX(list_price) OVER (PARTITION BY brand_id) AS brand_max_price
FROM production.products;

-- Part c:
SELECT
    order_id,
    item_id,
    product_id,
    quantity,
    SUM(quantity) OVER (PARTITION BY order_id) AS order_total_qty
FROM sales.order_items;

--  Question 3 

-- Part a:
SELECT
    ROW_NUMBER() OVER (ORDER BY last_name, first_name) AS row_num,
    first_name,
    last_name,
    city
FROM sales.customers;

-- Part b:
SELECT
    ROW_NUMBER() OVER (PARTITION BY city ORDER BY first_name) AS row_num,
    first_name,
    last_name,
    city
FROM sales.customers;

-- Part c:
SELECT
    category_id,
    product_name,
    list_price,
    ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY list_price DESC) AS row_num
FROM production.products;
--  Question 4 

-- Part a:
WITH RankedProducts AS (
    SELECT
        category_id,
        product_name,
        list_price,
        ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY list_price DESC) AS rn
    FROM production.products
)
SELECT
    category_id,
    product_name,
    list_price
FROM RankedProducts
WHERE rn <= 3;

-- Part b:
WITH RankedOrders AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date DESC, order_id DESC) AS rn
    FROM sales.orders
)
SELECT
    customer_id,
    order_id,
    order_date
FROM RankedOrders
WHERE rn = 1;


--  Question 5 

-- Part a:
SELECT
    product_name,
    list_price,
    RANK() OVER (ORDER BY list_price DESC) AS price_rank,
    DENSE_RANK() OVER (ORDER BY list_price DESC) AS dense_price_rank
FROM production.products;

-- Part b:
SELECT
    brand_id,
    product_name,
    list_price,
    RANK() OVER (PARTITION BY brand_id ORDER BY list_price DESC) AS price_rank,
    DENSE_RANK() OVER (PARTITION BY brand_id ORDER BY list_price DESC) AS dense_price_rank
FROM production.products;

-- Part c 

--  Question 6 

-- Write your query below:
WITH CustomerSpending AS (
    SELECT
        o.customer_id,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_spent
    FROM sales.orders o
    JOIN sales.order_items oi
        ON o.order_id = oi.order_id
    GROUP BY o.customer_id
)
SELECT
    customer_id,
    total_spent,
    DENSE_RANK() OVER (ORDER BY total_spent DESC) AS spend_rank
FROM CustomerSpending;


--  Question 7 
WITH MonthlyElectraSales AS (
    SELECT
        MONTH(o.order_date) AS [month],
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS net_sales
    FROM sales.orders o
    JOIN sales.order_items oi
        ON o.order_id = oi.order_id
    JOIN production.products p
        ON oi.product_id = p.product_id
    JOIN production.brands b
        ON p.brand_id = b.brand_id
    WHERE b.brand_name = 'Electra'
      AND YEAR(o.order_date) = 2018
    GROUP BY MONTH(o.order_date)
)
SELECT
    [month],
    net_sales,
    LAG(net_sales) OVER (ORDER BY [month]) AS previous_month_sales,
    CAST(
        ((net_sales - LAG(net_sales) OVER (ORDER BY [month])) * 100.0) /
        NULLIF(LAG(net_sales) OVER (ORDER BY [month]), 0)
        AS DECIMAL(10, 2)
    ) AS pct_change
FROM MonthlyElectraSales
ORDER BY [month];



--  Question 8 — LEAD

-- Part a:
SELECT
    customer_id,
    order_id,
    order_date,
    LEAD(order_date) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS next_order_date
FROM sales.orders;

-- Part b:
WITH CustomerNextOrder AS (
    SELECT
        customer_id,
        order_id,
        order_date,
        LEAD(order_date) OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS next_order_date
    FROM sales.orders
)
SELECT
    customer_id,
    order_id,
    order_date,
    next_order_date,
    DATEDIFF(day, order_date, next_order_date) AS days_to_next_order
FROM CustomerNextOrder;

-- Part c:
SELECT
    customer_id,
    order_id,
    order_date,
    LEAD(order_date, 1, '2099-12-31') OVER (PARTITION BY customer_id ORDER BY order_date, order_id) AS next_order_date
FROM sales.orders;

--  Question 9 

-- Part a:
WITH OrderTotals AS (
    SELECT
        o.order_id,
        o.order_date,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS order_value
    FROM sales.orders o
    JOIN sales.order_items oi
        ON o.order_id = oi.order_id
    GROUP BY o.order_id, o.order_date
)
SELECT
    order_id,
    order_date,
    order_value,
    SUM(order_value) OVER (ORDER BY order_date, order_id) AS running_total
FROM OrderTotals;

-- Part b:
WITH StoreOrderTotals AS (
    SELECT
        o.store_id,
        o.order_id,
        o.order_date,
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS order_value
    FROM sales.orders o
    JOIN sales.order_items oi
        ON o.order_id = oi.order_id
    GROUP BY o.store_id, o.order_id, o.order_date
)
SELECT
    store_id,
    order_id,
    order_date,
    order_value,
    SUM(order_value) OVER (PARTITION BY store_id ORDER BY order_date, order_id) AS running_total
FROM StoreOrderTotals;


--  Question 10 

-- Write your query below:
WITH MonthlySales2017 AS (
    SELECT
        MONTH(o.order_date) AS [month],
        SUM(oi.quantity * oi.list_price * (1 - oi.discount)) AS total_sales
    FROM sales.orders o
    JOIN sales.order_items oi
        ON o.order_id = oi.order_id
    WHERE YEAR(o.order_date) = 2017
    GROUP BY MONTH(o.order_date)
)
SELECT
    [month],
    total_sales,
    LAG(total_sales) OVER (ORDER BY [month]) AS previous_month_sales,
    CAST(
        ((total_sales - LAG(total_sales) OVER (ORDER BY [month])) * 100.0) /
        NULLIF(LAG(total_sales) OVER (ORDER BY [month]), 0)
        AS DECIMAL(10, 2)
    ) AS sales_change,
    RANK() OVER (ORDER BY total_sales DESC) AS sales_rank
FROM MonthlySales2017
ORDER BY [month];