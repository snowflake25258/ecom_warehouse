set hive.exec.dynamic.partition=true;
set hive.exec.dynamic.partition.mode=nonstrict;
set spark.sql.sources.partitionOverwriteMode=dynamic;
INSERT OVERWRITE TABLE dwd.dwd_order_item PARTITION (order_date)
SELECT i.item_id, i.order_id, i.product_id,
       cast(i.quantity        AS int)           AS quantity,
       cast(i.unit_price      AS decimal(18,2)) AS unit_price,
       cast(i.discount_amount AS decimal(18,2)) AS discount_amount,
       cast(i.line_amount     AS decimal(18,2)) AS line_amount,
       cast(i.update_time     AS timestamp)     AS update_time,
       o.order_date                             AS order_date
FROM (
  SELECT item_id, order_id, product_id, quantity, unit_price, discount_amount, line_amount, update_time,
         row_number() OVER (PARTITION BY item_id ORDER BY update_time DESC) AS rn
  FROM ods.ods_order_items WHERE dt = '${DT}'
) i
JOIN (SELECT order_id, order_date FROM dwd.dwd_order) o ON i.order_id = o.order_id
WHERE i.rn = 1;
