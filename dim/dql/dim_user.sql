INSERT OVERWRITE TABLE dim.dim_user
SELECT user_id,
       user_name,
       province,
       cast(register_time AS timestamp) AS register_time,
       cast(update_time   AS timestamp) AS update_time
FROM (
  SELECT user_id, user_name, province, register_time, update_time,
         row_number() OVER (PARTITION BY user_id ORDER BY update_time DESC) AS rn
  FROM ods.ods_users WHERE dt = '${DT}'
) t WHERE rn = 1;
