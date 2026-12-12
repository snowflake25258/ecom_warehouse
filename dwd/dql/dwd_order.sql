set hive.exec.dynamic.partition=true;
set hive.exec.dynamic.partition.mode=nonstrict;
set spark.sql.sources.partitionOverwriteMode=dynamic;
INSERT OVERWRITE TABLE dwd.dwd_order PARTITION (order_date)
SELECT order_id, user_id,
       cast(order_time   AS timestamp)     AS order_time,
       order_status,
       cast(order_amount AS decimal(18,2)) AS order_amount,
       province,
       cast(update_time  AS timestamp)     AS update_time,
       to_date(order_time)                 AS order_date
FROM (
  SELECT order_id, user_id, order_time, order_status, order_amount, province, update_time,
         row_number() OVER (PARTITION BY order_id ORDER BY update_time DESC) AS rn
  FROM ods.ods_orders WHERE dt = '${DT}'
) t WHERE rn = 1;
