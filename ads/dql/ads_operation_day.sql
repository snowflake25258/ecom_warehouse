INSERT OVERWRITE TABLE ads.ads_operation_day
SELECT d.stat_date,
       round(coalesce(pay.pay_amount, 0), 2) AS pay_amount,
       coalesce(pay.pay_order_cnt, 0)        AS pay_order_cnt,
       coalesce(pay.pay_user_cnt, 0)         AS pay_user_cnt,
       coalesce(pay.pay_item_cnt, 0)         AS pay_item_cnt,
       CASE WHEN coalesce(pay.pay_order_cnt, 0) = 0 THEN NULL
            ELSE round(pay.pay_amount / pay.pay_order_cnt, 4) END AS pay_aov,
       CASE WHEN coalesce(pay.pay_user_cnt, 0) = 0 THEN NULL
            ELSE round(pay.pay_amount / pay.pay_user_cnt, 4) END  AS pay_arpu,
       round(coalesce(rf.refund_amount, 0), 2) AS refund_amount,
       round(coalesce(pay.pay_amount, 0) - coalesce(rf.refund_amount, 0), 2) AS net_amount,
       coalesce(nu.new_user_cnt, 0)          AS new_pay_user_cnt,
       CASE WHEN coalesce(pay.pay_user_cnt, 0) = 0 THEN NULL
            ELSE round(coalesce(ou.old_user_cnt, 0) / pay.pay_user_cnt, 4) END AS old_user_ratio
FROM (SELECT date_add(to_date('2026-07-01'), i) AS stat_date
      FROM (SELECT explode(sequence(0, 91)) AS i) q) d
LEFT JOIN (
  SELECT pay_date, sum(pay_amount) pay_amount, sum(pay_order_cnt) pay_order_cnt,
         count(DISTINCT user_id) pay_user_cnt, sum(pay_item_cnt) pay_item_cnt
  FROM dws.dws_user_pay_day GROUP BY pay_date
) pay ON d.stat_date = pay.pay_date
LEFT JOIN (SELECT refund_date, sum(refund_amount) refund_amount FROM dws.dws_refund_day GROUP BY refund_date) rf
  ON d.stat_date = rf.refund_date
LEFT JOIN (SELECT pay_date, count(DISTINCT user_id) new_user_cnt FROM dws.dws_user_pay_day
           WHERE first_pay_date = pay_date GROUP BY pay_date) nu
  ON d.stat_date = nu.pay_date
LEFT JOIN (SELECT pay_date, count(DISTINCT user_id) old_user_cnt FROM dws.dws_user_pay_day
           WHERE first_pay_date < pay_date GROUP BY pay_date) ou
  ON d.stat_date = ou.pay_date
ORDER BY d.stat_date;
