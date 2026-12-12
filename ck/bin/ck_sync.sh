#!/usr/bin/env bash
# ADS/DWS -> ClickHouse 同步
# 写入方式：Spark 导出 CSV（NULL 写 \N）-> clickhouse-client INSERT FORMAT CSV
# 重复处理：同步前 TRUNCATE；表引擎 ReplacingMergeTree(ver) 兜底
set -uo pipefail
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
PROJ=${PROJ:-/root/ecom_warehouse}
CK="clickhouse-client --port 9001 --password 123456"

echo "===== 建 CK 库表 ====="
for f in "$PROJ"/ck/ddl/*.sql; do
  $CK --multiquery < "$f" || { echo "DDL 失败: $f"; exit 1; }
done
echo "OK"

sync_table() {
  local hivetbl=$1 cktbl=$2 cols=$3 orderby=$4
  echo "---- $hivetbl -> ck:$cktbl ----"
  hdfs dfs -rm -r -f "/tmp/ck_$cktbl" >/dev/null 2>&1
  spark-sql --master local[2] --conf spark.sql.shuffle.partitions=2 -e \
    "INSERT OVERWRITE DIRECTORY '/tmp/ck_$cktbl' USING csv OPTIONS ('header'='false','nullValue'='\\\\N')
     SELECT $cols FROM $hivetbl ORDER BY $orderby;" >/tmp/ck_exp_$cktbl.log 2>&1
  grep -qiE 'Error|Exception' /tmp/ck_exp_$cktbl.log && { grep -iE 'Error|Exception' /tmp/ck_exp_$cktbl.log | head -3; return 1; }
  hdfs dfs -getmerge "/tmp/ck_$cktbl" "/root/ck_$cktbl.csv" 2>/dev/null || return 1
  local rows=$(( $(wc -l < "/root/ck_$cktbl.csv") ))
  if [ "$rows" -le 0 ]; then
    echo "  !! 导出为空，跳过（不动 CK 表）"; return 1
  fi
  $CK --query "TRUNCATE TABLE ads.$cktbl" || return 1
  $CK --query "INSERT INTO ads.$cktbl ($cols) FORMAT CSV" < "/root/ck_$cktbl.csv" || return 1
  local n=$($CK --query "select count() from ads.$cktbl")
  echo "  导出 $rows 行，CK 实际 $n 行"
  [ "$rows" = "$n" ] || return 1
}

sync_table ads.ads_operation_day ads_operation_day \
  "stat_date,pay_amount,pay_order_cnt,pay_user_cnt,pay_item_cnt,pay_aov,pay_arpu,refund_amount,net_amount,new_pay_user_cnt,old_user_ratio" stat_date || exit 1
sync_table ads.ads_province_day ads_province_day \
  "pay_date,province,pay_amount,pay_item_cnt" "pay_date,province" || exit 1
sync_table ads.ads_category_day ads_category_day \
  "pay_date,category,pay_amount,pay_item_cnt" "pay_date,category" || exit 1
sync_table dws.dws_user_pay_day dws_user_pay_day \
  "pay_date,user_id,pay_amount,pay_order_cnt,pay_item_cnt,first_pay_date" "pay_date,user_id" || exit 1

echo
echo "===== OPTIMIZE ====="
for t in ads_operation_day ads_province_day ads_category_day dws_user_pay_day; do
  $CK --query "OPTIMIZE TABLE ads.$t FINAL"
done
bash "$PROJ/ck/bin/ck_status.sh"
