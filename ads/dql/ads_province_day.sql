INSERT OVERWRITE TABLE ads.ads_province_day
SELECT pay_date, province,
       round(sum(pay_amount), 2) AS pay_amount,
       sum(pay_item_cnt)         AS pay_item_cnt
FROM dws.dws_province_category_day
GROUP BY pay_date, province;
