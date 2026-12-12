#!/usr/bin/env bash
# 远端初始化：建目录、检查服务
set -uo pipefail
export PATH=/usr/local/soft/hadoop-3.1.3/bin:/usr/local/soft/spark-3.1.3/bin:/usr/local/soft/hive-3.1.3/bin:$PATH
mkdir -p /root/ecom_warehouse/logs

echo "=== 服务检查 ==="
ss -lntp | grep -q ':9000 '  && echo "HDFS      OK" || echo "HDFS      未启动"
ss -lntp | grep -q ':9083 '  && echo "Metastore OK" || echo "Metastore 未启动"
ss -lntp | grep -q ':7077 '  && echo "Spark     OK" || echo "Spark     未启动"
ss -lntp | grep -q ':8123 '  && echo "ClickHouse OK" || echo "ClickHouse 未启动"

echo
echo "=== HDFS 目录 ==="
hdfs dfs -ls /daas/ods/retail_exam 2>/dev/null | head -8 || echo "(ODS 目录还没建，跑 ods_run.sh 会建)"
