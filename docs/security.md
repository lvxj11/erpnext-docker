# 正式使用前的安全设置

镜像预置的 `Administrator` 密码 `admin` 和数据库密码 `Pass1234` 仅方便演示测试；计划正式使用时，请在开放到网络前修改，并妥善保管 `sites/site1.local/site_config.json` 与备份文件。

## 修改管理员密码

可在登录后通过页面修改，或在宿主机执行：

```bash
docker exec -it ERPNext bench --site site1.local set-admin-password '新的管理员密码'
```

## 修改数据库密码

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
