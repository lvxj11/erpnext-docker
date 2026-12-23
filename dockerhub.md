# ERPNext 一款开源 ERP 系统，界面清爽，真正完全开源。

- `latest`：停留在 15.94.1，不再更新。
- `v15`：ERPNext 15 系列的最新构建版本。
- `v16`：ERPNext 16 系列的最新构建版本。
- `v15`、`v16` 会随官方 Release 自动检测并构建更新；构建时会将对应的 `erpnext` 应用锁定到发布版本 Tag，并保留对应版本号标签（如 `v15.129.3`、`v16.64.0`）。

## 本镜像与官方镜像的区别

- **All-in-one，开箱即用**：已包含 MariaDB 数据库和 Redis，一个镜像即可满足 ERPNext 运行需求。
- **已完成站点初始化**：已建立默认站点 `site1.local` 并安装 ERPNext 应用，部署后可直接访问，无需执行 `bench new-site`、拉取并安装应用等操作。
- **预装应用**：

| 镜像标签 | 已安装应用 | 运行环境 |
|---|---|---|
| `v15` | `erpnext`、`hrms`、`print_designer`、`erpnext_china` | Python 3.11 / Node 20 / MariaDB 10.11 |
| `v16` | `erpnext`、`hrms`、`erpnext_china` | Python 3.14 / Node 24 / MariaDB 11.8 |

- `erpnext_china`（中文汉化与中国本地化）作者：余则霖，源地址：<https://gitee.com/yuzelin/erpnext_china>。

镜像内部所有进程由 supervisor 管理以提高可靠性。生产环境请自行测试酌情使用。ERPNext 是庞大复杂的系统，这种 All-in-one 方式并非最佳实践，适合于：

- 展示 / Demo
- 内部测试
- 客户 PoC
- 单机部署
- 给不熟悉 Docker 的人一条命令跑起来
- 网络环境不佳的情况下，简化降低对网络访问的依赖

## 重要变更记录

- `latest` 固定为 15.94.1 后停止更新；后续 15、16 版本线分别使用 `v15`、`v16` 标签。
- 从 15.95.0 版本及 v16 版本开始，**不再修改 `apt`、`pip`、`npm`、`yarn` 安装源为国内源**。
- `v15`：从 `v15.129.3` 之后的下一次构建起，使用 `erpnext_china` 替换原有的 `erpnext_chinese` 与 `erpnext_oob`。
- `v16`：从 `v16.64.0` 之后的下一次构建起，新增 `erpnext_china`；针对其 1.0.37 版本在 Frappe v16 下的 Desktop Icon 链接校验兼容问题，镜像构建时自动添加兼容补丁。
- 说明：Docker Hub 上目前已有的 `v15.129.3`、`v16.64.0` 镜像仍为旧应用组合，新的应用组合将在下一次自动构建并推送后生效。

## 使用方法

1. 拉取镜像：`docker pull lvxj11/erpnext:v15`（或 `lvxj11/erpnext:v16`）
2. 运行镜像（见下方示例）
3. 浏览器访问站点：示例映射端口为 `8080`，访问 `http://服务器IP:8080`；若使用 `-p 80:80`，则直接访问 `http://服务器IP`

### 示例运行脚本

```bash
docker run -d --name ERPNext -p 8080:80 \
  -v ERPNext_db:/var/lib/mysql \
  -v ERPNext_sites:/home/frappe/frappe-bench/sites \
  lvxj11/erpnext:v15
```

如需使用 ERPNext 16，将最后的镜像标签改为 `lvxj11/erpnext:v16` 即可。

> **注意**：示例中的挂载卷只能使用 Docker 命名卷模式，不能改为宿主机目录绑定挂载。使用空的主机目录挂载会覆盖容器内已有文件和目录，造成应用找不到初始化文件而启动失败；使用命名卷首次挂载新卷时，Docker 会自动将容器内已有文件复制到卷中。

## 其它说明

- 默认站点：`site1.local`
- 管理员账号：`Administrator`
- 管理员密码：`admin`
- 数据库：镜像已包含 MariaDB，默认 `root` 密码为 `Pass1234`
- 以上默认凭据仅适用于内网测试和演示，对外部署前请自行修改。
- 镜像默认仅暴露 `80` 端口，不暴露 `3306`。如需从宿主机访问数据库，可自行追加 `-p 3306:3306` 端口映射。
- `/var/lib/mysql`：容器中 MariaDB 数据存储目录
- `/home/frappe/frappe-bench/sites`：Frappe 站点存储目录
- 挂载以上两个数据卷的目的是为了数据持久化；日志目录 `/home/frappe/frappe-bench/logs` 也可按需挂载。
- 镜像内置健康检查（HTTP 访问 + MariaDB ping），可通过 `docker ps` 查看容器健康状态。
- 构建文件见：<https://github.com/lvxj11/erpnext-docker>
