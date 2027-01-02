# 重要变更记录

- `latest` 固定为 15.94.1 后停止更新；后续 15、16 版本线分别使用 `v15`、`v16` 标签。
- 从 15.95.0 版本及 v16 版本开始，**不再修改 `apt`、`pip`、`npm`、`yarn` 安装源为国内源**。
- `v15`：从 `v15.129.3` 之后的下一次构建起，使用 `erpnext_china` 替换原有的 `erpnext_chinese` 与 `erpnext_oob`。
- `v16`：从 `v16.64.0` 之后的下一次构建起，新增 `erpnext_china`；针对其 1.0.37～1.0.39 在 Frappe v16 下的 Desktop Icon 链接校验兼容问题，镜像构建时自动添加 `ignore_links=True` 兼容补丁，并在构建阶段校验补丁确实生效，上游若变化导致补丁未命中会使构建直接失败。
- 容器运行配置完善：支持升级版本变化时的迁移前备份与自动迁移、独立备份卷、进程日志统一输出到容器 stdout/stderr、4GB 内存档的 MariaDB/Redis 保守调优、默认 `Asia/Shanghai` 时区、健康检查覆盖数据库/Redis/Supervisor 状态，以及可按任意外部域名访问。
