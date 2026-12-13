-- =====================================================================
-- 05_indexes.sql — индексы и анализ планов
-- Эксперимент выполняется в ОТДЕЛЬНОЙ тестовой копии базы (dental_shop_test).
-- Порядок запуска (psql):
--   psql -d postgres    -c "DROP DATABASE IF EXISTS dental_shop_test;"
--   psql -d postgres    -c "CREATE DATABASE dental_shop_test TEMPLATE dental_shop;"
--   psql -d dental_shop_test -f 05_indexes.sql
-- (при создании копии никто не должен быть подключён к dental_shop)
--
-- Выбранные индексы:
--   idx_orders_customer_id      — orders(customer_id): частый фильтр и соединение «заказы клиента»
--   idx_order_items_product_id  — order_items(product_id): соединение «где продавался товар»
--                                 (PK (order_id, product_id) этот поиск не ускоряет — product_id вторым столбцом)
-- =====================================================================

\timing off
\pset pager off

-- 1. Увеличиваем объём: 2 000 тестовых клиентов, 12 000 заказов, 12 000 позиций.
INSERT INTO customers (full_name, email, city)
SELECT 'Тестовый клиент ' || n, 'bulk' || n || '@example.com', 'Алматы'
FROM generate_series(1, 2000) AS n;

INSERT INTO orders (customer_id, order_date, status)
SELECT
    ((n * 7919) % 2000) + 13,                                   -- клиенты 13..2012
    TIMESTAMP '2025-01-01' + (n % 700) * INTERVAL '1 day',
    (ARRAY['new','paid','shipped','delivered','cancelled'])[(n % 5) + 1]
FROM generate_series(1, 12000) AS n;

INSERT INTO order_items (order_id, product_id, quantity, unit_price)
SELECT o.order_id, ((o.order_id * 5) % 24) + 1, (o.order_id % 5) + 1, p.price
FROM orders o
JOIN products p ON p.product_id = ((o.order_id * 5) % 24) + 1
WHERE o.order_id > 24;

SELECT 'orders' AS table_name, COUNT(*) AS rows_count FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items;

-- 2. ДО индексов
ANALYZE;
\echo '===== ЗАПРОС A: заказы клиента — ДО индексов (3 замера) ====='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM orders WHERE customer_id = 777;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM orders WHERE customer_id = 777;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM orders WHERE customer_id = 777;

\echo '===== ЗАПРОС B: позиции товара — ДО индексов ====='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM order_items WHERE product_id = 7;

-- 3. Создаём два B-tree индекса
CREATE INDEX idx_orders_customer_id     ON orders      USING btree (customer_id);
CREATE INDEX idx_order_items_product_id ON order_items USING btree (product_id);

-- 4. ПОСЛЕ индексов (те же данные)
ANALYZE;
\echo '===== ЗАПРОС A: заказы клиента — ПОСЛЕ индексов (3 замера) ====='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM orders WHERE customer_id = 777;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM orders WHERE customer_id = 777;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM orders WHERE customer_id = 777;

\echo '===== ЗАПРОС B: позиции товара — ПОСЛЕ индексов ====='
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM order_items WHERE product_id = 7;

-- 5. Применение индексов в основной базе (выполнить отдельно, после эксперимента):
--   psql -d dental_shop -c "CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON orders (customer_id);"
--   psql -d dental_shop -c "CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON order_items (product_id);"
