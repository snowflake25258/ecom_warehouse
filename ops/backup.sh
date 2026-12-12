#!/usr/bin/env bash
# =====================================================================
#  backup.sh   备份元数据与结果数据（保留 N 天，默认 7）
#  用法：bash /root/ecom_warehouse/ops/backup.sh [保留天数]
# =====================================================================
set -uo pipefail
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export PATH=$HADOOP_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
KEEP=${1:-7}
DAY=$(date +%Y%m%d)
BK=/backup/ecom_warehouse/$DAY
mkdir -p "$BK"
echo "备份目录：$BK"

echo "=== 1. MySQL 元数据与业务库 ==="
for db in hive finedb retail_exam_large; do
  tmp="$BK/$db.sql"
  if mysqldump -uroot -p123456 --single-transaction --routines --triggers "$db" > "$tmp" 2>/dev/null && [ -s "$tmp" ]; then
    gzip -f "$tmp"
    echo "    $db.sql.gz  $(du -h "$BK/$db.sql.gz" | cut -f1)"
  else
    rm -f "$tmp"; echo "    !! $db 备份失败（检查 MySQL 是否在运行）"
  fi
done

echo "=== 2. HDFS 结果层（ADS/DWS）==="
hdfs dfs -mkdir -p "/backup/ecom_warehouse/$DAY" >/dev/null 2>&1
for d in /daas/ads /daas/dws; do
  name=$(basename "$d")
  if hdfs dfs -test -d "$d" 2>/dev/null; then
    hdfs dfs -cp -f "$d" "/backup/ecom_warehouse/$DAY/" >/dev/null 2>&1 \
      && echo "    $name -> hdfs:/backup/ecom_warehouse/$DAY/$name" \
      || echo "    !! $name 备份失败"
  else
    echo "    （$d 不存在，跳过）"
  fi
done

echo "=== 3. 项目配置与 SQL ==="
tar -czf "$BK/ecom_warehouse_conf.tar.gz" -C /root \
  ecom_warehouse/sql ecom_warehouse/ods/datax ecom_warehouse/ops ecom_warehouse/scheduler 2>/dev/null \
  && echo "    ecom_warehouse_conf.tar.gz  $(du -h "$BK/ecom_warehouse_conf.tar.gz" | cut -f1)" \
  || echo "    !! 配置备份失败"

echo "=== 4. 清理过期备份（保留 $KEEP 天）==="
find /backup/ecom_warehouse -maxdepth 1 -type d -mtime +"$KEEP" -print -exec rm -rf {} \; 2>/dev/null || true

echo
echo "=== 备份结果 ==="
ls -lh "$BK" | tail -n +2
