-- =====================================================================
-- 01_schema.sql
-- Итоговый проект PostgreSQL: интернет-магазин зуботехнических материалов
-- Порядок: родительские таблицы создаются раньше зависимых
-- =====================================================================

-- Очистка (позволяет перезапускать скрипт на той же базе)
DROP TABLE IF EXISTS order_items   CASCADE;
DROP TABLE IF EXISTS orders        CASCADE;
DROP TABLE IF EXISTS products      CASCADE;
DROP TABLE IF EXISTS manufacturers CASCADE;
DROP TABLE IF EXISTS categories    CASCADE;
DROP TABLE IF EXISTS customers     CASCADE;

-- ---------------------------------------------------------------------
-- 1. customers — клиенты (зубные техники, лаборатории)
-- ---------------------------------------------------------------------
CREATE TABLE customers (
    customer_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name      varchar(100) NOT NULL,
    lab_name       varchar(150),                          -- может быть NULL (частный техник)
    email          varchar(120) NOT NULL UNIQUE,
    phone          varchar(30),
    city           varchar(60)  NOT NULL,
    registered_at  timestamp    NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- 2. categories — категории материалов
-- ---------------------------------------------------------------------
CREATE TABLE categories (
    category_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name           varchar(80) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- 3. manufacturers — производители
-- ---------------------------------------------------------------------
CREATE TABLE manufacturers (
    manufacturer_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name            varchar(100) NOT NULL UNIQUE,
    country         varchar(60)  NOT NULL
);

-- ---------------------------------------------------------------------
-- 4. products — товары (связь 1:N с categories и manufacturers)
-- ---------------------------------------------------------------------
CREATE TABLE products (
    product_id      integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name            varchar(150)  NOT NULL,
    sku             varchar(30)   NOT NULL UNIQUE,        -- артикул
    description     text,                                 -- может быть NULL
    price           numeric(10,2) NOT NULL CHECK (price >= 0),
    stock_qty       integer       NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    category_id     integer       NOT NULL REFERENCES categories(category_id),
    manufacturer_id integer       NOT NULL REFERENCES manufacturers(manufacturer_id)
);

-- ---------------------------------------------------------------------
-- 5. orders — заказы (связь 1:N с customers)
-- ---------------------------------------------------------------------
CREATE TABLE orders (
    order_id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    customer_id  integer     NOT NULL REFERENCES customers(customer_id),
    order_date   timestamp   NOT NULL DEFAULT now(),
    status       varchar(20) NOT NULL DEFAULT 'new'
                 CHECK (status IN ('new', 'paid', 'shipped', 'delivered', 'cancelled'))
);

-- ---------------------------------------------------------------------
-- 6. order_items — позиции заказа (M:N между orders и products)
-- ---------------------------------------------------------------------
CREATE TABLE order_items (
    order_id    integer       NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_id  integer       NOT NULL REFERENCES products(product_id),
    quantity    integer       NOT NULL CHECK (quantity > 0),
    unit_price  numeric(10,2) NOT NULL CHECK (unit_price >= 0),  -- цена на момент покупки
    PRIMARY KEY (order_id, product_id)
);
