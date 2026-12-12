#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

DT=${DT:-2026-09-30}
export DT
for t in users products orders order_items payments refunds; do
  echo "===== ods_$t ====="
  bash "$PROJ/ods/bin/ods_$t.sh" || exit 1
done
echo
echo "===== ODS 行数校验 ====="
$SPARK_LOCAL -e "
select 'users' t, count(*) n from ods.ods_users where dt='$DT'
union all select 'products', count(*) from ods.ods_products where dt='$DT'
union all select 'orders', count(*) from ods.ods_orders where dt='$DT'
union all select 'order_items', count(*) from ods.ods_order_items where dt='$DT'
union all select 'payments', count(*) from ods.ods_payments where dt='$DT'
union all select 'refunds', count(*) from ods.ods_refunds where dt='$DT';" 2>/dev/null | grep -E '^(users|products|orders|order_items|payments|refunds)'
