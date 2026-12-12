CREATE DATABASE IF NOT EXISTS dwd;
DROP TABLE IF EXISTS dwd.dwd_payment;
CREATE TABLE dwd.dwd_payment (
  payment_id BIGINT,
  order_id BIGINT,
  payment_time TIMESTAMP,
  payment_status STRING,
  payment_amount DECIMAL(18,2),
  channel STRING,
  update_time TIMESTAMP
) USING ORC
PARTITIONED BY (pay_date DATE);
