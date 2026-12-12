INSERT OVERWRITE TABLE dim.dim_product
SELECT product_id,
       product_name,
       category,
       cast(sale_price AS decimal(18,2)) AS sale_price,
       cast(update_time AS timestamp)    AS update_time
FROM (
  SELECT product_id, product_name, category, sale_price, update_time,
         row_number() OVER (PARTITION BY product_id ORDER BY update_time DESC) AS rn
  FROM ods.ods_products WHERE dt = '${DT}'
) t WHERE rn = 1;
