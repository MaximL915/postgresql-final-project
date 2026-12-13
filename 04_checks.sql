-- =====================================================================
-- 04_checks.sql — CRUD, транзакции и проверка ограничений
-- Основной сценарий выполняется без ошибок. Ошибочные команды закомментированы.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. INSERT / UPDATE / DELETE на тестовой записи внутри транзакции с ROLLBACK
-- ---------------------------------------------------------------------
BEGIN;

-- Состояние ДО: тестового товара нет
SELECT COUNT(*) AS test_products_before FROM products WHERE sku = 'TEST-001';

-- INSERT
INSERT INTO products (name, sku, description, price, stock_qty, category_id, manufacturer_id)
VALUES ('Тестовый товар', 'TEST-001', 'Временная запись', 1000.00, 5, 2, 1);

-- UPDATE
UPDATE products SET price = 1500.00, stock_qty = 10 WHERE sku = 'TEST-001';

-- Состояние ВНУТРИ транзакции
SELECT product_id, name, price, stock_qty FROM products WHERE sku = 'TEST-001';

-- DELETE
DELETE FROM products WHERE sku = 'TEST-001';
SELECT COUNT(*) AS test_products_after_delete FROM products WHERE sku = 'TEST-001';

-- Снова INSERT, чтобы показать откат именно вставленной записи
INSERT INTO products (name, sku, price, stock_qty, category_id, manufacturer_id)
VALUES ('Тестовый товар', 'TEST-001', 1000.00, 5, 2, 1);
SELECT COUNT(*) AS test_products_before_rollback FROM products WHERE sku = 'TEST-001';

ROLLBACK;  -- отменяем всё

-- Состояние ПОСЛЕ отката: записи нет, как будто ничего не было
SELECT COUNT(*) AS test_products_after_rollback FROM products WHERE sku = 'TEST-001';

-- ---------------------------------------------------------------------
-- 2. Отдельная транзакция с COMMIT (допустимое изменение тестовых данных)
-- ---------------------------------------------------------------------
BEGIN;

INSERT INTO customers (full_name, lab_name, email, phone, city)
VALUES ('Тестовый Клиент', 'Тест-Лаб', 'commit.test@example.com', '+77019999999', 'Алматы')
ON CONFLICT (email) DO NOTHING;

UPDATE customers SET city = 'Астана' WHERE email = 'commit.test@example.com';

COMMIT;  -- изменения сохранены навсегда

SELECT customer_id, full_name, city FROM customers WHERE email = 'commit.test@example.com';

-- COMMIT фиксирует изменения транзакции: они становятся постоянными и видны всем.
-- ROLLBACK отменяет все изменения с момента BEGIN: база возвращается в прежнее состояние.

-- ---------------------------------------------------------------------
-- 3. Проверка ограничений (ошибочные команды закомментированы;
--    запускайте по одной и сохраняйте сообщение PostgreSQL в evidence/)
-- ---------------------------------------------------------------------

-- 3.1. CHECK: отрицательная цена товара — ожидается ошибка check constraint
-- INSERT INTO products (name, sku, price, stock_qty, category_id, manufacturer_id)
-- VALUES ('Товар с отрицательной ценой', 'TEST-002', -100.00, 1, 1, 1);

-- 3.2. FOREIGN KEY: несуществующая категория — ожидается ошибка foreign key constraint
-- INSERT INTO products (name, sku, price, stock_qty, category_id, manufacturer_id)
-- VALUES ('Товар без категории', 'TEST-003', 1000.00, 1, 9999, 1);
