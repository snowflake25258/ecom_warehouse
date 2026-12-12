-- CK 侧常用抽查（clickhouse-client --port 9001 --password 123456 --multiquery）
SELECT count() AS days, min(stat_date), max(stat_date) FROM ads.ads_operation_day;

-- 全期汇总
SELECT round(sum(pay_amount),2) pay_amount, sum(pay_order_cnt) orders,
       round(sum(refund_amount),2) refund, round(sum(net_amount),2) net
FROM ads.ads_operation_day;

-- 支付/退款/净收款趋势（可给 FineBI 参考）
SELECT stat_date, pay_amount, refund_amount, net_amount FROM ads.ads_operation_day ORDER BY stat_date;

-- 省份 Top10
SELECT province, round(sum(pay_amount),2) amt FROM ads.ads_province_day
GROUP BY province ORDER BY amt DESC LIMIT 10;

-- 品类占比
SELECT category, round(sum(pay_amount),2) amt FROM ads.ads_category_day
GROUP BY category ORDER BY amt DESC;

-- 日期范围内支付用户去重（不能把每日 UV 相加）
SELECT uniqExact(user_id) FROM ads.dws_user_pay_day
WHERE pay_date BETWEEN '2026-07-01' AND '2026-09-30';
