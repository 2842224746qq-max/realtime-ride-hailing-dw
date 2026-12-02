# ODS 层：原始数据层

## 1. 层级说明

ODS（Operational Data Store）层负责接入业务系统的原始数据，保留源数据的基本结构，为后续 DIM 和 DWD 层的数据处理提供基础。
本项目使用 Flink CDC 从 MySQL 数据库采集业务数据，并将数据写入 Apache Paimon。

## 2. 数据来源

- 来源数据库：MySQL
- 来源库名：`trip`
- 采集技术：Flink CDC
- 目标存储：Apache Paimon
- 目标库：`ods`

## 3. SQL 文件说明

| 文件 | 业务表 | 目标表 |
| --- | --- | --- |
| 01_passenger_ods.sql | 乘客表 | ods_passenger |
| 02_driver_ods.sql | 司机表 | ods_driver |
| 03_activity_ods.sql | 活动表 | ods_activity |
| 04_prize_ods.sql | 奖品表 | ods_prize |
| 05_order_ods.sql | 订单表 | ods_order |
| 06_record_ods.sql | 流水记录表 | ods_record |
| 07_review_ods.sql | 评价表 | ods_review |
| 08_complaint_ods.sql | 投诉表 | ods_complaint |

## 4. 数据处理流程

```
MySQL（trip）
→ Flink CDC 实时采集
→ Apache Paimon（ods）
```

## 5. 当前实现说明

- ✅ 已完成 8 张业务表的 CDC 采集 SQL
- ✅ 使用 Paimon 作为 ODS 层存储
- ✅ 各表根据业务主键定义 Paimon 主键
- ✅ 采用流处理模式，实现源数据的实时采集与同步

## 6. 注意事项

- MySQL CDC 连接地址、账号和密码需要根据实际部署环境配置。
- MySQL 需要开启 Binlog，并为 CDC 采集账号配置相应权限。
- Paimon Warehouse 当前使用 HDFS 存储，后续 Docker 化部署时统一调整连接地址。
- 源数据库包含个人信息，原始完整数据备份不应提交到 GitHub。

env_info
日期时间：2026-12-01 21:28:20 星期二 (UTC+8)
