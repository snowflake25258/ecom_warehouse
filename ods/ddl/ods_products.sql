-- ODS：products（外部表，文本存储，dt 为抽取批次日期）
CREATE DATABASE IF NOT EXISTS ods;
DROP TABLE IF EXISTS ods.ods_products;
CREATE EXTERNAL TABLE ods.ods_products (
  product_id     BIGINT,
  product_name   STRING,
  category       STRING,
  sale_price     STRING,
  update_time    STRING
) PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '/daas/ods/retail_exam/products';
