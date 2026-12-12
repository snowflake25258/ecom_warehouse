CREATE DATABASE IF NOT EXISTS dws;
DROP TABLE IF EXISTS dws.dws_province_category_day;
CREATE TABLE dws.dws_province_category_day (
  pay_date DATE,
  province STRING,
  category STRING,
  pay_amount DECIMAL(18,2),
  pay_item_cnt BIGINT,
  pay_order_cnt BIGINT
) USING ORC;
