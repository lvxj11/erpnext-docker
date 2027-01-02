# erpnext-docker

ERPNext v15 / v16 一体化（AIO）Docker 镜像构建仓库，镜像包含 Frappe、ERPNext、MariaDB、Redis、nginx 及常用应用，开箱即用。

| 镜像标签 | 说明 |
|---|---|
| `v15` | ERPNext 15 系列最新构建 |
| `v16` | ERPNext 16 系列最新构建 |
| `latest` | 停留在 15.94.1，不再更新 |

## 快速开始

```bash
docker run -d --name ERPNext -p 8080:80 \
  -v ERPNext_db:/var/lib/mysql \
  -v ERPNext_sites:/home/frappe/frappe-bench/sites \
  -v ERPNext_logs:/home/frappe/frappe-bench/logs \
  -v ERPNext_backups:/home/frappe/frappe-bench/backups \
  lvxj11/erpnext:v16
```

访问 `http://服务器IP:8080`；默认站点 `site1.local`，管理员账号 `Administrator`、密码 `admin`，数据库 `root` 密码 `Pass1234`。默认凭据仅适用于内网测试和演示，对外部署前请修改。

## 文档

- [使用说明](docs/usage.md)：镜像标签、预装应用、运行示例、Docker Compose 与 TLS 反代、数据卷与运行配置。
- [升级、迁移与备份](docs/upgrade-backup.md)：自动迁移流程与迁移前备份说明。
- [安全设置](docs/security.md)：修改默认管理员密码和数据库密码。
- [构建说明](docs/build.md)：本地构建、自动构建及 Actions Secrets 配置。
- [重要变更记录](docs/changelog.md)：版本线与镜像配置的重要变更。

Docker Hub 页面说明见：[`dockerhub.md`](dockerhub.md)。
