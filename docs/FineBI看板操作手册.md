# FineBI 看板操作手册（逐点击版 · 与智慧地铁同一套做法）

> 目标：把 ClickHouse 里 `ads` 库的 4 张表接到 FineBI，做出试卷任务 6 要求的经营看板并截图。
> 访问地址：**http://192.168.175.100:37799/webroot/decision**
> 数据源：ClickHouse（**JDBC 走 HTTP 8123**，驱动 `clickhouse4j-1.4.4-SNAPSHOT.jar`）
> 账号：CK `default / 123456`；FineBI 登录用你之前设的（默认 `admin`）

---

## 0. 开工前确认（30 秒）

```shell
# FineBI 是否在跑
curl -s -o /dev/null -w 'finebi=%{http_code}\n' http://127.0.0.1:37799/webroot/decision
# CK 是否有数据（JDBC 走的就是 8123）
curl -s "http://default:123456@127.0.0.1:8123/?query=select%20count()%20from%20ads.ads_operation_day"
```

期望：`finebi=200` 或 `302`，第二行输出 `92`。

**FineBI 打不开时**（多半是内存被 Doris 挤掉）：

```shell
for pid in $(ps -ef | grep -i "FineBi" | grep -v grep | awk '{print $2}'); do kill -9 $pid; done
sleep 5
/usr/local/soft/doris-2.1.11/be/bin/stop_be.sh --daemon
/usr/local/soft/doris-2.1.11/fe/bin/stop_fe.sh
cd /usr/local/soft/FineBI/bin && nohup ./finebi start > /tmp/finebi_start.log 2>&1 &
# 等 60~90 秒，浏览器 Ctrl+F5
```

---

## 1. 第 1 关：驱动（和地铁大屏完全一致）

### 1.0 已经替你装好了

FineBI 的 `dianshang` 加载器里已放好 4 个 jar 并写进 finedb，**不用再上传**：

```text
/usr/local/soft/FineBi/webapps/webroot/WEB-INF/assets/drivers/dianshang/
├── clickhouse4j-1.4.4-SNAPSHOT.jar   ← 驱动本体
├── log4j-1.2.17.jar
├── slf4j-api-1.7.7.jar
└── slf4j-log4j12-1.7.5.jar
```

驱动类名：**`cc.blynk.clickhouse.ClickHouseDriver`**
配置：`DriverLoaderConfig.driverLoaders = ["zhihuiditie","dianshang"]`，`loadingStrategy=childFirst`。

**只有报 `Driver not found` 才需要重启**（JVM 只在启动那一刻扫驱动目录）：

```shell
for pid in $(ps -ef | grep -i "FineBi" | grep -v grep | awk '{print $2}'); do kill -9 $pid; done
sleep 5
cd /usr/local/soft/FineBI/bin && nohup ./finebi start > /tmp/finebi_start.log 2>&1 &
```

### 1.1 换机器时怎么自己传

驱动为 ClickHouse JDBC 全家桶（4 个 jar，即上方目录清单）。

1. **管理系统 → 数据连接 → 驱动管理 → 上传驱动文件**
2. 一次选中 4 个 jar → 确定 → **保存**
3. **重启 FineBI**
4. 确认加载：

```shell
mysql -uroot -p123456 -e "select id, value from finedb.fine_conf_entity where id like 'DriverLoaderConfig%';"
```

> 上传开关已开：`SystemConfig.driverUpload = true`。
> 若报"不允许上传此文件"：`update finedb.fine_conf_entity set value='true' where id='SystemConfig.driverUpload';` 再重启。

---

## 2. 第 2 关：数据连接（已预置 `ecomck`）

**连接已经建好了**，你只需确认：

1. **管理系统 → 数据连接 → 数据连接管理**
2. 列表里找到 **`ecomck`** → 点开 → 点 **测试连接** → 应显示"连接成功" → 保存

它的配置是：

| 配置项 | 值 |
| --- | --- |
| 数据库类型 | 其他JDBC |
| 驱动 | `cc.blynk.clickhouse.ClickHouseDriver` |
| 主机 | `192.168.175.100`（或 `master`） |
| 端口 | **8123**（HTTP，不是 9001） |
| 用户名 / 密码 | `default` / `123456` |
| 数据连接URL | `jdbc:clickhouse://master:8123/ads` |
| 模式 | `ads` |

### 2.1 如果连接有问题：手建一条

1. 数据连接管理 → 右上 **新建数据连接** → **其他 → 其他JDBC**
2. 按下表填：

| 配置项 | 填什么 |
| --- | --- |
| 数据连接名称 | `ck_ads` |
| 驱动 | `cc.blynk.clickhouse.ClickHouseDriver`（下拉没有就手输） |
| 主机 / 端口 | `192.168.175.100` / **`8123`** |
| 用户名 / 密码 | `default` / `123456` |
| 数据连接URL | `jdbc:clickhouse://192.168.175.100:8123/ads` |
| 模式 | `ads` |

3. **测试连接** → 成功 → 保存

### 2.2 四个必踩的坑（地铁当时全踩过）

| 坑 | 现象 | 正确做法 |
| --- | --- | --- |
| 类名照抄语雀 | `ClassNotFound: ru.yandex.clickhouse.ClickHouseDriver` | 用 **`cc.blynk.clickhouse.ClickHouseDriver`** |
| 端口写成 9001 | 连接超时 | JDBC 用 **8123**（9001 是命令行客户端的 TCP 端口） |
| URL 没带库 | 看不到表 | URL 结尾 **`/ads`**，模式也选 `ads` |
| URL 自动变成 `jdbc:h2://...` | 测试失败 | 展开高级设置手动改；仍是 h2 说明驱动没加载 → 重启 FineBI |

---

## 3. 第 3 关：数据包 + 数据集

1. 顶部 **公共数据** → 左侧 **新建 → 新建数据包**，命名 `电商订单经营数据`
2. 进入数据包 → **新建数据集 → 数据库表**
3. 选连接 `ecomck`，左边库选 **`ads`**，右边勾 **4 张表**：
   - `ads_operation_day`（92 行，主指标）
   - `ads_province_day`（917 行）
   - `ads_category_day`（552 行）
   - `dws_user_pay_day`（9,993 行，人数去重用）
4. 确定后数据包下出现 4 个数据集

---

## 4. 四个指标卡（4 分）

新建 **仪表板**「经营总览」，逐个加「指标卡」：

| 组件 | 数据集 | 字段 | 聚合 | 格式 |
| --- | --- | --- | --- | --- |
| 支付金额 | `ads_operation_day` | `pay_amount` | 求和 | 千分位、2 位小数 |
| 支付订单数 | `ads_operation_day` | `pay_order_cnt` | 求和 | 整数 |
| 支付用户数 | `dws_user_pay_day` | `user_id` | **去重计数** | 整数（见第 10 节） |
| 支付客单价 | `ads_operation_day` | `pay_aov` | 平均 | 2 位小数 |

---

## 5. 支付 / 退款 / 净收款趋势（3 分）

1. 添加「折线图」，数据集 `ads_operation_day`
2. 横轴 `stat_date`；纵轴依次拖 `pay_amount`、`refund_amount`、`net_amount`（求和）
3. 纵轴千分位、2 位小数；图例改名「支付金额 / 退款金额 / 净收款」

---

## 6. 省份支付金额 Top10（2 分）

1. 添加「柱状图」，数据集 `ads_province_day`
2. 横轴 `province`，纵轴 `pay_amount`（求和），按金额降序
3. 过滤 → 排名 → 前 10；建议用横向柱状图

---

## 7. 品类支付金额占比（2 分）

1. 添加「饼图」，数据集 `ads_category_day`
2. 维度 `category`，指标 `pay_amount`（求和）
3. 标签显示类别名 + 百分比（2 位）

---

## 8. 新老支付用户趋势（2 分）

1. 添加「组合图」，数据集 `ads_operation_day`
2. 横轴 `stat_date`；柱 `new_pay_user_cnt`（求和，左轴）；线 `old_user_ratio`（平均，右轴百分比 0~1）

---

## 9. 日期筛选（2 分）

1. 仪表板上方加「日期区间」过滤组件
2. 绑定 `stat_date` 与 `pay_date`，关联到所有相关组件

---

## 10. 人数去重（关键，别踩坑）

**问题**：日期范围一选，`pay_user_cnt` 相加会把同一人重复计数。

**方案 A（推荐）**：人数卡用 `dws_user_pay_day` 数据集，指标 `user_id` 选「去重计数」。
**方案 B**：人数卡固定单日，并在看板注明"单日口径"。
**范围客单价**：`sum(pay_amount) / sum(pay_order_cnt)`，不要对每日客单价求平均。

---

## 11. 口径说明卡（2 分）

底部放「文本」组件，粘贴：

```text
指标口径
1 支付金额：成功支付流水金额之和，按支付日
2 支付订单数：成功支付订单ID去重数，按支付日
3 支付用户数：成功支付订单的用户ID去重数（范围筛选用 dws_user_pay_day 去重）
4 支付商品件数：成功支付订单明细 quantity 之和，退款不冲减
5 支付客单价：支付金额 ÷ 支付订单数（分母为 0 显示空）
6 支付人均消费：支付金额 ÷ 支付用户数
7 退款金额：成功退款金额之和，按退款日
8 净收款金额：当日支付金额 − 当日成功退款
9 新支付用户数：首次成功支付日期为当日的人数
10 老客支付用户占比：首次支付日早于当日的人数 ÷ 当日支付用户数
数据源：ClickHouse ads 库（Spark SQL 计算，2026-07-01 ~ 2026-09-30 共 92 天）
```

---

## 12. 截图清单

| 文件名 | 内容 |
| --- | --- |
| `01_指标卡.png` | 四个指标卡 |
| `02_趋势图.png` | 支付/退款/净收款三条线 |
| `03_省份品类.png` | 省份 Top10 柱状 + 品类饼图 |
| `04_筛选后.png` | 选一段日期（如 7/18~7/20 活动日）后的整体效果 |

存到 `ecom_warehouse/docs/FineBI截图/`。

---

## 13. 常见问题

| 现象 | 原因 | 处理 |
| --- | --- | --- |
| `Driver not found` | 上传驱动后没重启 | 按 1.0 强制重启 FineBI |
| 测试连接超时 | 端口写成 9001/3306 | 改成 **8123** |
| 库里没有表 | 模式没选 ads / URL 没带 /ads | 改 URL 与模式 |
| 日期被当文本 | CK Date 类型识别问题 | 数据集里把 `stat_date` 转日期类型 |
| 指标卡显示空 | 分母为 0 时本来就是 NULL | 正常，口径正确 |
| 页面打不开 | 内存不足 | 停 Doris 后重启 FineBI（第 0 节） |
