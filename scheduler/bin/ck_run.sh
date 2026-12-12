#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

# CK：同步 ADS/DWS 到 ClickHouse
LOG_DIR=${LOG_DIR:-/root/ecom_warehouse/logs}
mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/ck_run_$(date +%Y%m%d_%H%M%S).log"
echo "[$(date '+%F %T')] start ck_run" | tee -a "$LOG"
bash "$PROJ/ck/bin/ck_sync.sh" 2>&1 | tee -a "$LOG"
rc=${PIPESTATUS[0]}
echo "[$(date '+%F %T')] ck_run exit=$rc" | tee -a "$LOG"
exit $rc
