# -*- coding: utf-8 -*-
"""
电商订单经营分析 · 任务调度（PyCharm 直接运行）

用法：
    python scheduler.py --list
    python scheduler.py                 # 每日链路 ods->dim->dwd->dws->ads->ck
    python scheduler.py --full          # 含 verify
    python scheduler.py --only ads
    python scheduler.py --steps dwd,dws,ads
    python scheduler.py --from dwd
    python scheduler.py --skip ck
    python scheduler.py --dry-run --full
"""
import argparse
import datetime as dt
import os
import shutil
import sys
import time

import config
from remote import Remote

try:
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")
except Exception:
    pass

HERE = os.path.dirname(os.path.abspath(__file__))
LOG_ROOT = os.path.join(HERE, config.LOG_DIR)


def build_cmd(step):
    script = config.STEPS[step][0]
    return "bash %s/%s" % (config.REMOTE_PROJECT, script)


def preflight(remote):
    print("\n===== 前置服务检查 =====")
    ok = True
    for name, check, hint in config.PREFLIGHT:
        code, _ = remote.run(check, timeout=60, echo=False)
        print("  %-16s %s" % (name, "OK" if code == 0 else "未启动 -> " + hint))
        ok = ok and code == 0
    return ok


def run_steps(remote, steps, run_dir, keep_going=False):
    results = []
    for i, step in enumerate(steps, 1):
        desc = config.STEPS[step][1]
        timeout = config.STEPS[step][2]
        print("\n" + "=" * 64)
        print("  [%d/%d] %s —— %s" % (i, len(steps), step, desc))
        print("=" * 64)
        log = os.path.join(run_dir, "%02d_%s.log" % (i, step))
        t0 = time.time()
        status, code = "OK", 0
        try:
            code, _ = remote.run(build_cmd(step), timeout=timeout, log_path=log)
            if code != 0:
                status = "FAIL"
        except TimeoutError as e:
            status, code = "TIMEOUT", -1
            print("    !!", e)
        except Exception as e:
            status, code = "ERROR", -2
            print("    !!", repr(e))
        secs = round(time.time() - t0, 1)
        results.append((step, status, code, secs, os.path.relpath(log, HERE)))
        print("    -> %s (%ss)" % (status, secs))
        if status != "OK" and not keep_going:
            break
    return results


def summary(results, run_dir):
    print("\n" + "=" * 64)
    print("  执行结果")
    print("=" * 64)
    print("  %-8s %-8s %-6s %-9s %s" % ("步骤", "状态", "退出码", "耗时(s)", "日志"))
    for step, status, code, secs, log in results:
        print("  %-8s %-8s %-6s %-9s %s" % (step, status, code, secs, log))
    ok = all(r[1] == "OK" for r in results)
    print("\n  结果：%s" % ("全部成功 ✔" if ok else "有失败 ✘"))
    print("  日志：%s" % run_dir)
    return ok


def history(results, run_dir):
    path = os.path.join(LOG_ROOT, "runs.csv")
    new = not os.path.exists(path)
    with open(path, "a", encoding="utf-8-sig") as f:
        if new:
            f.write("run_id,time,step,status,exit,seconds\n")
        rid = os.path.basename(run_dir)
        now = dt.datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        for step, status, code, secs, _ in results:
            f.write("%s,%s,%s,%s,%s,%s\n" % (rid, now, step, status, code, secs))


def cleanup():
    if not config.KEEP_RUNS or not os.path.isdir(LOG_ROOT):
        return
    ds = sorted([d for d in os.listdir(LOG_ROOT) if os.path.isdir(os.path.join(LOG_ROOT, d))], reverse=True)
    for d in ds[config.KEEP_RUNS:]:
        shutil.rmtree(os.path.join(LOG_ROOT, d), ignore_errors=True)


def main():
    ap = argparse.ArgumentParser(description="电商订单经营分析任务调度")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--full", action="store_true", help="含 verify")
    ap.add_argument("--only")
    ap.add_argument("--steps")
    ap.add_argument("--from", dest="from_step")
    ap.add_argument("--skip")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--keep-going", action="store_true")
    ap.add_argument("--no-preflight", action="store_true")
    args = ap.parse_args()

    if args.list:
        for k in config.FULL_ORDER:
            print("  %-8s %s" % (k, config.STEPS[k][1]))
        print("\n每日链路: %s" % " -> ".join(config.DAILY_ORDER))
        return 0

    order = config.FULL_ORDER if args.full else config.DAILY_ORDER
    if args.only:
        steps = [args.only]
    elif args.steps:
        steps = [s.strip() for s in args.steps.split(",") if s.strip()]
    elif args.from_step:
        steps = order[order.index(args.from_step):]
    else:
        steps = list(order)
    if args.skip:
        skips = [s.strip() for s in args.skip.split(",")]
        steps = [s for s in steps if s not in skips]
    unknown = [s for s in steps if s not in config.STEPS]
    if unknown:
        sys.exit("未知步骤: %s" % ",".join(unknown))

    run_dir = os.path.join(LOG_ROOT, dt.datetime.now().strftime("%Y%m%d_%H%M%S"))
    os.makedirs(run_dir, exist_ok=True)
    print("电商订单经营分析 · 调度")
    print("目标: %s@%s:%s   远端项目: %s" % (config.USER, config.HOST, config.PORT, config.REMOTE_PROJECT))
    print("步骤: %s" % " -> ".join(steps))

    if args.dry_run:
        for s in steps:
            print("  %-8s %s" % (s, build_cmd(s)))
        return 0

    remote = Remote(config.HOST, config.PORT, config.USER, config.PASSWORD)
    try:
        remote.connect()
        if not args.no_preflight:
            preflight(remote)
        results = run_steps(remote, steps, run_dir, args.keep_going)
        ok = summary(results, run_dir)
        history(results, run_dir)
    finally:
        remote.close()
        cleanup()
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
