INSERT OVERWRITE TABLE dwd.dwd_reject
SELECT 'ORDER_AMOUNT_MISMATCH' AS rule, cast(o.order_id AS string) AS biz_id,
       concat('order_amount=', o.order_amount, ', items_sum=', i.items_sum) AS detail
FROM dwd.dwd_order o
JOIN (SELECT order_id, round(sum(line_amount),2) items_sum FROM dwd.dwd_order_item GROUP BY order_id) i
  ON o.order_id = i.order_id
WHERE abs(o.order_amount - i.items_sum) > 0.001
UNION ALL
SELECT 'PAY_AMOUNT_MISMATCH', cast(p.order_id AS string),
       concat('pay=', p.payment_amount, ', order=', o.order_amount)
FROM dwd.dwd_payment p JOIN dwd.dwd_order o ON p.order_id = o.order_id
WHERE p.payment_status = 'SUCCESS' AND abs(p.payment_amount - o.order_amount) > 0.001
UNION ALL
SELECT 'REFUND_OVER_PAY', cast(r.order_id AS string), concat('refund=', r.refund_sum, ', pay=', p.pay_sum)
FROM (SELECT order_id, round(sum(refund_amount),2) refund_sum FROM dwd.dwd_refund WHERE refund_status='SUCCESS' GROUP BY order_id) r
JOIN (SELECT order_id, round(sum(payment_amount),2) pay_sum FROM dwd.dwd_payment WHERE payment_status='SUCCESS' GROUP BY order_id) p
  ON r.order_id = p.order_id
WHERE r.refund_sum > p.pay_sum + 0.001;
