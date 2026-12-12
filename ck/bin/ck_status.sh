#!/usr/bin/env bash
# 查看 CK 里的 ADS 表状态
CK="clickhouse-client --port 9001 --password 123456"
$CK --query "select name, total_rows, formatReadableSize(total_bytes) size
             from system.tables where database='ads' order by name" --format PrettyCompactMonoBlock
echo
$CK --query "select count() days, min(stat_date) d1, max(stat_date) d2,
                    round(sum(pay_amount),2) pay_amount, round(sum(net_amount),2) net
             from ads.ads_operation_day" --format PrettyCompactMonoBlock
