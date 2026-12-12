CREATE DATABASE IF NOT EXISTS dwd;
DROP TABLE IF EXISTS dwd.dwd_reject;
CREATE TABLE dwd.dwd_reject (
  rule STRING,
  biz_id STRING,
  detail STRING
) USING ORC;
