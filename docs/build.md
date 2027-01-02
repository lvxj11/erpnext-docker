# 构建说明

## 目录

| 目录 | 说明 | 镜像 tag |
|---|---|---|
| `erpnext15/` | ERPNext v15（Python 3.11 / Node 20，MariaDB 10.11） | `lvxj11/erpnext:v15` |
| `erpnext16/` | ERPNext v16（Python 3.14 / Node 24，MariaDB 11.8） | `lvxj11/erpnext:v16` |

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
