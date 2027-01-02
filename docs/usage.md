# 使用说明

## 镜像标签

- `latest`：停留在 15.94.1，不再更新。
- `v15`：ERPNext 15 系列的最新构建版本。
- `v16`：ERPNext 16 系列的最新构建版本。
- `v15`、`v16` 会随官方 Release 自动检测并构建更新；构建时会将对应的 `erpnext` 应用锁定到发布版本 Tag，并保留对应版本号标签（如 `v15.129.3`、`v16.64.0`）。

## 预装应用

- **All-in-one，开箱即用**：已包含 MariaDB 数据库和 Redis，一个镜像即可满足 ERPNext 运行需求。
- **已完成站点初始化**：已建立默认站点 `site1.local` 并安装 ERPNext 应用，部署后可直接访问，无需执行 `bench new-site`、拉取并安装应用等操作。

| 镜像标签 | 已安装应用 | 运行环境 |
|---|---|---|
| `v15` | `erpnext`、`hrms`、`print_designer`、`erpnext_china` | Python 3.11 / Node 20 / MariaDB 10.11 |
| `v16` | `erpnext`、`hrms`、`erpnext_china` | Python 3.14 / Node 24 / MariaDB 11.8 |

- `erpnext_china`（中文汉化与中国本地化）作者：余则霖，源地址：<https://gitee.com/yuzelin/erpnext_china>。

## 适用场景

镜像内部所有进程由 supervisor 管理以提高可靠性。生产环境请自行测试酌情使用。ERPNext 是庞大复杂的系统，这种 All-in-one 方式并非最佳实践，适合于：

- 展示 / Demo
- 内部测试
- 客户 PoC
- 单机部署
- 给不熟悉 Docker 的人一条命令跑起来
- 网络环境不佳的情况下，简化降低对网络访问的依赖

## 快速开始

1. 拉取镜像：`docker pull lvxj11/erpnext:v15`（或 `lvxj11/erpnext:v16`）
2. 运行镜像（见下方示例）
3. 浏览器访问站点：示例映射端口为 `8080`，访问 `http://服务器IP:8080`；若使用 `-p 80:80`，则直接访问 `http://服务器IP`

### 使用 docker run

```bash
docker run -d --name ERPNext -p 8080:80 \
  -v ERPNext_db:/var/lib/mysql \
  -v ERPNext_sites:/home/frappe/frappe-bench/sites \
  -v ERPNext_logs:/home/frappe/frappe-bench/logs \
  -v ERPNext_backups:/home/frappe/frappe-bench/backups \
  lvxj11/erpnext:v15
```

如需使用 ERPNext 16，将最后的镜像标签改为 `lvxj11/erpnext:v16` 即可。

默认站点 `site1.local`，管理员账号 `Administrator`，密码 `admin`；MariaDB `root` / 数据库密码均默认 `Pass1234`。这些固定凭据仅适用于内网测试和演示，对外部署前请修改。

> **注意**：示例中的挂载卷只能使用 Docker 命名卷模式，不能改为宿主机目录绑定挂载。使用空的主机目录挂载会覆盖容器内已有文件和目录，造成应用找不到初始化文件而启动失败；使用命名卷首次挂载新卷时，Docker 会自动将容器内已有文件复制到卷中。

容器内包含后台任务 Worker，停止容器时建议显式放宽等待时间（如 `docker stop -t 180 ERPNext`），给正在执行的任务和数据库留出优雅退出时间，避免被默认的 10 秒超时强制终止。

### 使用 Docker Compose 与 TLS 反代

仓库根目录提供 `compose.yaml` 与 `Caddyfile`，直接使用 Docker Hub 上的 `lvxj11/erpnext` 镜像（无需本地构建），包含命名卷、健康检查、自动重启、资源限制以及 Caddy 自动 HTTPS 反向代理：

```bash
# 将域名替换为解析到本机的真实域名；使用 localhost 时 Caddy 使用本地自签证书
ERPNEXT_DOMAIN=erp.example.com docker compose up -d
```

- 默认使用 `v16` 标签，可通过环境变量 `ERPNEXT_TAG=v15` 切换；也可用 `ERPNEXT_CPUS`、`ERPNEXT_MEMORY` 调整资源限制。
- 容器内 Nginx 只监听 `80`，HTTPS 由 Caddy 终止并自动转发 `X-Forwarded-Proto`、`X-Forwarded-Host` 等头；如使用其他反代（Nginx/Traefik/云负载均衡），请保持同样的转发头透传，并在 TLS 终止层设置 HSTS。
- 上传大小限制当前为 `200m`，如需要更大附件或备份恢复，请同时调整反代与站点配置。

## 数据卷、默认配置与运行说明

- 默认站点：`site1.local`
- 管理员账号：`Administrator`
- 管理员密码：`admin`
- 数据库：镜像已包含 MariaDB，默认 `root` 密码为 `Pass1234`
- 以上默认凭据仅适用于内网测试和演示，对外部署前请自行修改。
- 镜像默认仅暴露 `80` 端口，不暴露 `3306`。如需从宿主机访问数据库，可自行追加 `-p 3306:3306` 端口映射。
- `/var/lib/mysql`：容器中 MariaDB 数据存储目录
- `/home/frappe/frappe-bench/sites`：Frappe 站点存储目录
- `/home/frappe/frappe-bench/logs`：Frappe 应用日志目录
- `/home/frappe/frappe-bench/backups`：升级迁移前自动备份目录（独立于站点和数据库目录）
- 挂载以上数据卷的目的是为了数据持久化和升级可回退，建议全部使用 Docker 命名卷挂载。
- 镜像内置健康检查（HTTP 访问、MariaDB/Redis 可用性及 Supervisor 进程状态），可通过 `docker ps` 查看容器健康状态。
- 内置 Redis 缓存上限为 `1GB`，队列 Redis 上限为 `512MB`（不持久化、不淘汰，队列满时拒绝新任务以避免无感丢任务）；适用于演示、测试及 4GB 内存档的小规模部署，较高负载建议使用独立 Redis 或官方镜像的分层部署方式。
- MariaDB 按 4GB 内存档做了保守调优：`innodb_buffer_pool_size=1G`、`innodb_buffer_pool_instances=1`、`max_connections=100`、`tmp_table_size` / `max_heap_table_size=64M`、`wait_timeout=300`，并开启慢查询日志（阈值 2 秒）。
- 容器默认时区为 `Asia/Shanghai`（构建参数 `TZ` 可覆盖）。
- 进程日志：MariaDB、Nginx、Frappe Web/Worker/Scheduler/Socket.IO 的控制台日志统一输出到容器 stdout/stderr，可通过 `docker logs` 查看；Frappe 应用自身日志文件位于 `/home/frappe/frappe-bench/logs` 卷。
- 容器内站点固定为 `site1.local`，Nginx 不再限制外部访问域名/Host，可直接用服务器 IP 或任意自定义域名访问；如需求同时承载多个不同站点，仍需额外配置。
