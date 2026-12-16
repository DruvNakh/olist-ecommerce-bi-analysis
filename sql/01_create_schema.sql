CREATE SCHEMA IF NOT EXISTS olist;

CREATE TABLE olist.customers (
    customer_id              VARCHAR(32) PRIMARY KEY,
    customer_unique_id       VARCHAR(32) NOT NULL,
    customer_zip_code_prefix CHAR(5)     NOT NULL,
    customer_city            TEXT        NOT NULL,
    customer_state           CHAR(2)     NOT NULL
);

CREATE TABLE olist.sellers (
    seller_id              VARCHAR(32) PRIMARY KEY,
    seller_zip_code_prefix CHAR(5)     NOT NULL,
    seller_city            TEXT        NOT NULL,
    seller_state           CHAR(2)     NOT NULL
);

CREATE TABLE olist.products (
    product_id                    VARCHAR(32) PRIMARY KEY,
    product_category_name         TEXT        NOT NULL,
    product_name_length           INTEGER,
    product_description_length    INTEGER,
    product_photos_qty            INTEGER,
    product_weight_g              INTEGER,
    product_length_cm             INTEGER,
    product_height_cm             INTEGER,
    product_width_cm              INTEGER,
    product_category_name_english TEXT        NOT NULL
);

CREATE TABLE olist.orders (
    order_id                      VARCHAR(32) PRIMARY KEY,
    customer_id                   VARCHAR(32) NOT NULL REFERENCES olist.customers (customer_id),
    order_status                  TEXT        NOT NULL
        CHECK (order_status IN ('created','approved','invoiced','processing',
                                'shipped','delivered','unavailable','canceled')),
    order_purchase_timestamp      TIMESTAMP   NOT NULL,
    order_approved_at             TIMESTAMP,
    order_delivered_carrier_date  TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP   NOT NULL
);

CREATE TABLE olist.order_items (
    order_id            VARCHAR(32)   NOT NULL REFERENCES olist.orders (order_id),
    order_item_id       INTEGER       NOT NULL,
    product_id          VARCHAR(32)   NOT NULL REFERENCES olist.products (product_id),
    seller_id           VARCHAR(32)   NOT NULL REFERENCES olist.sellers (seller_id),
    shipping_limit_date TIMESTAMP,
    price               NUMERIC(10,2) NOT NULL CHECK (price > 0),
    freight_value       NUMERIC(10,2) NOT NULL CHECK (freight_value >= 0),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE olist.order_payments (
    order_id             VARCHAR(32)   NOT NULL REFERENCES olist.orders (order_id),
    payment_sequential   INTEGER       NOT NULL,
    payment_type         TEXT          NOT NULL,
    payment_installments INTEGER       NOT NULL,
    payment_value        NUMERIC(10,2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential)
);

CREATE TABLE olist.order_reviews (
    review_id               VARCHAR(32) NOT NULL,
    order_id                VARCHAR(32) PRIMARY KEY REFERENCES olist.orders (order_id),
    review_score            SMALLINT    NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title    TEXT,
    review_comment_message  TEXT,
    review_creation_date    TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

-- Indexes on join/filter columns not already covered by a primary key
CREATE INDEX idx_orders_customer   ON olist.orders (customer_id);
CREATE INDEX idx_orders_purchase   ON olist.orders (order_purchase_timestamp);
CREATE INDEX idx_items_product     ON olist.order_items (product_id);
CREATE INDEX idx_items_seller      ON olist.order_items (seller_id);
CREATE INDEX idx_customers_unique  ON olist.customers (customer_unique_id);