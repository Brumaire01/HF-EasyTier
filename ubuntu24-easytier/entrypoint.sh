#!/bin/bash
set -e

# 设置 root 密码（默认 root@123456，可通过 ROOT_PASSWORD 环境变量覆盖）
echo "root:${ROOT_PASSWORD}" | chpasswd

# 生成 easytier 配置文件，注入环境变量
cat > /etc/easy-server.toml << EOF
hostname = "Server"
instance_name = "default"
ipv4 = "10.10.1.1/24"
dhcp = false
listeners = ["ws://0.0.0.0:8443/"]
mapped_listeners = []
exit_nodes = []
peer = []
rpc_portal = "0.0.0.0:15888"
[network_identity]
network_name = "easy-networker"
network_secret = "${NETWORK_SECRET}"
[[proxy_network]]
cidr = "0.0.0.0/0"
[flags]
enable_kcp_proxy = true
no_tun = true
use_smoltcp = true
EOF

echo "=== Starting sshd ==="
/usr/sbin/sshd

echo "=== Starting dante-server ==="
danted -f /etc/danted.conf -D

echo "=== Starting nginx ==="
nginx

echo "=== Starting easytier-core ==="
exec easytier-core -c /etc/easy-server.toml
