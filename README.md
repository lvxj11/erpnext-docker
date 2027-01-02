# erpnext-docker

ERPNext v15 / v16 一体化（AIO）Docker 镜像构建仓库，镜像包含 Frappe、ERPNext、MariaDB、Redis、nginx 及常用应用，开箱即用。

## 目录

| 目录 | 说明 | 镜像 tag |
|---|---|---|
| `erpnext15/` | ERPNext v15（Python 3.11 / Node 20，MariaDB 10.11） | `lvxj11/erpnext:v15` |
| `erpnext16/` | ERPNext v16（Python 3.14 / Node 24，MariaDB 11.8） | `lvxj11/erpnext:v16` |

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

## 升级、迁移与迁移前备份

- 镜像内记录当前版本标记 `/home/frappe/frappe-bench/sites/.image_version`。容器启动时若发现挂载卷中的版本标记与镜像版本不一致（例如升级到新的小版本镜像），入口脚本会先自动执行迁移流程：
  1. 临时启动 MariaDB 与 Redis；
  2. 执行 `bench --site site1.local backup --with-files`，完整备份数据库、公共文件、私有文件和站点配置到独立备份目录；
  3. 校验备份中存在非空的数据库备份文件后，执行 `bench --site site1.local migrate` 和 `bench build`；
  4. 成功后更新版本标记并清理超出保留数量的旧迁移备份；任一步失败都会中止启动并保留备份，不会静默带着未迁移状态运行。
- 迁移前备份目录为 `/home/frappe/frappe-bench/backups`，**独立于站点数据目录 `/home/frappe/frappe-bench/sites` 和数据库目录 `/var/lib/mysql`**，建议单独挂载卷或宿主机目录，方便排查和恢复。
- 每次迁移备份是一个名为 `migration-<时间戳>/` 的目录，内容为数据库 SQL 备份、文件备份（含私有文件）和站点配置备份。默认仅保留最近 **2** 份迁移备份，用于升级迁移失败时回退，不替代正式数据备份；可通过环境变量 `MIGRATION_BACKUP_KEEP` 调整（最小 1）。
- 容量规划：每份备份约等于“数据库体积 + public/private 文件体积”，建议为备份目录预留至少 `单份备份大小 × (保留份数 + 1)` 的空间，并监控磁盘使用；例如站点数据 2GB、保留 2 份时，备份目录建议预留 6GB 以上。
- 本镜像不包含定时自动备份；除升级迁移前的自动备份外，长期备份请自行通过 `bench backup` 配合宿主机定时任务或独立备份方案完成。
- 容器内站点固定为 `site1.local`，Nginx 不再限制外部访问域名/Host，可直接用服务器 IP 或任意自定义域名访问；如需求同时承载多个不同站点，仍需额外配置。
- 当前自动迁移仅在镜像版本标记（`ERPNEXT_IMAGE_VERSION`，对应 ERPNext 发布版本标签）变化时触发；如果重新构建镜像时 ERPNext 版本号未变、仅其他应用分支代码更新，不会自动触发迁移，需要手动执行：
  ```bash
  docker exec -it ERPNext su -s /bin/bash frappe -c \
    'cd /home/frappe/frappe-bench && bench --site site1.local migrate && bench build'
  ```

## 正式使用前的安全设置

镜像预置的 `Administrator` 密码 `admin` 和数据库密码 `Pass1234` 仅方便演示测试；计划正式使用时，请在开放到网络前修改，并妥善保管 `sites/site1.local/site_config.json` 与备份文件。

### 修改管理员密码

可在登录后通过页面修改，或在宿主机执行：

```bash
docker exec -it ERPNext bench --site site1.local set-admin-password '新的管理员密码'
```

### 修改数据库密码

修改前建议先做一次备份（`bench --site site1.local backup --with-files`），并在维护窗口操作。以下步骤同时修改 MariaDB 的 root 密码和站点数据库用户密码；站点数据库用户名和库名默认是类似 `_c5950596ae5c6537` 的随机字符串，可在 `site_config.json` 中查看。

```bash
# 1. 进入容器
docker exec -it ERPNext bash
cd /home/frappe/frappe-bench

# 2. 查看站点数据库用户名（通常与 db_name 相同）
jq -r '.db_user // .db_name' sites/site1.local/site_config.json

# 3. 使用当前 root 密码登录 MariaDB（默认 Pass1234）
mariadb -uroot -p
```

在 MariaDB 中执行（将 `_xxxx` 替换为第 2 步查到的用户名，密码替换为新密码）：

```sql
ALTER USER '_xxxx'@'localhost' IDENTIFIED BY '新的站点数据库密码';
ALTER USER 'root'@'localhost' IDENTIFIED BY '新的Root密码';
ALTER USER 'root'@'%' IDENTIFIED BY '新的Root密码';
FLUSH PRIVILEGES;
```

退出 MariaDB 后，同步修改站点配置中的数据库密码：

```bash
su -s /bin/bash frappe -c "cd /home/frappe/frappe-bench && bench --site site1.local set-config db_password '新的站点数据库密码'"
```

完成后退出容器并重启：`docker restart ERPNext`。健康检查会读取站点数据库凭据进行探测；如修改过 root 密码，后续升级迁移的备份使用的是站点数据库用户，因此保持 `db_password` 与 MariaDB 用户密码一致即可。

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

## 重要变更记录

- `latest` 固定为 15.94.1 后停止更新；后续 15、16 版本线分别使用 `v15`、`v16` 标签。
- 从 15.95.0 版本及 v16 版本开始，**不再修改 `apt`、`pip`、`npm`、`yarn` 安装源为国内源**。
- `v15`：从 `v15.129.3` 之后的下一次构建起，使用 `erpnext_china` 替换原有的 `erpnext_chinese` 与 `erpnext_oob`。
- `v16`：从 `v16.64.0` 之后的下一次构建起，新增 `erpnext_china`；针对其 1.0.37～1.0.39 在 Frappe v16 下的 Desktop Icon 链接校验兼容问题，镜像构建时自动添加 `ignore_links=True` 兼容补丁，并在构建阶段校验补丁确实生效，上游若变化导致补丁未命中会使构建直接失败。
- 容器运行配置完善：支持升级版本变化时的迁移前备份与自动迁移、独立备份卷、进程日志统一输出到容器 stdout/stderr、4GB 内存档的 MariaDB/Redis 保守调优、默认 `Asia/Shanghai` 时区、健康检查覆盖数据库/Redis/Supervisor 状态，以及可按任意外部域名访问。

## 本地构建

```bash
cd erpnext15   # 或 erpnext16
bash build-aio.sh        # 构建并打 tag
bash build-aio.sh test   # 构建并运行 test 阶段自检
```

## 自动构建

- `.github/workflows/detect-erpnext-updates.yml`：每天检测 frappe/erpnext 的新 release，通过 `repository_dispatch` 触发对应版本构建。
- `.github/workflows/docker-erpnext-v15-automatic.yml` / `docker-erpnext-v16-automatic.yml`：构建并推送镜像到 Docker Hub。

自动推送需要在仓库的 Actions Secrets 中配置：

- `DOCKER_HUB_USERNAME`、`DOCKER_HUB_TOKEN`：用于登录 Docker Hub 并推送镜像。
- `GITEE_TOKEN`：Gitee 私人令牌，用于构建时克隆 `erpnext_china`（GitHub Actions 运行环境无法匿名访问 Gitee）；令牌通过 BuildKit secret 传入，不会写入镜像。

Docker Hub 页面说明见：[`dockerhub.md`](dockerhub.md)。
