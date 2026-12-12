-- ODS：orders（外部表，文本存储，dt 为抽取批次日期）
CREATE DATABASE IF NOT EXISTS ods;
DROP TABLE IF EXISTS ods.ods_orders;
CREATE EXTERNAL TABLE ods.ods_orders (
  order_id       BIGINT,
  user_id        BIGINT,
  order_time     STRING,
  order_status   STRING,
  order_amount   STRING,
  province       STRING,
  update_time    STRING
) PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '/daas/ods/retail_exam/orders';
