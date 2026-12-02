# DWD 层：明细数据层

## 1. 层级说明

DWD（Data Warehouse Detail）层负责对 ODS 层采集的原始数据进行清洗、规范化和明细加工，形成结构清晰、可用于后续分析的业务明细数据。
本项目使用 Flink SQL 读取 Paimon ODS 层数据，处理后写入 Paimon DWD 层。

## 2. 数据来源

- 输入存储：Apache Paimon
- 输入数据库：`ods`
- 处理引擎：Apache Flink SQL
- 输出存储：Apache Paimon
- 输出数据库：`dwd`

## 3. SQL 文件说明

| 文件 | 来源表 | 目标表 |
| --- | --- | --- |
| 01_order_dwd.sql | ods.ods_order | dwd.dwd_order |
| 02_record_dwd.sql | ods.ods_record | dwd.dwd_record |
| 03_review_dwd.sql | ods.ods_review | dwd.dwd_review |
| 04_complaint_dwd.sql | ods.ods_complaint | dwd.dwd_complaint |

## 4. 数据处理流程

```
Paimon ODS
→ Flink SQL 数据清洗与明细加工
→ Paimon DWD
```

## 5. 当前实现说明

- ✅ 已完成订单、流水记录、评价、投诉 4 张业务明细表的处理 SQL
- ✅ 保留各明细表的业务主键
- ✅ 对部分字符串字段进行 TRIM 清洗
- ✅ 对部分可选字符串字段使用 NULLIF 处理空字符串
- ✅ 保留订单状态、金额、时间等业务字段，为后续宽表关联和指标计算提供基础

## 6. 注意事项

- DWD 层依赖 ODS 层对应数据，需要先完成 ODS 数据采集。
- 订单状态值为 0～9，具体业务含义见订单宽表 SQL 中的状态说明。
- 评价、投诉、流水记录与订单可能存在一对多关系，后续进行多表关联时需要关注数据行数膨胀问题。
- 当前 SQL 以明细清洗和字段规范化为主，尚未进行复杂的业务指标计算。
- Docker 化部署时，需要统一调整 Paimon Warehouse、HDFS 和 Flink 相关连接配置。

env_info
日期时间：2026-12-02 09:23:20 星期三 (UTC+8)