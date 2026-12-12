set hive.exec.dynamic.partition=true;
set hive.exec.dynamic.partition.mode=nonstrict;
set spark.sql.sources.partitionOverwriteMode=dynamic;
INSERT OVERWRITE TABLE dwd.dwd_refund PARTITION (refund_date)
SELECT refund_id, order_id, item_id,
       cast(refund_time   AS timestamp)     AS refund_time,
       refund_status,
       cast(refund_amount AS decimal(18,2)) AS refund_amount,
       cast(update_time   AS timestamp)     AS update_time,
       to_date(refund_time)                 AS refund_date
FROM (
  SELECT refund_id, order_id, item_id, refund_time, refund_status, refund_amount, update_time,
         row_number() OVER (PARTITION BY refund_id ORDER BY update_time DESC) AS rn
  FROM ods.ods_refunds WHERE dt = '${DT}'
) t WHERE rn = 1;
