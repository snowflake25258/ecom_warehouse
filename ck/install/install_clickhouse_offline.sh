#!/usr/bin/env bash
# 离线安装 ClickHouse（rpm 已在 /usr/local/packages）
# 注意：CK 默认 tcp_port=9000 会和 HDFS NameNode 冲突，安装后要改成 9001
set -uo pipefail
cd /usr/local/packages || exit 1
rpm -ivh clickhouse-common-static-23.2.1.2537.x86_64.rpm
rpm -ivh clickhouse-server-23.2.1.2537.x86_64.rpm
rpm -ivh clickhouse-client-23.2.1.2537.x86_64.rpm

# 改端口 + 设置密码
sed -i 's|<tcp_port>9000</tcp_port>|<tcp_port>9001</tcp_port>|' /etc/clickhouse-server/config.xml
mkdir -p /etc/clickhouse-server/users.d
cat > /etc/clickhouse-server/users.d/default-password.xml <<'XML'
<yandex><users><default><password>123456</password></default></users></yandex>
XML

systemctl start clickhouse-server
systemctl enable clickhouse-server
clickhouse-client --port 9001 --password 123456 --query "select version()"
