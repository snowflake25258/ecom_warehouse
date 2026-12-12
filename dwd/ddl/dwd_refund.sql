CREATE DATABASE IF NOT EXISTS dwd;
DROP TABLE IF EXISTS dwd.dwd_refund;
CREATE TABLE dwd.dwd_refund (
  refund_id BIGINT,
  order_id BIGINT,
  item_id BIGINT,
  refund_time TIMESTAMP,
  refund_status STRING,
  refund_amount DECIMAL(18,2),
  update_time TIMESTAMP
) USING ORC
PARTITIONED BY (refund_date DATE);
