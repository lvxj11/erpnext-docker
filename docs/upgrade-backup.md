# 升级、迁移与迁移前备份

- 镜像内记录当前版本标记 `/home/frappe/frappe-bench/sites/.image_version`。容器启动时若发现挂载卷中的版本标记与镜像版本不一致（例如升级到新的小版本镜像），入口脚本会先自动执行迁移流程：
  1. 临时启动 MariaDB 与 Redis；
  2. 执行 `bench --site site1.local backup --with-files`，完整备份数据库、公共文件、私有文件和站点配置到独立备份目录；
  3. 校验备份中存在非空的数据库备份文件后，执行 `bench --site site1.local migrate` 和 `bench build`；
  4. 成功后更新版本标记并清理超出保留数量的旧迁移备份；任一步失败都会中止启动并保留备份，不会静默带着未迁移状态运行。
- 迁移前备份目录为 `/home/frappe/frappe-bench/backups`，**独立于站点数据目录 `/home/frappe/frappe-bench/sites` 和数据库目录 `/var/lib/mysql`**，建议单独挂载卷或宿主机目录，方便排查和恢复。
- 每次迁移备份是一个名为 `migration-<时间戳>/` 的目录，内容为数据库 SQL 备份、文件备份（含私有文件）和站点配置备份。默认仅保留最近 **2** 份迁移备份，用于升级迁移失败时回退，不替代正式数据备份；可通过环境变量 `MIGRATION_BACKUP_KEEP` 调整（最小 1）。
- 容量规划：每份备份约等于“数据库体积 + public/private 文件体积”，建议为备份目录预留至少 `单份备份大小 × (保留份数 + 1)` 的空间，并监控磁盘使用；例如站点数据 2GB、保留 2 份时，备份目录建议预留 6GB 以上。
- 本镜像不包含定时自动备份；除升级迁移前的自动备份外，长期备份请自行通过 `bench backup` 配合宿主机定时任务或独立备份方案完成。
- 当前自动迁移仅在镜像版本标记（`ERPNEXT_IMAGE_VERSION`，对应 ERPNext 发布版本标签）变化时触发；如果重新构建镜像时 ERPNext 版本号未变、仅其他应用分支代码更新，不会自动触发迁移，需要手动执行：
  ```bash
  docker exec -it ERPNext su -s /bin/bash frappe -c \
    'cd /home/frappe/frappe-bench && bench --site site1.local migrate && bench build'
  ```
