-- ODS：refunds（外部表，文本存储，dt 为抽取批次日期）
CREATE DATABASE IF NOT EXISTS ods;
DROP TABLE IF EXISTS ods.ods_refunds;
CREATE EXTERNAL TABLE ods.ods_refunds (
  refund_id      BIGINT,
  order_id       BIGINT,
  item_id        BIGINT,
  refund_time    STRING,
  refund_status  STRING,
  refund_amount  STRING,
  update_time    STRING
) PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '/daas/ods/retail_exam/refunds';
