CREATE DATABASE IF NOT EXISTS ads;
DROP TABLE IF EXISTS ads.ads_province_day;
CREATE TABLE ads.ads_province_day (
  pay_date DATE,
  province STRING,
  pay_amount DECIMAL(18,2),
  pay_item_cnt BIGINT
) USING ORC;
