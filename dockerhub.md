# ERPNext 一款开源 ERP 系统，界面清爽，真正完全开源。

一体化（All-in-one）Docker 镜像，内置 Frappe、ERPNext、MariaDB、Redis、Nginx 及常用应用，已初始化默认站点 `site1.local`，拉取即可运行。

- `latest`：停留在 15.94.1，不再更新。
- `v15`：ERPNext 15 系列的最新构建版本（Python 3.11 / Node 20 / MariaDB 10.11）。
- `v16`：ERPNext 16 系列的最新构建版本（Python 3.14 / Node 24 / MariaDB 11.8）。
- `v15`、`v16` 会随官方 Release 自动检测并构建更新，并保留版本号标签（如 `v15.129.3`、`v16.64.2`）。

## 预装应用

| 镜像标签 | 已安装应用 |
|---|---|
| `v15` | `erpnext`、`hrms`、`print_designer`、`erpnext_china` |
| `v16` | `erpnext`、`hrms`、`erpnext_china` |

`erpnext_china`（中文汉化与中国本地化）作者：余则霖，源地址：<https://gitee.com/yuzelin/erpnext_china>。

## 快速开始

```bash
docker run -d --name ERPNext -p 8080:80 \
  -v ERPNext_db:/var/lib/mysql \
  -v ERPNext_sites:/home/frappe/frappe-bench/sites \
  -v ERPNext_logs:/home/frappe/frappe-bench/logs \
  -v ERPNext_backups:/home/frappe/frappe-bench/backups \
  lvxj11/erpnext:v16
```

- 访问 `http://服务器IP:8080`；默认站点 `site1.local`，管理员账号 `Administrator`，密码 `admin`。
- 数据库已内置 MariaDB，默认 `root` 密码为 `Pass1234`。
- 以上默认凭据仅适用于内网测试和演示，对外部署前请修改。
- 挂载卷请使用 Docker 命名卷，不要改为宿主机目录绑定挂载，否则会覆盖容器内初始化文件。
- 停止容器建议使用 `docker stop -t 180 ERPNext`，预留优雅退出时间。
- 镜像适用于演示、内部测试、客户 PoC、单机部署等场景；生产环境请自行测试并做好备份与安全设置。

## 完整说明

升级迁移与自动备份、Docker Compose 与 TLS 反代、默认端口/卷/健康检查、MariaDB 与 Redis 调优、修改默认密码等详细文档见 GitHub 仓库：

<https://github.com/lvxj11/erpnext-docker>
