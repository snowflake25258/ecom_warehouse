-- 6 张业务表（源库 retail_exam_large）
-- 实际数据用 业务数据_MySQL.sql 导入，这里只留结构便于核对
CREATE TABLE IF NOT EXISTS users (
  user_id       BIGINT      NOT NULL PRIMARY KEY,
  user_name     VARCHAR(30) NOT NULL,
  province      VARCHAR(20) NOT NULL,
  register_time DATETIME    NOT NULL,
  update_time   DATETIME    NOT NULL
);
CREATE TABLE IF NOT EXISTS products (
  product_id   BIGINT       NOT NULL PRIMARY KEY,
  product_name VARCHAR(60)  NOT NULL,
  category     VARCHAR(30)  NOT NULL,
  sale_price   DECIMAL(12,2) NOT NULL,
  update_time  DATETIME     NOT NULL
);
CREATE TABLE IF NOT EXISTS orders (
  order_id     BIGINT       NOT NULL PRIMARY KEY,
  user_id      BIGINT       NOT NULL,
  order_time   DATETIME     NOT NULL,
  order_status VARCHAR(20)  NOT NULL,
  order_amount DECIMAL(12,2) NOT NULL,
  province     VARCHAR(20)  NOT NULL,
  update_time  DATETIME     NOT NULL
);
CREATE TABLE IF NOT EXISTS order_items (
  item_id         BIGINT       NOT NULL PRIMARY KEY,
  order_id        BIGINT       NOT NULL,
  product_id      BIGINT       NOT NULL,
  quantity        INT          NOT NULL,
  unit_price      DECIMAL(12,2) NOT NULL,
  discount_amount DECIMAL(12,2) NOT NULL,
  line_amount     DECIMAL(12,2) NOT NULL,
  update_time     DATETIME     NOT NULL
);
CREATE TABLE IF NOT EXISTS payments (
  payment_id     BIGINT       NOT NULL PRIMARY KEY,
  order_id       BIGINT       NOT NULL,
  payment_time   DATETIME     NOT NULL,
  payment_status VARCHAR(20)  NOT NULL,
  payment_amount DECIMAL(12,2) NOT NULL,
  channel        VARCHAR(20)  NOT NULL,
  update_time    DATETIME     NOT NULL
);
CREATE TABLE IF NOT EXISTS refunds (
  refund_id     BIGINT       NOT NULL PRIMARY KEY,
  order_id      BIGINT       NOT NULL,
  item_id       BIGINT       NOT NULL,
  refund_time   DATETIME     NOT NULL,
  refund_status VARCHAR(20)  NOT NULL,
  refund_amount DECIMAL(12,2) NOT NULL,
  update_time   DATETIME     NOT NULL
);
