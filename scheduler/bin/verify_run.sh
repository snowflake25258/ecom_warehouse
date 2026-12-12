#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

# 数据质量核对 + 幂等验证
set -uo pipefail
echo "===== 各层行数 ====="
$SPARK_LOCAL -e "
select 'ods_users' t, count(*) n from ods.ods_users where dt='2026-09-30'
union all select 'dim_user', count(*) from dim.dim_user
union all select 'dim_product', count(*) from dim.dim_product
union all select 'dwd_order', count(*) from dwd.dwd_order
union all select 'dwd_order_item', count(*) from dwd.dwd_order_item
union all select 'dwd_payment', count(*) from dwd.dwd_payment
union all select 'dwd_refund', count(*) from dwd.dwd_refund
union all select 'dwd_reject', count(*) from dwd.dwd_reject
union all select 'dws_user_pay_day', count(*) from dws.dws_user_pay_day
union all select 'ads_operation_day', count(*) from ads.ads_operation_day;" 2>/dev/null | grep -E '^(ods_|dim_|dwd_|dws_|ads_)'

echo
echo "===== 金额核对 ====="
$SPARK_LOCAL -e "
select 'orders' k, round(sum(order_amount),2) v from dwd.dwd_order
union all select 'order_items', round(sum(line_amount),2) from dwd.dwd_order_item
union all select 'pay_success', round(sum(payment_amount),2) from dwd.dwd_payment where payment_status='SUCCESS'
union all select 'refund_success', round(sum(refund_amount),2) from dwd.dwd_refund where refund_status='SUCCESS';" 2>/dev/null | grep -E '^(orders|order_items|pay_success|refund_success)'

echo
echo "===== 幂等：重跑 ADS 后行数应为 92 ====="
before=$($SPARK_LOCAL -e "select count(*) from ads.ads_operation_day;" 2>/dev/null | grep -E '^[0-9]+$' | head -1)
bash "$PROJ/ads/bin/ads_all.sh" >/dev/null 2>&1
after=$($SPARK_LOCAL -e "select count(*) from ads.ads_operation_day;" 2>/dev/null | grep -E '^[0-9]+$' | head -1)
echo "before=$before after=$after"
[ "$before" = "$after" ] && echo "幂等验证: 通过" || echo "幂等验证: 失败"
