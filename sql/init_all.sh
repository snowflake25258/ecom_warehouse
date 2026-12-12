#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

# 一键初始化：建库 + 导入业务数据 + 建 ODS 表
echo "===== 1. 建库 ====="
$SPARK_LOCAL -f "$PROJ/sql/01_create_database.sql" 2>&1 | grep -E 'Time taken|Error' | tail -3
mysql -uroot -p123456 < /dev/null 2>/dev/null
mysql -uroot -p123456 -e "CREATE DATABASE IF NOT EXISTS retail_exam_large CHARACTER SET utf8mb4;"

echo "===== 2. 导入业务数据 ====="
mysql -uroot -p123456 retail_exam_large < /root/biz_data.sql
mysql -uroot -p123456 -N -e "select 'orders',count(*) from retail_exam_large.orders;"

echo "===== 3. ODS 抽取 ====="
bash "$PROJ/ods/bin/ods_all.sh"
