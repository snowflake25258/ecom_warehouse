#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

for t in ads_operation_day ads_province_day ads_category_day; do
  echo "===== $t ====="
  bash "$PROJ/ads/bin/$t.sh" || exit 1
done
echo
echo "===== 10 项指标全期汇总 ====="
$SPARK_LOCAL -e "select count(*) days, min(stat_date) d1, max(stat_date) d2,
  round(sum(pay_amount),2) pay_amount, sum(pay_order_cnt) orders, round(sum(refund_amount),2) refund,
  round(sum(net_amount),2) net from ads.ads_operation_day;" 2>/dev/null | grep -E '^[0-9]'
