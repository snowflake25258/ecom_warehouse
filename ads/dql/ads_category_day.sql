INSERT OVERWRITE TABLE ads.ads_category_day
SELECT pay_date, category,
       round(sum(pay_amount), 2) AS pay_amount,
       sum(pay_item_cnt)         AS pay_item_cnt
FROM dws.dws_province_category_day
GROUP BY pay_date, category;
