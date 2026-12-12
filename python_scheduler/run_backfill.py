# -*- coding: utf-8 -*-
"""
补数入口：python run_backfill.py --dt 2026-09-30 [--steps ods,dwd,dws,ads]

dt 会作为环境变量传给远端脚本（ODS 分区批次日期）。
"""
import argparse, os, subprocess, sys

ap = argparse.ArgumentParser()
ap.add_argument("--dt", required=True, help="批次日期，如 2026-09-30")
ap.add_argument("--steps", default="ods,dim,dwd,dws,ads,ck")
args = ap.parse_args()

here = os.path.dirname(os.path.abspath(__file__))
os.environ["DT"] = args.dt
cmd = [sys.executable, os.path.join(here, "scheduler.py"), "--steps", args.steps, "--keep-going"]
print("补数批次 DT=%s，步骤 %s" % (args.dt, args.steps))
sys.exit(subprocess.call(cmd))
