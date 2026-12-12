#!/usr/bin/env bash
# =====================================================================
#  stop_all.sh   按反序停止服务（默认保留 MySQL）
#  用法：bash /root/ecom_warehouse/ops/stop_all.sh [--all]
# =====================================================================
set -uo pipefail
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
STOP_ALL=${1:-}

echo "=== 1. FineBI ==="
for pid in $(ps -ef | grep -i "[F]ineBi" | awk '{print $2}'); do kill -9 "$pid" 2>/dev/null; done
echo "    已停止"

echo "=== 2. Spark ==="
$SPARK_HOME/sbin/stop-worker.sh >/dev/null 2>&1 || true
$SPARK_HOME/sbin/stop-master.sh >/dev/null 2>&1 || true
$SPARK_HOME/sbin/stop-history-server.sh >/dev/null 2>&1 || true
sleep 3; echo "    已停止"

echo "=== 3. Hive Metastore ==="
for pid in $(ps -ef | grep "[o]rg.apache.hadoop.hive.metastore.HiveMetaStore" | awk '{print $2}'); do kill "$pid" 2>/dev/null; done
sleep 2; echo "    已停止"

echo "=== 4. ClickHouse ==="
systemctl stop clickhouse-server 2>/dev/null || true
echo "    已停止"

echo "=== 5. YARN / HDFS ==="
$HADOOP_HOME/sbin/stop-yarn.sh >/dev/null 2>&1 || true
$HADOOP_HOME/sbin/stop-dfs.sh >/dev/null 2>&1 || true
sleep 3; echo "    已停止"

if [ "$STOP_ALL" = "--all" ]; then
  echo "=== 6. MySQL ==="
  systemctl stop mysqld 2>/dev/null || true
  echo "    已停止"
else
  echo "=== 6. MySQL 保留运行（--all 可停）==="
fi

echo
echo "剩余监听端口："
ss -lntp 2>/dev/null | grep -E ':(3306|9000|8088|9083|7077|8081|18080|8123|9001|37799)' | awk '{print "  " $4}' | sort -u || echo "  （无）"
