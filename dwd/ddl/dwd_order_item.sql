CREATE DATABASE IF NOT EXISTS dwd;
DROP TABLE IF EXISTS dwd.dwd_order_item;
CREATE TABLE dwd.dwd_order_item (
  item_id BIGINT,
  order_id BIGINT,
  product_id BIGINT,
  quantity INT,
  unit_price DECIMAL(18,2),
  discount_amount DECIMAL(18,2),
  line_amount DECIMAL(18,2),
  update_time TIMESTAMP
) USING ORC
PARTITIONED BY (order_date DATE);
