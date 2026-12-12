#!/usr/bin/env bash
# =====================================================================
#  cleanup.sh   清理临时文件 / 过期日志 / eventLog，可选合并小文件
#  用法：bash /root/ecom_warehouse/ops/cleanup.sh [--merge]
# =====================================================================
set -uo pipefail
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
MERGE=${1:-}

echo "=== 1. 清理抽取中间文件 ==="
BEFORE=$(du -sh /tmp 2>/dev/null | cut -f1)
rm -f /tmp/ck_*.csv /tmp/*.datax.log /tmp/*_dql.sql /tmp/*.log 2>/dev/null
rm -rf /tmp/ck_ads_csv /tmp/ck_prov_csv /tmp/ck_cat_csv /tmp/ads_csv /tmp/prov_csv /tmp/cat_csv 2>/dev/null
AFTER=$(du -sh /tmp 2>/dev/null | cut -f1)
echo "    /tmp: $BEFORE -> $AFTER"

echo "=== 2. 组件日志（保留 7 天）==="
find /usr/local/soft/hive-3.1.3/logs -name '*.log' -mtime +7 -delete 2>/dev/null || true
find /usr/local/soft/spark-3.1.3/logs -name '*.log' -mtime +7 -delete 2>/dev/null || true
find /usr/local/soft/spark-3.1.3/work -maxdepth 1 -type d -mtime +7 -exec rm -rf {} \; 2>/dev/null || true
echo "    已清理"

echo "=== 3. 项目日志（保留最近 30 个）==="
LOG=/root/ecom_warehouse/logs
if [ -d "$LOG" ]; then
  ls -1t "$LOG"/*.log 2>/dev/null | tail -n +31 | xargs -r rm -f
  echo "    现在保留 $(ls -1 "$LOG"/*.log 2>/dev/null | wc -l) 个"
fi

echo "=== 4. Spark eventLog（保留 15 天）==="
hdfs dfs -ls /user/spark/applicationHistory 2>/dev/null | awk 'NR>1{print $6, $8}' | while read -r d p; do
  [ -z "${p:-}" ] && continue
  days=$(( ( $(date +%s) - $(date -d "$d" +%s) ) / 86400 ))
  [ "$days" -gt 15 ] && hdfs dfs -rm -r -f "$p" >/dev/null 2>&1
done
echo "    已清理"

echo "=== 5. 过期备份（7 天）==="
find /backup/ecom_warehouse -maxdepth 1 -type d -mtime +7 -exec rm -rf {} \; 2>/dev/null || true
echo "    已清理"

if [ "$MERGE" = "--merge" ]; then
  echo "=== 6. 合并 ADS 小文件 ==="
  spark-sql --master local[2] --conf spark.sql.shuffle.partitions=4 -e "
    INSERT OVERWRITE TABLE ads.ads_operation_day SELECT * FROM ads.ads_operation_day;
    INSERT OVERWRITE TABLE ads.ads_province_day  SELECT * FROM ads.ads_province_day;
    INSERT OVERWRITE TABLE ads.ads_category_day  SELECT * FROM ads.ads_category_day;
  " >/tmp/merge.log 2>&1 && echo "    完成（日志 /tmp/merge.log）" || echo "    !! 失败，见 /tmp/merge.log"
fi

echo
echo "=== 当前容量 ==="
df -h / | tail -1
hdfs dfsadmin -report 2>/dev/null | grep -E 'DFS Used%|DFS Remaining' | sed 's/^/  /'
