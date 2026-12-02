# Source Database

## 1. 数据来源

本目录保存网约车项目的源业务数据库结构。

- 数据库名称：`trip`
- 原始数据库版本：MySQL 5.7.20
- 原始数据文件：`trip.sql`
- 字符编码：UTF-8

## 2. 文件说明

| 文件 | 说明 |
|---|---|
| `01_schema.sql` | 源数据库表结构初始化脚本 |

`01_schema.sql` 从原始数据库备份中提取，只保留数据库创建语句和表结构，不包含业务数据。

共包含 8 张源表：

- activity
- complaint
- driver
- order
- passenger
- prize
- record
- review

## 3. 使用方式

在 MySQL 客户端中执行 `01_schema.sql`，即可创建 `trip` 数据库及上述数据表。

Linux 环境下可以使用：

```bash
mysql -u root -p < sql/00_source/01_schema.sql
```
Windows 环境可以在 CMD 中执行对应的 MySQL 导入命令。
4. 注意事项
1. 本文件仅包含表结构，不包含任何业务数据。
2. 原始完整备份 trip.sql 仅用于本地数据恢复和开发，不应提交到 GitHub。
3. 原始备份包含业务数据及个人信息，注意妥善保管。
4. SQL 中包含 DROP TABLE IF EXISTS，重新执行会删除并重建同名数据表。请勿在存有重要数据的数据库中直接执行。
5. 当前文件用于还原源数据库结构，后续 ODS、DIM、DWD 等层级的 SQL 将分别存放在对应目录中。