CREATE DATABASE IF NOT EXISTS dwd;
DROP TABLE IF EXISTS dwd.dwd_order;
CREATE TABLE dwd.dwd_order (
  order_id BIGINT,
  user_id BIGINT,
  order_time TIMESTAMP,
  order_status STRING,
  order_amount DECIMAL(18,2),
  province STRING,
  update_time TIMESTAMP
) USING ORC
PARTITIONED BY (order_date DATE);
