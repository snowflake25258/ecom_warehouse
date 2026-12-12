#!/usr/bin/env bash
# =====================================================================
#  start_all.sh   按依赖顺序启动全部服务（可重复执行）
#  用法：bash /root/ecom_warehouse/ops/start_all.sh [--with-finebi]
# =====================================================================
set -uo pipefail
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

WITH_FINEBI=${1:-}
port_up() { ss -lntp 2>/dev/null | grep -q ":$1"; }
wait_port() {
  for _ in $(seq 1 "$2"); do sleep 1; port_up "$1" && { echo "    $3 就绪（:$1）"; return 0; }; done
  echo "    !! $3 未在 $2 秒内监听 :$1"; return 1
}

echo "=== 1. MySQL ==="
if port_up 3306; then echo "    已在运行"; else systemctl start mysqld; wait_port 3306 30 MySQL; fi

echo "=== 2. HDFS ==="
if port_up 9000; then echo "    已在运行"; else
  $HADOOP_HOME/sbin/start-dfs.sh >/tmp/start_dfs.log 2>&1
  wait_port 9000 60 NameNode; wait_port 9864 30 DataNode
fi

echo "=== 3. YARN ==="
if port_up 8088; then echo "    已在运行"; else
  $HADOOP_HOME/sbin/start-yarn.sh >/tmp/start_yarn.log 2>&1; wait_port 8088 60 ResourceManager
fi

echo "=== 4. Hive Metastore ==="
if port_up 9083; then echo "    已在运行"; else
  nohup hive --service metastore >/tmp/metastore.log 2>&1 &
  wait_port 9083 60 Metastore
fi

echo "=== 5. Spark ==="
if port_up 7077; then echo "    Master 已在运行"; else
  $SPARK_HOME/sbin/start-master.sh >/tmp/start_master.log 2>&1; wait_port 7077 45 "Spark Master"
fi
if port_up 8081; then echo "    Worker 已在运行"; else
  $SPARK_HOME/sbin/start-worker.sh spark://master:7077 >/tmp/start_worker.log 2>&1; wait_port 8081 45 "Spark Worker"
fi
if port_up 18080; then echo "    HistoryServer 已在运行"; else
  $SPARK_HOME/sbin/start-history-server.sh >/tmp/start_hs.log 2>&1; sleep 5; echo "    HistoryServer 已启动（:18080）"
fi

echo "=== 6. ClickHouse ==="
if port_up 8123; then echo "    已在运行"; else systemctl start clickhouse-server; wait_port 8123 45 ClickHouse; fi

if [ "$WITH_FINEBI" = "--with-finebi" ]; then
  echo "=== 7. FineBI（约 1.5G 内存，必要时先停 Doris）==="
  if port_up 37799; then echo "    已在运行"; else
    /usr/local/soft/doris-2.1.11/be/bin/stop_be.sh --daemon >/dev/null 2>&1 || true
    /usr/local/soft/doris-2.1.11/fe/bin/stop_fe.sh >/dev/null 2>&1 || true
    cd /usr/local/soft/FineBI/bin && nohup ./finebi start >/tmp/finebi_start.log 2>&1 &
    wait_port 37799 150 FineBI || echo "    提示：内存不足时先停 Doris 或加 swap"
  fi
fi

echo
echo "=== 监听端口 ==="
ss -lntp 2>/dev/null | grep -E ':(3306|9000|9870|8088|9083|7077|8081|18080|8123|9001|37799)' | awk '{print "  " $4}' | sort -u
echo
echo "下一步：bash /root/ecom_warehouse/ops/check_all.sh"
