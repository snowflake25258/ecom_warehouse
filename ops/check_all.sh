#!/usr/bin/env bash
# =====================================================================
#  check_all.sh   一键巡检（服务 / 端口 / 容量 / 数据链路 / 日志 / 调度）
#  用法：bash /root/ecom_warehouse/ops/check_all.sh [--brief]
#  退出码：0 全绿；1 有告警
# =====================================================================
set -uo pipefail
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

BRIEF=${1:-}
WARN=0
ok()   { printf "  [ OK ]  %s\n" "$1"; }
warn() { printf "  [WARN]  %s\n" "$1"; WARN=1; }
bad()  { printf "  [FAIL]  %s\n" "$1"; WARN=1; }
line() { printf "%s\n" "------------------------------------------------------------"; }
port_up() { ss -lntp 2>/dev/null | grep -q ":$1"; }

echo
echo "电商订单数仓 · 巡检报告"
echo "主机：$(hostname)  时间：$(date '+%F %T')"
line

echo "1. 服务与端口"
for pair in "3306:MySQL" "9000:HDFS NameNode RPC" "9870:HDFS NameNode Web" \
            "9083:Hive Metastore" "7077:Spark Master" "8080:Spark Master Web" \
            "8123:ClickHouse HTTP" "9001:ClickHouse TCP"; do
  p=${pair%%:*}; n=${pair#*:}
  if port_up "$p"; then ok "$(printf '%-22s :%-6s up' "$n" "$p")"
  else bad "$(printf '%-22s :%-6s down' "$n" "$p")"; fi
done
if port_up 37799; then ok "$(printf '%-22s :%-6s up' "FineBI" 37799)"
else warn "$(printf '%-22s :%-6s down（做看板时需要）' "FineBI" 37799)"; fi

if [ "$BRIEF" != "--brief" ]; then
  echo
  echo "  Java 进程："
  jps 2>/dev/null | grep -v 'Jps$' | awk '{printf "    %-8s %s\n", $1, $2}' | sort -k2
fi
line

echo "2. 存储容量"
DISK=$(df -P / | awk 'NR==2{print $5}' | tr -d '%')
printf "  根分区使用率：%s%%\n" "$DISK"
[ "$DISK" -ge 85 ] && bad "根分区 >=85%，需清理（ops/cleanup.sh）" || ok "根分区正常（<85%）"
MEMF=$(free -m | awk '/^Mem:/{print $7}')
printf "  可用内存：%s MB\n" "$MEMF"
[ "$MEMF" -lt 500 ] && warn "可用内存 <500MB，跑批前建议先停 FineBI" || ok "内存余量正常"

if [ "$BRIEF" != "--brief" ]; then
  echo "  HDFS："
  hdfs dfsadmin -report 2>/dev/null | grep -E 'DFS Used%|DFS Remaining' | sed 's/^/    /' || warn "HDFS 报告失败"
  hdfs fsck / -blocks 2>/dev/null | grep -E 'Missing blocks' | sed 's/^/    /' || true
fi
line

echo "3. 数据链路（关键表）"
CKQ() { clickhouse-client --port 9001 --password 123456 --query "$1" 2>/dev/null; }
ODS=$(hive -e "select count(*) from ods.ods_orders where dt='2026-09-30';" 2>/dev/null | tr -d '[:space:]')
DWD=$(hive -e "select count(*) from dwd.dwd_order;" 2>/dev/null | tr -d '[:space:]')
ADS=$(CKQ "select count() from ads.ads_operation_day")
PAY=$(CKQ "select round(sum(pay_amount),2) from ads.ads_operation_day")
chk() { if [ "${2:-x}" = "$3" ]; then ok "$(printf '%-14s %s' "$1" "$2")"; else bad "$(printf '%-14s %s（期望 %s）' "$1" "${2:-查询失败}" "$3")"; fi; }
chk "ODS orders" "${ODS:-0}" "12000"
chk "DWD order"  "${DWD:-0}" "12000"
chk "ADS 天数"   "${ADS:-0}" "92"
if [ "${PAY%.*}" = "4115084" ]; then ok "$(printf '%-14s %s' "支付金额" "$PAY")"
else bad "$(printf '%-14s %s（期望 4115084.00）' "支付金额" "${PAY:-查询失败}")"; fi
line

echo "4. 调度与最近运行"
if [ -f /etc/cron.d/ecom_warehouse ]; then ok "已安装 crontab"
else warn "未安装 crontab（bash scheduler/bin/install_crontab.sh）"; fi
LOG_ROOT=/root/ecom_warehouse/logs
if [ -d "$LOG_ROOT" ]; then
  LAST=$(ls -t "$LOG_ROOT"/*.log 2>/dev/null | head -1)
  if [ -n "${LAST:-}" ]; then
    ERR=$(grep -cE '\[FAIL\]|Exception|ERROR' "$LAST" 2>/dev/null || true)
    printf "  最近日志：%s\n" "$(basename "$LAST")"
    [ "${ERR:-0}" -eq 0 ] && ok "最近一次运行无 ERROR" || warn "最近日志含 ${ERR} 处 ERROR/FAIL"
  else warn "日志目录为空"; fi
else warn "日志目录不存在：$LOG_ROOT"; fi
line

echo "5. 日志与临时文件"
TMP_CNT=$(ls /tmp/ck_*.csv /tmp/*.datax.log 2>/dev/null | wc -l)
printf "  /tmp 业务临时文件：%s 个\n" "$TMP_CNT"
[ "$TMP_CNT" -gt 50 ] && warn "临时文件较多，建议 ops/cleanup.sh" || ok "临时文件正常"
EVT=$(hdfs dfs -count /user/spark/applicationHistory 2>/dev/null | awk '{print $2}')
printf "  Spark eventLog 文件数：%s\n" "${EVT:-未知}"
[ "${EVT:-0}" -gt 500 ] && warn "eventLog 偏多，建议清理" || ok "eventLog 数量正常"
line

echo
if [ "$WARN" -eq 0 ]; then echo "巡检结果：全部正常"; else echo "巡检结果：存在告警（见上方 WARN/FAIL）"; fi
echo
exit "$WARN"
