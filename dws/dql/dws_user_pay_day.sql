INSERT OVERWRITE TABLE dws.dws_user_pay_day
SELECT a.pay_date, a.user_id,
       round(a.pay_amount, 2)      AS pay_amount,
       a.pay_order_cnt,
       coalesce(b.pay_item_cnt, 0) AS pay_item_cnt,
       f.first_pay_date
FROM (
  SELECT p.pay_date, o.user_id, sum(p.payment_amount) AS pay_amount, count(DISTINCT p.order_id) AS pay_order_cnt
  FROM dwd.dwd_payment p JOIN dwd.dwd_order o ON p.order_id = o.order_id
  WHERE p.payment_status = 'SUCCESS'
  GROUP BY p.pay_date, o.user_id
) a
LEFT JOIN (
  SELECT p.pay_date, o.user_id, sum(i.quantity) AS pay_item_cnt
  FROM dwd.dwd_payment p
  JOIN dwd.dwd_order o      ON p.order_id = o.order_id
  JOIN dwd.dwd_order_item i ON o.order_id = i.order_id
  WHERE p.payment_status = 'SUCCESS'
  GROUP BY p.pay_date, o.user_id
) b ON a.pay_date = b.pay_date AND a.user_id = b.user_id
LEFT JOIN (
  SELECT o.user_id, min(p.pay_date) AS first_pay_date
  FROM dwd.dwd_payment p JOIN dwd.dwd_order o ON p.order_id = o.order_id
  WHERE p.payment_status = 'SUCCESS'
  GROUP BY o.user_id
) f ON a.user_id = f.user_id;
