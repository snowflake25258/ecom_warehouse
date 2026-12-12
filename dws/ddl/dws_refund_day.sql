CREATE DATABASE IF NOT EXISTS dws;
DROP TABLE IF EXISTS dws.dws_refund_day;
CREATE TABLE dws.dws_refund_day (
  refund_date DATE,
  refund_amount DECIMAL(18,2),
  refund_cnt BIGINT,
  refund_order_cnt BIGINT
) USING ORC;
