# 实时数据仓库 - 网约车

## 1. 项目简介

本项目基于网约车业务数据，使用 Flink、Paimon 和 Doris 构建实时数据仓库，实现从业务数据采集、数据清洗、明细加工、数据关联到业务指标查询的数据处理流程。

项目采用分层数仓架构，将业务数据划分为 ODS、DIM、DWD、DWS 和 ADS 五层，逐步完成数据整合与分析，为网约车业务运营分析提供数据支持。

项目使用 Docker Compose 统一管理基础组件，并通过自动化部署脚本完成环境检查、服务启动、HDFS Warehouse 初始化、权限配置和 Flink SQL 文件生成。

## 2. 技术栈

| 技术 | 用途 |
|---|---|
| MySQL 8.0 | 业务源数据库 |
| Flink CDC | MySQL 业务数据实时采集 |
| Apache Flink 1.20 | 实时数据处理与转换 |
| Apache Paimon 1.4 | 数据湖存储，承载 ODS、DIM、DWD 数据 |
| Apache Doris 4.1 | DWS 宽表存储与指标查询 |
| Hadoop 3.4 | HDFS 分布式存储 |
| Dinky 1.2 | Flink 作业管理与开发平台 |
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
├── config/                       # 组件配置文件
│   ├── doris/
│   ├── flink/
│   └── hadoop/
├── docker/                       # Docker 构建与初始化配置
│   ├── dinky/
│   ├── flink/
│   ├── hadoop/
│   └── mysql/
├── scripts/
│   ├── deploy.sh                 # 一键部署脚本
│   ├── init_hdfs.sh              # HDFS Warehouse 初始化
│   └── generate_sql.py           # SQL 环境变量替换与生成
├── sql/
│   ├── 00_source/                # 源数据库结构与脱敏数据
│   ├── 01_ods/                   # ODS 层 SQL
│   ├── 02_dim/                   # DIM 层 SQL
│   ├── 03_dwd/                   # DWD 层 SQL
│   ├── 04_dws/                   # DWS 层 SQL
│   └── 05_ads/                   # ADS 层 SQL
├── runtime/                      # 部署生成文件，不纳入 Git
│   └── sql/                      # 按环境生成的 Flink SQL
├── docker-compose.yml
├── .env.example                  # 环境变量模板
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

### 6.1 环境要求

部署环境为 Ubuntu 22.04，主要依赖：

- Docker
- Docker Compose 插件
- Git
- Python 3
- curl

服务器需要具备 Docker 镜像拉取和构建所需的网络访问能力。

### 6.2 获取项目

```bash
git clone https://github.com/2842224746qq-max/realtime-ride-hailing-dw.git
cd realtime-ride-hailing-dw
```

### 6.3 配置环境变量

复制环境变量模板：

```bash
cp .env.example .env
```

编辑配置：

```bash
nano .env
```

根据实际部署环境填写数据库密码、CDC 用户、Dinky 数据库用户、Doris 连接信息及 Paimon Warehouse 路径等参数。

配置完成后限制文件权限：

```bash
chmod 600 .env
```

注意：

- `.env` 保存真实密码，不要提交到 Git。
- `.env.example` 只保存配置模板，不填写真实密码。
- 不同服务器应根据实际环境调整连接参数。
- 修改已有数据库用户密码时，需要同步更新数据库中的用户密码，单纯修改 `.env` 不会自动更新已存在的 MySQL 用户。

### 6.4 一键部署

执行：

```bash
bash scripts/deploy.sh
```

部署脚本自动完成以下工作：

1. 检查 Docker、Docker Compose 和 Python 环境。
2. 检查 `.env` 是否存在、权限是否为 600，以及必要变量是否配置。
3. 检查五个 Docker 数据卷是否完整。
4. 检查 Docker Compose 配置。
5. 构建镜像并启动服务。
6. 等待 MySQL、Flink、Doris 和 Dinky 就绪。
7. 初始化 HDFS Paimon Warehouse 目录及 ACL 权限。
8. 根据 `.env` 生成部署环境对应的 Flink SQL 文件。

部署完成后，SQL 文件生成在：

```text
runtime/sql/
├── 01_ods/
├── 02_dim/
├── 03_dwd/
├── 04_dws/
└── 05_ads/
```

生成的 SQL 文件权限为 600，目录权限为 700。

### 6.5 服务访问地址

以下地址以当前服务器端口映射为准，服务端口绑定在宿主机 localhost。

| 服务 | 访问地址 | 用途 |
|---|---|---|
| Dinky | http://127.0.0.1:8888 | Flink SQL 作业管理 |
| Flink Web UI | http://127.0.0.1:8081 | Flink 集群监控 |
| HDFS NameNode | http://127.0.0.1:9870 | HDFS 管理页面 |
| Doris FE HTTP | http://127.0.0.1:18030 | Doris HTTP 接口 |
| Doris FE Query | 127.0.0.1:19030 | Doris 查询连接 |
| MySQL | 127.0.0.1:13307 | 业务数据库连接 |

如需从本地计算机访问服务器上的 Web 页面，可使用 SSH 端口转发，或根据实际网络环境配置访问方式。不要为了方便直接将数据库端口暴露到公网。

### 6.6 检查服务状态

查看容器：

```bash
sudo docker compose ps
```

查看指定服务日志：

```bash
sudo docker compose logs --tail=100 jobmanager
sudo docker compose logs --tail=100 taskmanager
sudo docker compose logs --tail=100 master
sudo docker compose logs --tail=100 dinky
```

## 7. 数据初始化与 SQL 提交

### 7.1 MySQL 业务数据初始化

项目将 MySQL 数据库初始化与业务数据导入分开处理。

首次初始化 MySQL 时：

- `docker/mysql/init.sql` 创建 `trip` 和 `dinky` 数据库。
- `docker/mysql/z-create-cdc-user.sh` 创建 CDC 用户和 Dinky 数据库用户，并配置相应权限。

业务数据文件：

```text
sql/00_source/02_trip_masked.sql
```

该文件包含脱敏后的业务表结构及数据。

**注意：** 一键部署脚本不会自动导入业务数据。首次导入前应核对目标数据库和 SQL 文件中的建表语句，确认无误后再执行。该文件包含 DROP TABLE 等建表操作，不应在已有业务数据的环境中重复导入。

`sql/00_source/01_schema.sql` 用于单独准备源表结构，不要与包含完整表结构和数据的脱敏数据文件重复执行。

### 7.2 Dinky 中提交 SQL

部署脚本生成的 SQL 文件需要在 Dinky 中按数据依赖关系提交。

建议按以下顺序：

1. ODS：建立 MySQL CDC 数据源表并写入 Paimon。
2. DIM：处理维度数据。
3. DWD：处理业务明细数据。
4. DWS：建立 Doris 宽表并执行数据关联写入。
5. ADS：执行业务指标查询。

注意：

- 每份 SQL 任务需要显式创建 Paimon Catalog，因为 Dinky 中的 SQL 任务具有独立的 TableEnvironment。
- DWS 中应先准备 Doris 目标表，再执行向 Doris 写入数据的任务。
- 提交前检查 SQL 中的环境变量是否已经正确替换。
- 不要直接提交 `sql/` 下的模板文件，应优先使用 `runtime/sql/` 中生成的部署版本。

## 8. 部署安全与数据保护

### 8.1 Docker 数据卷

项目使用以下五个具名数据卷持久化数据：

- `realtime-ride-hailing-dw_mysql-data`
- `realtime-ride-hailing-dw_namenode-data`
- `realtime-ride-hailing-dw_datanode-data`
- `realtime-ride-hailing-dw_doris-fe-meta`
- `realtime-ride-hailing-dw_doris-be-storage`

部署脚本会检查五个数据卷：

- 全部不存在：判定为首次部署。
- 全部存在：判定为已有环境。
- 只存在部分数据卷：停止部署，要求人工核实。

### 8.2 HDFS 初始化保护

NameNode 使用持久化数据卷保存元数据。

首次部署时，Hadoop 启动脚本根据 NameNode 的 `current` 目录是否存在判断是否需要初始化。

已有 NameNode 元数据时，不会重复格式化。

`init_hdfs.sh` 会检查 HDFS 是否就绪，并幂等设置 `/data/paimon` 的目录权限和默认 ACL，不会清空已有 Warehouse 数据。

### 8.3 普通重启与重新部署

普通服务启动或重新部署：

```bash
bash scripts/deploy.sh
```

该命令会执行 `docker compose up -d --build`，如果配置或镜像发生变化，可能重建相关容器并造成短暂服务中断，但不会主动删除项目具名数据卷。

**重要：**

- 不要使用 `docker compose down -v`，否则可能删除持久化数据卷。
- 不要随意执行 `docker volume rm`。
- 不要在已有业务数据的环境中重复导入脱敏数据 SQL。
- 修改 `.env` 后，应检查对应服务是否需要更新配置或重启。

## 9. 项目进度

- [x] 源数据库表结构整理
- [x] 脱敏业务数据整理
- [x] ODS 层数据采集 SQL 整理
- [x] DIM 层数据清洗 SQL 整理
- [x] DWD 层明细加工 SQL 整理
- [x] DWS 宽表 SQL 拆分与整理
- [x] ADS 指标查询 SQL 整理
- [x] 各数仓分层 README 编写
- [x] Docker Compose 部署配置
- [x] Ubuntu 服务器部署与基础服务运行验证
- [x] HDFS Paimon Warehouse 与 ACL 初始化
- [x] 部署环境 SQL 自动生成
- [ ] MySQL 业务数据初始化与核验
- [ ] ODS 至 ADS 完整数据链路验证
- [ ] Doris 指标查询验证
- [ ] FineBI 数据可视化

## 10. 后续计划

1. 初始化 MySQL 脱敏业务数据。
2. 在 Dinky 中按依赖顺序提交各层 Flink SQL。
3. 验证 MySQL CDC 到 Paimon 的数据采集。
4. 验证 DIM、DWD、DWS 数据加工结果。
5. 验证 Doris 宽表和 ADS 指标查询。
6. 接入 FineBI，完成业务指标可视化。
