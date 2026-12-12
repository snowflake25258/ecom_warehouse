#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

# 全链路：ODS -> DIM -> DWD -> DWS -> ADS -> CK
set -uo pipefail
START=$(date +%s)
for step in ods_run dim_run dwd_run dws_run ads_run ck_run; do
  echo
  echo "=============================================================="
  echo "  $step"
  echo "=============================================================="
  bash "$PROJ/scheduler/bin/$step.sh" || { echo "$step 失败，停止"; exit 1; }
done
echo
echo "全部完成，耗时 $(( $(date +%s) - START )) 秒"
