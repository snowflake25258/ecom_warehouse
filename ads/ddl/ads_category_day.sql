CREATE DATABASE IF NOT EXISTS ads;
DROP TABLE IF EXISTS ads.ads_category_day;
CREATE TABLE ads.ads_category_day (
  pay_date DATE,
  category STRING,
  pay_amount DECIMAL(18,2),
  pay_item_cnt BIGINT
) USING ORC;
