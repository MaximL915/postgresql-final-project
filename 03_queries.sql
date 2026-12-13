-- =====================================================================
-- 03_queries.sql — 10 аналитических запросов
-- Деньги везде считаются как quantity * unit_price (учёт количества).
-- =====================================================================

-- Запрос 1. Цель: 5 самых дорогих товаров в диапазоне цен 5 000–20 000 ₸.
-- Конструкции: WHERE, BETWEEN, ORDER BY, LIMIT
SELECT product_id, name, sku, price
FROM products
WHERE price BETWEEN 5000 AND 20000
ORDER BY price DESC
LIMIT 5;

-- Запрос 2. Цель: уникальные названия дисков/фрез из категорий «Фрезерные диски» (6) и «Боры, фрезы и полировка» (7).
-- Конструкции: ILIKE, IN, DISTINCT
SELECT DISTINCT name AS product_name
FROM products
WHERE (name ILIKE '%диск%' OR name ILIKE '%фреза%')
  AND category_id IN (6, 7)
ORDER BY product_name;

-- Запрос 3. Цель: найти товары без описания и показать статус заполнения карточки.
-- Конструкции: IS NULL, CASE
SELECT
    product_id,
    name,
    description,
    CASE
        WHEN description IS NULL THEN 'Нужно заполнить описание'
        ELSE 'Описание есть'
    END AS description_status
FROM products
WHERE description IS NULL
ORDER BY product_id;

-- Запрос 4. Цель: показать, кто, когда и какие товары заказал (с суммой по позиции).
-- Конструкции: INNER JOIN четырёх таблиц
SELECT
    o.order_id,
    o.order_date::date           AS order_date,
    c.full_name                  AS customer,
    p.name                       AS product,
    oi.quantity,
    oi.quantity * oi.unit_price  AS line_total
FROM orders o
INNER JOIN customers   c  ON c.customer_id = o.customer_id
INNER JOIN order_items oi ON oi.order_id   = o.order_id
INNER JOIN products    p  ON p.product_id  = oi.product_id
ORDER BY o.order_id, p.name;

-- Запрос 5. Цель: найти клиентов, которые ни разу не делали заказ.
-- Конструкции: LEFT JOIN + IS NULL
SELECT c.customer_id, c.full_name, c.city
FROM customers c
LEFT JOIN orders o ON o.customer_id = c.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id;

-- Запрос 6. Цель: по каждому клиенту — число заказов, общая сумма и средний чек.
-- Суммы заказов считаются заранее во вложенном запросе, чтобы JOIN с позициями
-- не раздувал COUNT (избегаем двойного подсчёта). Отменённые заказы не учитываются.
-- Конструкции: GROUP BY, COUNT, SUM, AVG
SELECT
    c.customer_id,
    c.full_name,
    COUNT(ot.order_id)               AS orders_count,
    SUM(ot.order_total)              AS total_spent,
    ROUND(AVG(ot.order_total), 2)    AS avg_order_total
FROM customers c
INNER JOIN (
    SELECT o.order_id, o.customer_id, SUM(oi.quantity * oi.unit_price) AS order_total
    FROM orders o
    INNER JOIN order_items oi ON oi.order_id = o.order_id
    WHERE o.status <> 'cancelled'
    GROUP BY o.order_id, o.customer_id
) AS ot ON ot.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
ORDER BY total_spent DESC;

-- Запрос 7. Цель: клиенты, у которых 3 и более заказов (постоянные покупатели).
-- Конструкции: GROUP BY, HAVING
SELECT c.customer_id, c.full_name, COUNT(o.order_id) AS orders_count
FROM customers c
INNER JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.full_name
HAVING COUNT(o.order_id) >= 3
ORDER BY orders_count DESC, c.customer_id;

-- Запрос 8. Цель: товары дороже средней цены по всему каталогу.
-- Конструкции: подзапрос
SELECT product_id, name, price
FROM products
WHERE price > (SELECT AVG(price) FROM products)
ORDER BY price DESC;

-- Запрос 9. Цель: выручка по категориям (без отменённых заказов) и выбор лидеров —
-- категорий с выручкой выше средней по категориям.
-- Конструкции: CTE (WITH)
WITH category_revenue AS (
    SELECT
        cat.category_id,
        cat.name                           AS category_name,
        SUM(oi.quantity * oi.unit_price)   AS revenue
    FROM categories cat
    INNER JOIN products    p  ON p.category_id = cat.category_id
    INNER JOIN order_items oi ON oi.product_id = p.product_id
    INNER JOIN orders      o  ON o.order_id    = oi.order_id
    WHERE o.status <> 'cancelled'
    GROUP BY cat.category_id, cat.name
)
SELECT category_name, revenue
FROM category_revenue
WHERE revenue > (SELECT AVG(revenue) FROM category_revenue)
ORDER BY revenue DESC;

-- Запрос 10. Цель: пронумеровать товары по цене внутри каждой категории (1 — самый дорогой).
-- Конструкции: оконная функция ROW_NUMBER, OVER, PARTITION BY
SELECT
    c.name  AS category_name,
    p.name  AS product_name,
    p.price,
    ROW_NUMBER() OVER (PARTITION BY p.category_id ORDER BY p.price DESC) AS price_rank
FROM products p
INNER JOIN categories c ON c.category_id = p.category_id
ORDER BY c.name, price_rank;
