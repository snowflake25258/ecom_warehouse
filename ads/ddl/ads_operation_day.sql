CREATE DATABASE IF NOT EXISTS ads;
DROP TABLE IF EXISTS ads.ads_operation_day;
CREATE TABLE ads.ads_operation_day (
  stat_date DATE,
  pay_amount DECIMAL(18,2),
  pay_order_cnt BIGINT,
  pay_user_cnt BIGINT,
  pay_item_cnt BIGINT,
  pay_aov DOUBLE,
  pay_arpu DOUBLE,
  refund_amount DECIMAL(18,2),
  net_amount DECIMAL(18,2),
  new_pay_user_cnt BIGINT,
  old_user_ratio DOUBLE
) USING ORC;
