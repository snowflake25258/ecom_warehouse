# python_scheduler — 在 PyCharm 里跑调度

```text
python scheduler.py --list          # 看步骤
python scheduler.py                 # 每日链路：ods → dim → dwd → dws → ads → ck
python scheduler.py --full          # 加上 verify（核对+幂等）
python scheduler.py --only ads      # 只跑一层
python scheduler.py --steps dwd,dws # 指定几层
python scheduler.py --skip ck       # 跳过某层
python scheduler.py --dry-run --full
python run_backfill.py --dt 2026-09-30   # 补数
python upload_project.py            # 改完脚本后重新上传到虚拟机
```

解释器用项目自带的虚拟环境即可（已装 `paramiko`）。
日志在 `logs/<时间戳>/NN_步骤.log`，汇总在 `logs/runs.csv`。
