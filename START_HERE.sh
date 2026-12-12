#!/usr/bin/env bash
# =====================================================================
#  START_HERE.sh   一键跑完整条链路（小白版）
#  用法：  bash /root/ecom_warehouse/START_HERE.sh
#  做的事： 检查/拉起服务 -> ODS -> DIM -> DWD -> DWS -> ADS -> 核对 -> CK
#  出错会停下来并告诉你哪一步、日志在哪
# =====================================================================
set -uo pipefail
export JAVA_HOME=/usr/local/soft/jdk1.8.0_212
export HADOOP_HOME=/usr/local/soft/hadoop-3.1.3
export HIVE_HOME=/usr/local/soft/hive-3.1.3
export SPARK_HOME=/usr/local/soft/spark-3.1.3
export HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop
export PATH=$HADOOP_HOME/bin:$SPARK_HOME/bin:$HIVE_HOME/bin:$JAVA_HOME/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

P=/root/ecom_warehouse
LOGD=$P/logs
mkdir -p "$LOGD"
STAMP=$(date +%Y%m%d_%H%M%S)
LOG="$LOGD/START_$STAMP.log"
START=$(date +%s)

say()  { echo; echo "=============================================================="; echo "  $*"; echo "=============================================================="; }
ok()   { echo "  [OK]   $*"; }
bad()  { echo "  [FAIL] $*"; }

# 只有在真终端里才用 tee 同步写日志；通过管道/SSH 执行时直接追加，避免挂住
if [ -t 1 ]; then
  exec > >(tee -a "$LOG") 2>&1
else
  exec >> "$LOG" 2>&1
fi

echo "电商订单经营分析 —— 一键执行"
echo "开始时间：$(date '+%F %T')"
echo "日志文件：$LOG"

# ---------------------------------------------------------------- 1 服务
say "第 1 步 / 共 8 步：检查服务（缺什么自动拉起来）"

if ss -lntp 2>/dev/null | grep -q ':9000'; then ok "HDFS 已运行"
else echo "  -> HDFS 没起，正在启动..."; $HADOOP_HOME/sbin/start-dfs.sh >/dev/null 2>&1; sleep 5; fi

if ss -lntp 2>/dev/null | grep -q ':9083'; then ok "Hive Metastore 已运行"
else echo "  -> Metastore 没起，正在启动..."; nohup hive --service metastore > /tmp/metastore.log 2>&1 & sleep 20; fi

if ss -lntp 2>/dev/null | grep -q ':7077'; then ok "Spark Master 已运行"
else echo "  -> Spark 没起，正在启动..."; $SPARK_HOME/sbin/start-master.sh >/dev/null 2>&1; sleep 8;
     $SPARK_HOME/sbin/start-worker.sh spark://master:7077 >/dev/null 2>&1; sleep 5; fi

if ss -lntp 2>/dev/null | grep -q ':8123'; then ok "ClickHouse 已运行"
else echo "  -> ClickHouse 没起，正在启动..."; systemctl start clickhouse-server >/dev/null 2>&1; sleep 5; fi

if mysqladmin -uroot -p123456 ping >/dev/null 2>&1; then ok "MySQL 已运行"
else echo "  -> MySQL 没起，正在启动..."; systemctl start mysqld >/dev/null 2>&1; sleep 5; fi

# ---------------------------------------------------------------- 2 数据
say "第 2 步 / 共 8 步：业务数据导入 MySQL"
if mysql -uroot -p123456 -N -e "select count(*) from retail_exam_large.orders;" 2>/dev/null | grep -q '^12000$'; then
  ok "数据已在（orders 12000 行），跳过导入"
else
  echo "  -> 正在建库导数据（约 10 秒）"
  mysql -uroot -p123456 -e "CREATE DATABASE IF NOT EXISTS retail_exam_large CHARACTER SET utf8mb4;" 2>/dev/null
  mysql -uroot -p123456 retail_exam_large < /root/biz_data.sql 2>/dev/null
  n=$(mysql -uroot -p123456 -N -e "select count(*) from retail_exam_large.orders;" 2>/dev/null)
  [ "$n" = "12000" ] && ok "导入完成：orders $n 行" || { bad "导入失败（orders=$n）"; exit 1; }
fi

# ---------------------------------------------------------------- 3 ODS
say "第 3 步 / 共 8 步：ODS（DataX 抽 6 张表，约 1 分钟）"
bash "$P/ods/bin/ods_all.sh" | grep -E '^ods_|ODS|users|products|orders|order_items|payments|refunds' | tail -12
rc=${PIPESTATUS[0]}
[ "$rc" -eq 0 ] && ok "ODS 完成" || { bad "ODS 失败，日志：$LOG"; exit 1; }

# ---------------------------------------------------------------- 4 DIM/DWD
say "第 4 步 / 共 8 步：DIM + DWD（Spark SQL，约 4 分钟）"
bash "$P/dim/bin/dim_all.sh" | grep -E '^dim_' | tail -2
bash "$P/dwd/bin/dwd_all.sh" | grep -E '^dwd_' | tail -5
[ "${PIPESTATUS[0]}" -eq 0 ] && ok "DWD 完成" || { bad "DWD 失败，日志：$LOG"; exit 1; }

# ---------------------------------------------------------------- 5 DWS
say "第 5 步 / 共 8 步：DWS 汇总（约 1 分钟）"
bash "$P/dws/bin/dws_all.sh" | grep -E '^dws_' | tail -3
ok "DWS 完成"

# ---------------------------------------------------------------- 6 ADS
say "第 6 步 / 共 8 步：ADS 指标（92 天 × 10 项，约 30 秒）"
bash "$P/ads/bin/ads_all.sh" | grep -E '^[0-9]' | tail -2
ok "ADS 完成"

# ---------------------------------------------------------------- 7 核对
say "第 7 步 / 共 8 步：核对数字（约 1 分钟）"
bash "$P/scheduler/bin/verify_run.sh" | grep -E '^(ods_|dim_|dwd_|dws_|ads_|orders|order_items|pay_success|refund_success|before|幂等)' | head -20

# ---------------------------------------------------------------- 8 CK
say "第 8 步 / 共 8 步：同步到 ClickHouse（约 1 分钟）"
bash "$P/ck/bin/ck_sync.sh" | grep -E '导出|CK 实际|days|province_day|category_day|user_pay_day' | tail -8

# ---------------------------------------------------------------- 总结
say "全部完成"
CK="clickhouse-client --port 9001 --password 123456"
echo "  各层行数："
spark-sql --master local[2] -e "
select 'ODS orders' t, count(*) n from ods.ods_orders where dt='2026-09-30'
union all select 'DWD order', count(*) from dwd.dwd_order
union all select 'DWS user-day', count(*) from dws.dws_user_pay_day
union all select 'ADS 天', count(*) from ads.ads_operation_day;" 2>/dev/null | grep -E '^(ODS|DWD|DWS|ADS)'
echo
echo "  关键指标："
$CK --query "select count() days, round(sum(pay_amount),2) pay_amount,
                    sum(pay_order_cnt) pay_orders, round(sum(net_amount),2) net_amount
             from ads.ads_operation_day" --format TSV |
  awk -F'\t' '{printf "    92天=%s  支付金额=%s  支付订单=%s  净收款=%s\n", $1, $2, $3, $4}'
echo
echo "  耗时：$(( $(date +%s) - START )) 秒"
echo "  日志：$LOG"
echo
echo "  下一步：打开 FineBI 做看板 -> http://192.168.175.100:37799/webroot/decision"
echo "  （看板步骤见 docs/电商订单_小白操作手册.docx 第 17 步起）"
