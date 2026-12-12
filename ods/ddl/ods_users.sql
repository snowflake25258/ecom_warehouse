-- ODS：users（外部表，文本存储，dt 为抽取批次日期）
CREATE DATABASE IF NOT EXISTS ods;
DROP TABLE IF EXISTS ods.ods_users;
CREATE EXTERNAL TABLE ods.ods_users (
  user_id        BIGINT,
  user_name      STRING,
  province       STRING,
  register_time  STRING,
  update_time    STRING
) PARTITIONED BY (dt STRING)
ROW FORMAT DELIMITED FIELDS TERMINATED BY '\t'
STORED AS TEXTFILE
LOCATION '/daas/ods/retail_exam/users';
