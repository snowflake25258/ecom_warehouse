# -*- coding: utf-8 -*-
"""每日调度入口：python run_daily.py"""
import subprocess, sys, os
here = os.path.dirname(os.path.abspath(__file__))
sys.exit(subprocess.call([sys.executable, os.path.join(here, "scheduler.py")] + sys.argv[1:]))
