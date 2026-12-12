#!/usr/bin/env bash
# 安装每日调度（示例：每天 01:30 跑全链路）
cat > /etc/cron.d/ecom_warehouse <<'CRON'
SHELL=/bin/bash
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
30 1 * * * root bash /root/ecom_warehouse/scheduler/bin/run_all.sh >> /root/ecom_warehouse/logs/cron.log 2>&1
CRON
chmod 644 /etc/cron.d/ecom_warehouse
systemctl restart crond
echo "已安装：每天 01:30 执行 run_all.sh"
crontab -l 2>/dev/null; cat /etc/cron.d/ecom_warehouse
