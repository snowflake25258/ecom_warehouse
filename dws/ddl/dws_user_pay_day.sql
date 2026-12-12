CREATE DATABASE IF NOT EXISTS dws;
DROP TABLE IF EXISTS dws.dws_user_pay_day;
CREATE TABLE dws.dws_user_pay_day (
  pay_date DATE,
  user_id BIGINT,
  pay_amount DECIMAL(18,2),
  pay_order_cnt BIGINT,
  pay_item_cnt BIGINT,
  first_pay_date DATE
) USING ORC;
