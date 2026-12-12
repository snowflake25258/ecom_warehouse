INSERT OVERWRITE TABLE dws.dws_province_category_day
SELECT p.pay_date, o.province, pr.category,
       round(sum(i.line_amount), 2) AS pay_amount,
       sum(i.quantity)              AS pay_item_cnt,
       count(DISTINCT p.order_id)   AS pay_order_cnt
FROM dwd.dwd_payment p
JOIN dwd.dwd_order o      ON p.order_id = o.order_id
JOIN dwd.dwd_order_item i ON o.order_id = i.order_id
JOIN dim.dim_product pr   ON i.product_id = pr.product_id
WHERE p.payment_status = 'SUCCESS'
GROUP BY p.pay_date, o.province, pr.category;
