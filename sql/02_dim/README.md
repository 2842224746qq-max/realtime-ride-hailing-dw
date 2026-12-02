# DIM 层：维度层

## 1. 层级说明

DIM（Dimension）层负责对 ODS 层的基础数据进行清洗和规范化，形成统一的维度数据，为 DWD 和 DWS 层提供维度关联数据。
本项目使用 Flink SQL 读取 Paimon ODS 层数据，经过字段清洗后写入 Paimon DIM 层。

## 2. 数据来源

- 输入存储：Apache Paimon
- 输入数据库：`ods`
- 处理引擎：Apache Flink SQL
- 输出存储：Apache Paimon
- 输出数据库：`dim`

## 3. SQL 文件说明

| 文件 | 来源表 | 目标表 |
| --- | --- | --- |
| 01_passenger_dim.sql | ods.ods_passenger | dim.dim_passenger |
| 02_driver_dim.sql | ods.ods_driver | dim.dim_driver |
| 03_activity_dim.sql | ods.ods_activity | dim.dim_activity |
| 04_prize_dim.sql | ods.ods_prize | dim.dim_prize |

## 4. 数据处理流程

```
Paimon ODS
→ Flink SQL 数据清洗
→ Paimon DIM
```

## 5. 当前实现说明

- ✅ 已完成乘客、司机、活动、奖品 4 张维度表的处理 SQL
- ✅ 保留各维度表的业务主键
- ✅ 对姓名、联系方式、地址等字符串字段进行 TRIM 清洗
- ✅ 对部分可选字符串字段使用 NULLIF 处理空字符串
- ✅ 其他状态字段、时间字段等按照来源数据保留

## 6. 注意事项

- DIM 层依赖 ODS 层数据，需要先完成对应 ODS 表的创建和数据采集。
- 当前清洗逻辑以字符串去除首尾空格、部分可选字段空值处理为主，不涉及复杂业务规则转换。
- Paimon Warehouse 路径及 Flink Checkpoint 配置需要结合实际部署环境调整。
- Docker 化部署时，需要统一调整 HDFS、Flink 等组件的连接配置。

env_info
日期时间：2026-12-02 09:21:06 星期三 (UTC+8)