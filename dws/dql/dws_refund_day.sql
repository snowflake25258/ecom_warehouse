INSERT OVERWRITE TABLE dws.dws_refund_day
SELECT refund_date,
       round(sum(refund_amount), 2) AS refund_amount,
       count(*)                     AS refund_cnt,
       count(DISTINCT order_id)     AS refund_order_cnt
FROM dwd.dwd_refund
WHERE refund_status = 'SUCCESS'
GROUP BY refund_date;
