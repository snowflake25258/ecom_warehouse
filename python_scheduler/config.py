# -*- coding: utf-8 -*-
"""电商订单经营分析 · 调度配置

连接信息优先读环境变量，未设置时回落到下面这组本机虚拟机演示值：
    ECOW_HOST / ECOW_PORT / ECOW_USER / ECOW_PASSWORD
"""
import os

HOST = os.getenv("ECOW_HOST", "192.168.175.100")
PORT = int(os.getenv("ECOW_PORT", "22"))
USER = os.getenv("ECOW_USER", "root")
PASSWORD = os.getenv("ECOW_PASSWORD", "123456")
REMOTE_PROJECT = "/root/ecom_warehouse"

# 步骤：名字 -> (远端脚本, 说明, 超时秒)
STEPS = {
    "ods":    ("scheduler/bin/ods_run.sh",  "ODS：DataX 抽 6 表 -> HDFS -> Hive 外表", 1800),
    "dim":    ("scheduler/bin/dim_run.sh",  "DIM：用户/商品维表", 900),
    "dwd":    ("scheduler/bin/dwd_run.sh",  "DWD：4 张事实表 + 异常隔离", 2400),
    "dws":    ("scheduler/bin/dws_run.sh",  "DWS：三张日汇总", 1800),
    "ads":    ("scheduler/bin/ads_run.sh",  "ADS：92 天 × 10 指标 + 地区/品类", 1800),
    "ck":     ("scheduler/bin/ck_run.sh",   "CK：同步 ADS/DWS 到 ClickHouse", 1800),
    "verify": ("scheduler/bin/verify_run.sh", "核对 + 幂等验证", 1800),
}

DAILY_ORDER = ["ods", "dim", "dwd", "dws", "ads", "ck"]
FULL_ORDER = ["ods", "dim", "dwd", "dws", "ads", "verify", "ck"]

LOG_DIR = "logs"
KEEP_RUNS = 30

# 前置服务检查
PREFLIGHT = [
    ("HDFS NameNode", "ss -lntp | grep -q ':9000 '", "start-dfs.sh"),
    ("Hive Metastore", "ss -lntp | grep -q ':9083 '", "nohup hive --service metastore > /tmp/metastore.log 2>&1 &"),
    ("Spark Master", "ss -lntp | grep -q ':7077 '", "start-master.sh"),
    ("ClickHouse", "ss -lntp | grep -q ':8123 '", "systemctl start clickhouse-server"),
]
