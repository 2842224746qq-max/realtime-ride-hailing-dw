# DWS 层：汇总数据层

## 1. 层级说明

DWS（Data Warehouse Service）层负责对 DWD 明细数据和 DIM 维度数据进行关联整合，构建订单宽表，为后续 ADS 指标分析提供统一的数据基础。

本项目通过 Flink SQL 实时关联 Paimon 中的 DWD 明细数据和 DIM 维度数据，并将结果写入 Apache Doris。

## 2. 数据流向

```
DWD + DIM（Paimon）
→ Flink SQL 实时关联
→ Doris：dws.dws_order_wide
```

## 3. SQL 文件说明

| 文件 | 作用 | 执行引擎 |
| --- | --- | --- |
| 01_doris_order_wide.sql | 创建 Doris 订单宽表 | Apache Doris |
| 02_flink_order_wide.sql | 关联 DWD、DIM 数据并写入订单宽表 | Apache Flink |

## 4. 订单宽表说明

目标表：`dws.dws_order_wide`

数据粒度：设计上为一条订单一条记录。

宽表整合内容：

- 订单基础信息
- 乘客信息
- 司机信息
- 投诉信息
- 评价信息
- 活动信息
- 奖品信息
- 行程时长及订单状态

## 5. 注意事项

- Doris 宽表通过 `DUPLICATE KEY(order_id)` 创建，不能仅凭该定义保证订单唯一。
- 多条投诉、评价或流水记录关联同一订单时，可能造成结果行数膨胀，需要结合实际数据验证。
- 乘客和司机信息通过 Flink Lookup Join 关联维度表。
- 当前 SQL 中的 HDFS、Doris 地址和认证信息属于原环境配置，后续 Docker 化时统一调整。

env_info
日期时间：2026-12-01 21:07:33 星期二 (UTC+8)