# 电商订单经营分析数仓

> MySQL 业务库 → DataX → HDFS / Hive → Spark SQL → ClickHouse → FineBI
> 一套可复现的离线数仓实践：分层建模、指标口径、调度运维、数据核对全部落地。

把 6 张电商业务表（下单、明细、支付、退款、用户、商品）按 **ODS → DIM → DWD → DWS → ADS** 五层加工，
产出 92 天的经营指标与地区 / 品类维度结果，同步到 ClickHouse 由 FineBI 出看板。

| 项目 | 情况 |
| --- | --- |
| 数据规模 | 源表 48,794 行；ADS 全期 92 天 × 10 项指标 |
| 结果一致性 | 与 MySQL 侧独立核算逐项对齐（支付金额 4,115,084.00、退款 118,411.00、净收款 3,996,673.00） |
| 幂等性 | 全链路 `INSERT OVERWRITE` + 动态分区，重跑行数不变 |
| 运行成本 | 2 核 / 7.6G 单机虚拟机上全链路 7~8 分钟 |

## 1. 技术栈

| 环节 | 选型 | 说明 |
| --- | --- | --- |
| 业务库 | MySQL 8.0.34 | `retail_exam_large`，6 张业务表 |
| 抽取 | DataX 3.0 | 6 份 JSON 作业，密码用 `${MYSQL_PASSWORD}` 占位符，运行时注入 |
| 存储 | HDFS + Hive 3.1.3 | ODS 落地为文本 + Hive 外表；DWD 以上为 ORC 内表，按事件日期动态分区 |
| 计算 | Spark 3.1.3（Spark SQL） | `spark-sql --master local[2]`，SQL 文件即作业 |
| 服务层 | ClickHouse 23.2 | `ReplacingMergeTree(ver)`，供 BI 秒级查询 |
| 可视化 | FineBI | 指标卡 + 趋势 + 省份柱状 + 品类饼图 |
| 调度 | Shell + crontab / Python 调度器 | 每天 01:30 跑全链路；也可在 PyCharm 里一键跑 |

## 2. 数仓分层

![数仓分层](docs/数仓分层图.png)

| 层 | 表 | 说明 |
| --- | --- | --- |
| ODS | `ods_orders` `ods_order_items` `ods_payments` `ods_refunds` `ods_users` `ods_products` | DataX 全量抽到 `/daas/ods/retail_exam/<table>/dt=2026-09-30/`，文本 Stored as TextFile + Hive 外表 |
| DIM | `dim_user` `dim_product` | 用户 / 商品维表，清洗后 ORC 存储 |
| DWD | `dwd_order`(order_date) `dwd_order_item` `dwd_payment`(pay_date) `dwd_refund`(refund_date) | 明细事实表；`dwd_reject` 隔离异常数据 |
| DWS | `dws_user_pay_day` `dws_province_category_day` `dws_refund_day` | 日期×用户、日期×收货省份×品类、日期×退款 三张日汇总 |
| ADS | `ads_operation_day` `ads_province_day` `ads_category_day` | 92 天 × 10 项指标；省份、品类两个分析视角 |

`ads_operation_day` 的 10 项指标：支付金额、支付订单数、支付用户数、支付商品件数、客单价、ARPU、
退款金额、净收款金额、新支付用户数、老客支付占比。

![业务表关系](docs/业务表关系图.png)

## 3. 实测结果

| 层 | 表 | 行数 |
| --- | --- | --- |
| ODS | 6 张表 | 3,000 / 120 / 12,000 / 21,172 / 11,345 / 1,157 |
| DIM | `dim_user` / `dim_product` | 3,000 / 120 |
| DWD | 4 张事实表 | 12,000 / 21,172 / 11,345 / 1,157 |
| DWD | `dwd_reject`（异常隔离） | 0 |
| DWS | 3 张日汇总 | 9,993 / 4,910 / 90 |
| ADS | 3 张结果表 | 92 / 917 / 552 |
| CK | 4 张表 | 与 ADS/DWS 一致，金额复核通过 |

金额口径与源库独立核算（直接在 MySQL 上跑聚合，不经过 Spark）逐项对齐：

| 指标 | MySQL | Spark | 一致 |
| --- | --- | --- | --- |
| 支付金额 | 4,115,084.00 | 4,115,084.00 | ✔ |
| 支付订单数 | 10,582 | 10,582 | ✔ |
| 支付商品件数 | 22,946 | 22,946 | ✔ |
| 退款金额 | 118,411.00 | 118,411.00 | ✔ |

完整核对记录见 [`docs/数据核对结果.md`](docs/数据核对结果.md)。

## 4. 看板效果

| 指标卡 | 交易趋势 |
| --- | --- |
| ![指标卡](docs/FineBI截图/01_指标卡.png) | ![趋势图](docs/FineBI截图/02_趋势图.png) |

| 省份 × 品类 | 筛选交互 |
| --- | --- |
| ![省份品类](docs/FineBI截图/03_省份品类.png) | ![筛选后](docs/FineBI截图/04_筛选后.png) |

## 5. 目录结构

```text
ecom_warehouse/
├─ sql/                      建库 + MySQL 业务表结构 + 初始化脚本
├─ ods/    ddl/ datax/ bin/  DataX 作业、Hive 外表、抽取脚本
├─ dim/    ddl/ dql/ bin/    用户 / 商品维表
├─ dwd/    ddl/ dql/ bin/    4 张事实表 + 异常隔离表
├─ dws/    ddl/ dql/ ck_ddl/ bin/   3 张日汇总（含 CK 侧建表）
├─ ads/    ddl/ dql/ bin/    指标层，每张表 DDL / DQL 分离
├─ ck/     ddl/ dql/ bin/ install/  ClickHouse 建表、同步、抽查、离线安装
├─ deploy/                   打包上传 + 远端初始化脚本
├─ ops/                      巡检 / 启停 / 备份 / 清理
├─ scheduler/bin/            Shell 调度（含 crontab 安装）
├─ python_scheduler/         Python 调度器（PyCharm 里一键跑全链路）
├─ docs/                     流程手册、核对结果、架构图、看板截图、结果 CSV
├─ START_HERE.sh             一键自检 + 全链路执行
└─ README.md
```

每层都按 `ddl`（建表）/ `dql`（写入逻辑）/ `bin`（执行封装）拆分，改口径只动 `dql`，跑数只调 `bin`。

## 6. 怎么跑

前置：MySQL 8（业务库）、HDFS + Hive 3.1.3、Spark 3.1.3、DataX 3.0、ClickHouse 23.2 已装在同一台 Linux 机器上，
路径约定为 `/usr/local/soft/...`、项目放在 `/root/ecom_warehouse`（脚本内 `PROJ` 变量可覆盖）。

```bash
# 1. 初始化：建库建表 + 导入业务数据（首次）
bash sql/init_all.sh

# 2. 一键跑全链路：ODS → DIM → DWD → DWS → ADS → 核对 → CK
bash START_HERE.sh

# 3. 分步跑（调度脚本）
bash scheduler/bin/ods_run.sh      # 其余同理：dim_run / dwd_run / dws_run / ads_run / verify_run / ck_run
bash scheduler/bin/run_all.sh      # 串起全链路

# 4. 装定时任务（每天 01:30）
bash scheduler/bin/install_crontab.sh
```

Windows 侧（PyCharm）：

```powershell
# 打包上传到虚拟机并初始化
powershell -ExecutionPolicy Bypass -File deploy\deploy_to_master.ps1

# 或者在 PyCharm 里用 Python 调度器
python python_scheduler\scheduler.py --list
python python_scheduler\scheduler.py --full
```

## 7. 实现要点

- **幂等**：所有写入都是 `INSERT OVERWRITE ... PARTITION` + `spark.sql.sources.partitionOverwriteMode=dynamic`，
  同一天重跑只覆盖当天分区，ADS 92 行重跑后仍是 92 行。
- **异常隔离**：`dwd_reject` 承接主键重复、金额为负、时间非法等脏数据，主链路不因脏数据中断。
- **去重取最新**：明细表统一用 `row_number() over (partition by <主键> order by update_time desc)` 取最新版本。
- **密码不落明文**：DataX 的 6 份 JSON 里只有 `${MYSQL_PASSWORD}` 占位符，脚本运行时用 `sed` 注入环境变量，
  仓库里不存在真实口令。
- **口径唯一**：指标定义集中写在 `ads/dql/*.sql`，维度和过滤条件各层复用同一套定义，避免同名指标两处口径。
- **可核对**：每个金额指标都有 MySQL 侧独立核算脚本对照（见 `docs/数据核对结果.md`），不只信自己算的结果。
- **服务层幂等**：ClickHouse 用 `ReplacingMergeTree(ver)`，重放同步任务不会产生重复行。

## 8. 文档

| 文档 | 内容 |
| --- | --- |
| [docs/电商订单经营分析_完整操作流程.md](docs/电商订单经营分析_完整操作流程.md) | 完整流程：每一步的命令、校验数字、验收标准 |
| [docs/电商订单_小白操作手册.md](docs/电商订单_小白操作手册.md) | 零基础版：每一步都给「粘哪一行 / 应看到什么 / 报错怎么办」 |
| [docs/电商订单_全流程操作手册.md](docs/电商订单_全流程操作手册.md) | 全流程手册（另有 docx 版，含截图） |
| [docs/电商订单经营分析_提交说明.docx](docs/电商订单经营分析_提交说明.docx) | 项目报告：背景、架构、指标口径、实测结果、看板截图 |
| [docs/数据核对结果.md](docs/数据核对结果.md) | 逐表行数、金额勾稽、幂等验证记录 |
| [docs/FineBI看板操作手册.md](docs/FineBI看板操作手册.md) | 数据连接、驱动、数据集、图表配置步骤 |
| [docs/运维/电商订单数仓_部署与运维手册.md](docs/运维/电商订单数仓_部署与运维手册.md) | 部署、巡检、备份恢复、故障处置 |
| [docs/结果CSV/](docs/结果CSV) | ADS 三层结果明细，可直接用 Excel 打开 |

## 9. 说明

- 数据来自教学用模拟业务库（`retail_exam_large`），不含任何真实用户信息；脚本中的口令均为本机演示值，实际部署请用环境变量覆盖。
- 单机验证环境：CentOS 7 / 2 核 7.6G / JDK 1.8 / Hadoop 3.1.3 / Hive 3.1.3 / Spark 3.1.3 / MySQL 8.0.34 / DataX 3.0 / ClickHouse 23.2。

## License

[MIT](LICENSE)
