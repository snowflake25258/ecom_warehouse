#!/usr/bin/env bash
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
SPARK_LOCAL="spark-sql --master local[2] --driver-memory 2g --conf spark.sql.shuffle.partitions=8 --conf spark.default.parallelism=8"

$SPARK_LOCAL -f "$PROJ/dws/ddl/dws_province_category_day.sql" 2>&1 | grep -E 'Time taken|Error' | tail -2
sed "s|\${DT}|$DT|g" "$PROJ/dws/dql/dws_province_category_day.sql" > /tmp/dws_province_category_day_dql.sql
$SPARK_LOCAL -f /tmp/dws_province_category_day_dql.sql 2>&1 | grep -E 'Time taken|Error' | tail -2
$SPARK_LOCAL -e "select 'dws_province_category_day' t, count(*) n from dws.dws_province_category_day;" 2>/dev/null | grep -E '^dws_province_category_day'
