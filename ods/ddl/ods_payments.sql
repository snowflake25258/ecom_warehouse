-- ODS：payments（外部表，文本存储，dt 为抽取批次日期）
CREATE DATABASE IF NOT EXISTS ods;
DROP TABLE IF EXISTS ods.ods_payments;
CREATE EXTERNAL TABLE ods.ods_payments (
  payment_id     BIGINT,
  order_id       BIGINT,
  payment_time   STRING,
  payment_status STRING,
  payment_amount STRING,
  channel        STRING,
  update_time    STRING
) PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '/daas/ods/retail_exam/payments';
