# Ubuntu24-EasyTier

基于 **Ubuntu 24.04** 的多功能容器镜像，集成了 **EasyTier 组网**、**SOCKS5 代理**、**SSH 远程登录**、**Nginx Web 服务**，并预装了 Node.js / Go / Deno / Claude Code / Docker CLI 等主流开发工具链，开箱即用，适合作为 AI 编程工作站、远程开发环境或网络中继节点。

---

## 目录

- [核心特性](#核心特性)
- [项目结构](#项目结构)
- [环境变量](#环境变量)
- [端口说明](#端口说明)
- [快速开始](#快速开始)
- [使用指南](#使用指南)
  - [SSH 远程登录](#1-ssh-远程登录)
  - [EasyTier 组网](#2-easytier-组网)
  - [SOCKS5 代理](#3-socks5-代理dante-server)
  - [Web 首页与反代](#4-web-首页与-nginx-反代)
  - [开发工具链](#5-开发工具链)
- [服务架构](#服务架构)
- [常见问题](#常见问题)

---

## 核心特性

| 模块 | 说明 |
|------|------|
| **EasyTier v2.2.4** | 去中心化组网工具，通过 WebSocket 协议（`ws://0.0.0.0:8443/`）建立虚拟网络 |
| **Dante Server** | SOCKS5 代理服务，监听 `1080` 端口，无需认证即可使用 |
| **OpenSSH** | SSH 服务端，支持 root 密码登录，便于远程管理容器 |
| **Nginx** | Web 服务器，承载赛博朋克风格首页，并反向代理 EasyTier 的 Web 面板 |
| **Claude Code** | Anthropic 官方 AI 编程智能体，终端原生，可读写代码、执行命令、提交版本 |
| **Node.js 24 / Go 1.24 / Deno** | 主流运行时三件套，覆盖前后端与全栈开发 |
| **Docker CLI / Compose** | 容器内可操作宿主机 Docker（需挂载 docker.sock） |
| **中文环境** | 预装 `zh_CN.UTF-8` 语言包与思源黑体 / 文泉驿正黑等中文字体 |

---

## 项目结构

```
ubuntu24-easytier/
├── Dockerfile           # 镜像构建文件
├── entrypoint.sh        # 容器启动入口脚本
├── danted.conf          # Dante SOCKS5 代理配置
├── proxy-server.conf    # Nginx 站点配置（首页 + EasyTier 反代）
├── index.html           # Web 首页（赛博朋克风格）
└── README.md            # 本文档
```

---

## 环境变量

镜像支持通过 `-e` 参数在运行时注入以下环境变量：

| 变量名 | 默认值 | 说明 |
|--------|--------|------|
| `NETWORK_SECRET` | `admin@12532` | EasyTier 网络密钥，**同一网络中的节点必须使用相同密钥才能互通** |
| `ROOT_PASSWORD` | `root@123456` | 容器 root 用户的 SSH 登录密码 |

> 安全提示：生产环境请务必通过 `-e` 修改默认密码与网络密钥。

**自定义示例：**

```bash
# 完整启动
docker run -d --name easytier \
  -p 7860:7860 \
  -e NETWORK_SECRET="my-secret-key" \
  -e ROOT_PASSWORD="MyStr0ngP@ss" \
  ubuntu24-easytier
# 快速启动 默认
docker run -d --name easytier -p 7860:7860 ubuntu24-easytier
```

---

## 端口说明

容器内监听以下端口，需通过 `-p` 映射后才能从宿主机访问：

| 容器端口 | 服务 | 用途 | 是否需映射 |
|----------|------|------|-----------|
| `7860` | Nginx | Web 首页 + EasyTier Web 面板反代 | ✅ 推荐映射 |
| `22` | sshd | SSH 远程登录 | 按需映射 |
| `1080` | danted | SOCKS5 代理 | 按需映射 |
| `8443` | easytier-core | EasyTier WebSocket 监听（组网入口） | 按需映射 |
| `15888` | easytier-core | EasyTier RPC 管理端口 | 一般无需映射 |

---

## 快速开始

### 1. 构建镜像

```bash
cd ubuntu24-easytier
docker build -t ubuntu24-easytier .
```

### 2. 运行容器（最小配置）

```bash
docker run -d --name easytier -p 7860:7860 ubuntu24-easytier
```

访问 `http://<宿主机IP>:7860/` 即可看到首页。
访问 `http://<宿主机IP>:7860/.easytier/` 即可进入 EasyTier Web 管理面板。

### 3. 运行容器（完整端口映射）

```bash
docker run -d --name easytier \
  -p 7860:7860 \
  -p 2222:22 \
  -p 1080:1080 \
  -p 8443:8443 \
  -e NETWORK_SECRET="your-secret" \
  -e ROOT_PASSWORD="your-password" \
  ubuntu24-easytier
```

### 4. 查看日志

```bash
docker logs -f easytier
```

### 5. 进入容器

```bash
docker exec -it easytier bash
```

---

## 使用指南

### 1. SSH 远程登录

容器内 sshd 监听 `22` 端口。映射后即可用任意 SSH 客户端连接：

```bash
# 假设映射为 -p 2222:22
ssh root@<宿主机IP> -p 2222
# 密码：默认 root@123456（可用 ROOT_PASSWORD 覆盖）
```

### 2. EasyTier 组网

容器启动时，`entrypoint.sh` 会根据环境变量自动生成 `/etc/easy-server.toml` 配置：

```toml
hostname = "Server"
instance_name = "default"
ipv4 = "10.10.1.1/24"              # 虚拟网卡 IP
dhcp = false
listeners = ["ws://0.0.0.0:8443/"]  # WebSocket 监听
rpc_portal = "0.0.0.0:15888"        # RPC 管理端口

[network_identity]
network_name = "easy-networker"
network_secret = "${NETWORK_SECRET}" # 注入的环境变量

[[proxy_network]]
cidr = "0.0.0.0/0"                  # 全网代理

[flags]
enable_kcp_proxy = true
no_tun = true                       # 容器内不创建 TUN 设备
use_smoltcp = true
```

**客户端接入方式：**

在其他设备安装 [EasyTier](https://github.com/EasyTier/EasyTier) 客户端，使用以下参数连接：

| 参数 | 值 |
|------|-----|
| 服务器地址 | `ws://<宿主机IP>:8443/` （映射 8443 端口后）或 `ws://<宿主机IP>:7860/.easytier/`（走 Nginx 反代） |
| 虚拟 IP | 自动分配或手动指定 `10.10.1.x`（避开 `10.10.1.1`） |
| 网络名称 | `easy-networker` |
| 网络密钥 | 与 `NETWORK_SECRET` 一致 |

连接成功后，客户端与容器将处于同一虚拟网络 `10.10.1.0/24`，可互相访问。

### 3. SOCKS5 代理（Dante Server）

Dante 在容器内监听 `1080` 端口，**无需用户名密码**（`socksmethod: username none`）。

**客户端使用示例：**

```bash
# curl 测试
curl --socks5 <宿主机IP>:1080 http://httpbin.org/ip

# 浏览器代理设置
SOCKS5 代理：<宿主机IP>:1080

# proxychains 配置 (/etc/proxychains.conf)
socks5  <宿主机IP> 1080
```

> Dante 配置文件位于容器内 `/etc/danted.conf`，如需开启认证可参考 [Dante 官方手册](https://www.inet.no/dante/doc/latest/) 修改 `socksmethod` 与 `client pass` 规则。

### 4. Web 首页与 Nginx 反代

Nginx 配置（`proxy-server.conf`）定义了两条路由：

| 路径 | 行为 |
|------|------|
| `/` | 返回 `index.html` 赛博朋克风格首页 |
| `/.easytier/` | 反向代理到 `http://127.0.0.1:8443/`，即 EasyTier WebSocket 入口 |

反代配置已启用 WebSocket 升级（`Upgrade` / `Connection`），支持长连接，超时设为 86400 秒。这意味着**即使不暴露 8443 端口，也可通过 7860 端口的 `/.easytier/` 路径接入 EasyTier 网络**，便于穿透仅开放单一端口的网络环境。

### 5. 开发工具链

容器预装了以下开发工具，进入容器后可直接使用：

| 工具 | 版本 | 命令 |
|------|------|------|
| Node.js | 24.x | `node -v` / `npm -v` |
| Go | 1.24.0 | `go version` |
| Deno | latest | `deno --version` |
| Python | 3.12 | `python3 --version` |
| Claude Code | latest | `claude` |
| Docker CLI | latest | `docker` （需挂载 `/var/run/docker.sock`） |
| docker-compose | latest | `docker-compose` |

**使用宿主机 Docker（Docker out of Docker）：**

```bash
docker run -d --name easytier \
  -p 7860:7860 \
  -v /var/run/docker.sock:/var/run/docker.sock \
  ubuntu24-easytier
```

**使用 Claude Code：**

```bash
docker exec -it easytier bash
# 容器内执行
claude
```

---

## 服务架构

容器启动时，`entrypoint.sh` 按以下顺序拉起服务：

```
┌─────────────────────────────────────────────────────┐
│                  Container (PID 1)                   │
│                                                     │
│  1. chpasswd    → 设置 root 密码                     │
│  2. 生成配置    → /etc/easy-server.toml             │
│  3. sshd        → :22      (后台守护)                │
│  4. danted      → :1080    (后台守护, SOCKS5 代理)   │
│  5. nginx       → :7860    (后台守护, Web + 反代)    │
│  6. easytier-core → :8443 / :15888 (前台, PID 1)    │
│                                                     │
│  注: easytier-core 作为前台进程保持容器存活           │
└─────────────────────────────────────────────────────┘
                          │
              ┌───────────┴───────────┐
              │   宿主机端口映射        │
              │  :7860 → Nginx         │
              │  :22   → sshd (可选)   │
              │  :1080 → dante (可选)  │
              │  :8443 → easytier(可选)│
              └───────────────────────┘
```

---

## 常见问题

### Q1: 容器启动后无法访问 EasyTier Web 面板？

确认 7860 端口已映射，并访问 `http://<宿主机IP>:7860/.easytier/`（注意路径以 `/` 结尾）。若仍无法访问，运行 `docker logs easytier` 检查 easytier-core 是否正常启动。

### Q2: EasyTier 客户端连接报 "network identity not match"？

网络密钥（`NETWORK_SECRET`）与客户端配置的密钥不一致。请确保两侧使用完全相同的密钥字符串。

### Q3: 如何修改 EasyTier 的虚拟网段？

编辑 `entrypoint.sh` 中的 `ipv4 = "10.10.1.1/24"`，重新构建镜像；或运行后进入容器修改 `/etc/easy-server.toml` 并重启 easytier-core 进程。

### Q4: SOCKS5 代理需要认证怎么办？

修改 `danted.conf`，将 `socksmethod: username none` 改为 `socksmethod: username`，并添加系统用户后重新构建镜像。详见 [Dante 配置手册](https://www.inet.no/dante/doc/latest/config/)。

### Q5: 容器内如何操作宿主机 Docker？

运行时挂载 Docker socket：`-v /var/run/docker.sock:/var/run/docker.sock`。容器内已预装 `docker` CLI 与 `docker-compose`。

---

## 致谢

- [EasyTier](https://github.com/EasyTier/EasyTier) — 去中心化组网工具
- [Dante](https://www.inet.no/dante/) — SOCKS5 代理服务器
- [Ubuntu](https://ubuntu.com/) — 基础镜像
