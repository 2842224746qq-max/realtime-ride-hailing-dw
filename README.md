# 实时数据仓库 - 网约车

## 1. 项目简介

本项目基于网约车业务数据，使用 Flink、Paimon 和 Doris 构建实时数据仓库，实现从业务数据采集、数据清洗、明细加工、数据关联到业务指标查询的完整处理流程。

项目采用分层数仓架构，将业务数据划分为 ODS、DIM、DWD、DWS 和 ADS 五层，逐步完成数据整合与分析，为网约车业务运营分析提供数据支持。

## 2. 技术栈

| 技术 | 用途 |
|---|---|
| MySQL | 业务源数据库 |
| Flink CDC | MySQL 数据实时采集 |
| Apache Flink SQL | 实时数据处理与转换 |
| Apache Paimon | 数据湖存储，承载 ODS、DIM、DWD 数据 |
| Apache Doris | DWS 宽表存储与指标查询 |
| Dinky | Flink 作业管理与开发平台 |
| Docker Compose | 容器化部署与服务编排 |

## 3. 数据仓库分层

| 分层 | 主要职责 | 存储 |
|---|---|---|
| ODS | 通过 Flink CDC 接入 MySQL 业务数据 | Paimon |
| DIM | 清洗和规范化维度数据 | Paimon |
| DWD | 清洗和加工业务明细数据 | Paimon |
| DWS | 关联明细数据与维度数据，构建订单宽表 | Doris |
| ADS | 基于宽表编写业务指标查询 | Doris |

### 数据处理流程

MySQL → Flink CDC → Paimon ODS → DIM / DWD → Flink SQL → Doris DWS → ADS 指标查询

## 4. 项目目录

```text
realtime-ride-hailing-dw/
├── config/                  # 组件配置文件
│   ├── doris/
│   ├── flink/
│   └── paimon/
├── docker/                  # Docker 相关配置
├── docs/                    # 项目文档
├── scripts/                 # 辅助脚本
├── sql/
│   ├── 00_source/           # 源数据库表结构
│   ├── 01_ods/              # ODS 层 SQL
│   ├── 02_dim/              # DIM 层 SQL
│   ├── 03_dwd/              # DWD 层 SQL
│   ├── 04_dws/              # DWS 层 SQL
│   ├── 05_ads/              # ADS 层 SQL
│   └── 99_validation/       # 数据验证 SQL
├── tests/                   # 测试文件
├── .env.example             # 环境变量配置模板
├── .gitignore
└── README.md
```

## 5. 核心实现

### 5.1 数据采集

使用 Flink CDC 采集 MySQL 中的乘客、司机、订单、活动、奖品、流水记录、评价和投诉等 8 张业务表，并写入 Paimon ODS 层。

### 5.2 数据清洗与加工

- DIM 层：对乘客、司机、活动和奖品等维度数据进行字段清洗和规范化。
- DWD 层：对订单、流水记录、评价和投诉等业务数据进行明细加工。
- DWS 层：使用 Flink SQL 关联 DWD 明细数据和 DIM 维度数据，构建订单宽表并写入 Doris。

### 5.3 指标查询

基于 Doris 中的订单宽表编写 ADS 指标查询 SQL，目前包含：

- 全平台冒泡率
- 分小时冒泡率
- 每日冒泡率
- 城市维度每日冒泡率

## 6. 部署说明

项目计划使用 Docker Compose 统一管理 MySQL、Hadoop、Flink、Doris 和 Dinky 等组件。

具体部署配置、环境变量及启动步骤将在 Docker 部署配置完成后补充。

## 7. 项目进度

- [x] 源数据库表结构整理
- [x] ODS 层数据采集 SQL 整理
- [x] DIM 层数据清洗 SQL 整理
- [x] DWD 层明细加工 SQL 整理
- [x] DWS 宽表 SQL 拆分与整理
- [x] ADS 指标查询 SQL 整理
- [x] 各数仓分层 README 编写
- [ ] Docker Compose 部署配置
- [ ] Ubuntu 服务器部署与运行验证
- [ ] 数据链路完整性验证
- [ ] FineBI 数据可视化