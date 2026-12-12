#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

# 抽取单表：order_items（先删目录再建空目录，DataX hdfswriter 要求 path 已存在）
DT=${DT:-2026-09-30}
BASE=/daas/ods/retail_exam/order_items
MYSQL_PASSWORD=${MYSQL_PASSWORD:-123456}

hdfs dfs -rm -r -f "$BASE" >/dev/null 2>&1
hdfs dfs -mkdir -p "$BASE/dt=$DT" >/dev/null 2>&1
sed "s|\${MYSQL_PASSWORD}|$MYSQL_PASSWORD|g" "$PROJ/ods/datax/ods_order_items.json" > /tmp/ods_order_items.json
python2 /usr/local/soft/datax/bin/datax.py /tmp/ods_order_items.json > /tmp/ods_order_items.log 2>&1
rc=$?
grep -E '读出记录总数|读写失败总数|ERROR' /tmp/ods_order_items.log | tail -2
[ $rc -eq 0 ] && echo "ods_order_items OK" || { echo "ods_order_items FAIL"; exit 1; }
hive -f "$PROJ/ods/ddl/ods_order_items.sql" >/dev/null 2>&1
hive -e "ALTER TABLE ods.ods_order_items ADD IF NOT EXISTS PARTITION (dt='$DT');" >/dev/null 2>&1
