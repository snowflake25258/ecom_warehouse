-- ODS：order_items（外部表，文本存储，dt 为抽取批次日期）
CREATE DATABASE IF NOT EXISTS ods;
DROP TABLE IF EXISTS ods.ods_order_items;
CREATE EXTERNAL TABLE ods.ods_order_items (
  item_id        BIGINT,
  order_id       BIGINT,
  product_id     BIGINT,
  quantity       STRING,
  unit_price     STRING,
  discount_amount STRING,
  line_amount    STRING,
  update_time    STRING
) PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '/daas/ods/retail_exam/order_items';
