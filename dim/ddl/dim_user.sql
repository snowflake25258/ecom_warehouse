CREATE DATABASE IF NOT EXISTS dim;
DROP TABLE IF EXISTS dim.dim_user;
CREATE TABLE dim.dim_user (
  user_id BIGINT,
  user_name STRING,
  province STRING,
  register_time TIMESTAMP,
  update_time TIMESTAMP
) USING ORC;
