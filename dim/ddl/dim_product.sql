CREATE DATABASE IF NOT EXISTS dim;
DROP TABLE IF EXISTS dim.dim_product;
CREATE TABLE dim.dim_product (
  product_id BIGINT,
  product_name STRING,
  category STRING,
  sale_price DECIMAL(18,2),
  update_time TIMESTAMP
) USING ORC;
