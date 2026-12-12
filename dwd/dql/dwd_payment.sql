set hive.exec.dynamic.partition=true;
set hive.exec.dynamic.partition.mode=nonstrict;
set spark.sql.sources.partitionOverwriteMode=dynamic;
INSERT OVERWRITE TABLE dwd.dwd_payment PARTITION (pay_date)
SELECT payment_id, order_id,
       cast(payment_time   AS timestamp)     AS payment_time,
       payment_status,
       cast(payment_amount AS decimal(18,2)) AS payment_amount,
       channel,
       cast(update_time    AS timestamp)     AS update_time,
       to_date(payment_time)                 AS pay_date
FROM (
  SELECT payment_id, order_id, payment_time, payment_status, payment_amount, channel, update_time,
         row_number() OVER (PARTITION BY payment_id ORDER BY update_time DESC) AS rn
  FROM ods.ods_payments WHERE dt = '${DT}'
) t WHERE rn = 1;
