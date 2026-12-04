#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

COMPOSE_PROJECT_NAME="realtime-ride-hailing-dw"
export COMPOSE_PROJECT_NAME

COMPOSE=(sudo docker compose -p "$COMPOSE_PROJECT_NAME")

echo "[1/6] 检查部署环境..."

for cmd in docker python3 stat curl; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "[ERROR] 缺少命令：$cmd" >&2
        exit 1
    fi
done

if ! docker compose version >/dev/null 2>&1; then
    echo "[ERROR] Docker Compose 插件不可用。" >&2
    exit 1
fi

if [[ ! -f .env ]]; then
    echo "[ERROR] .env 不存在，请先根据 .env.example 创建并配置。" >&2
    exit 1
fi

ENV_PERM="$(stat -c '%a' .env)"
if [[ "$ENV_PERM" != "600" ]]; then
    echo "[ERROR] .env 权限必须为 600，当前为 $ENV_PERM。" >&2
    echo "请执行：chmod 600 .env" >&2
    exit 1
fi

REQUIRED_VARS=(
    MYSQL_HOST MYSQL_PORT MYSQL_DATABASE MYSQL_USER
    MYSQL_ROOT_PASSWORD MYSQL_CDC_USER MYSQL_CDC_PASSWORD
    DINKY_DB_USER DINKY_DB_PASSWORD
    DORIS_FE_USER DORIS_FE_PASSWORD DORIS_HTTP_PORT
    DORIS_NETWORK_SUBNET DORIS_FE_IP DORIS_BE_IP
    PAIMON_WAREHOUSE
)

MISSING_VARS=()

while IFS= read -r key; do
    if ! python3 - "$key" <<'ENV_CHECK'
import re
import sys
from pathlib import Path

key = sys.argv[1]
values = {}

for raw in Path(".env").read_text(encoding="utf-8").splitlines():
    line = raw.strip()
    if not line or line.startswith("#"):
        continue
    if line.startswith("export "):
        line = line[7:].strip()
    if "=" not in line:
        continue
    name, value = line.split("=", 1)
    name = name.strip()
    value = value.strip()
    if value.startswith(("'", '"')) and value.endswith(value[0]):
        value = value[1:-1]
    if re.fullmatch(r"[A-Z][A-Z0-9_]*", name):
        values[name] = value

sys.exit(0 if values.get(key, "").strip() else 1)
ENV_CHECK
    then
        MISSING_VARS+=("$key")
    fi
done < <(printf '%s\n' "${REQUIRED_VARS[@]}")

if (( ${#MISSING_VARS[@]} > 0 )); then
    echo "[ERROR] 以下环境变量缺失或为空：" >&2
    printf '  - %s\n' "${MISSING_VARS[@]}" >&2
    exit 1
fi

echo "[OK] 环境变量检查通过。"

echo "[2/6] 检查 Docker 数据卷..."

VOLUME_NAMES=(
    mysql-data
    namenode-data
    datanode-data
    doris-fe-meta
    doris-be-storage
)

EXISTING_VOLUMES=0
MISSING_VOLUMES=()

for volume in "${VOLUME_NAMES[@]}"; do
    full_name="${COMPOSE_PROJECT_NAME}_${volume}"

    if sudo docker volume inspect "$full_name" >/dev/null 2>&1; then
        ((EXISTING_VOLUMES += 1))
    else
        MISSING_VOLUMES+=("$volume")
    fi
done

if (( EXISTING_VOLUMES == 0 )); then
    FIRST_DEPLOY=true
    echo "[INFO] 未发现已有数据卷，判定为首次部署。"
elif (( EXISTING_VOLUMES == ${#VOLUME_NAMES[@]} )); then
    FIRST_DEPLOY=false
    echo "[OK] 五个数据卷全部存在，将保留现有数据。"
else
    echo "[ERROR] 检测到数据卷不完整，拒绝继续部署！" >&2
    printf '  - 缺失：%s\n' "${MISSING_VOLUMES[@]}" >&2
    echo "[ERROR] 请先人工核实数据卷，不要自动创建或删除数据卷。" >&2
    exit 1
fi


echo "[3/6] 检查 Docker Compose 配置..."

if ! "${COMPOSE[@]}" config --quiet; then
    echo "[ERROR] Docker Compose 配置检查失败，停止部署。" >&2
    exit 1
fi

echo "[OK] Docker Compose 配置检查通过。"

echo "[4/6] 构建并启动 Docker 服务..."

if ! "${COMPOSE[@]}" up -d --build; then
    echo "[ERROR] Docker 服务启动失败，请检查容器日志。" >&2
    exit 1
fi

echo "[OK] Docker 服务启动命令执行完成。"

echo "[5/6] 等待服务健康..."

wait_for_url() {
    local name="$1"
    local url="$2"

    for attempt in $(seq 1 60); do
        if curl -fsS --max-time 5 "$url" >/dev/null 2>&1; then
            echo "[OK] $name 已就绪。"
            return 0
        fi
        sleep 5
    done

    echo "[ERROR] $name 在 5 分钟内未就绪：$url" >&2
    return 1
}

wait_for_mysql() {
    for attempt in $(seq 1 60); do
        local container_id
        container_id="$("${COMPOSE[@]}" ps -q mysql 2>/dev/null || true)"

        if [[ -n "$container_id" ]]; then
            local health
            health="$(sudo docker inspect \
                --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' \
                "$container_id" 2>/dev/null || true)"

            if [[ "$health" == "healthy" ]]; then
                echo "[OK] MySQL 已健康。"
                return 0
            fi
        fi

        sleep 5
    done

    echo "[ERROR] MySQL 在 5 分钟内未达到 healthy 状态。" >&2
    return 1
}

wait_for_mysql
wait_for_url "Flink REST" "http://127.0.0.1:8081/overview"
wait_for_url "Doris FE" "http://127.0.0.1:18030/api/health"
wait_for_url "Dinky" "http://127.0.0.1:8888/"

echo "[INFO] 初始化 HDFS Warehouse 和 ACL..."
if ! bash scripts/init_hdfs.sh; then
    echo "[ERROR] HDFS 初始化失败。" >&2
    exit 1
fi

echo "[OK] 服务健康检查完成。"

echo "[6/6] 生成部署专用 Flink SQL..."

if ! python3 scripts/generate_sql.py; then
    echo "[ERROR] Flink SQL 生成失败。" >&2
    exit 1
fi

echo "[SUCCESS] 部署流程完成。"
echo "[INFO] SQL 文件位于 runtime/sql/，请在 Dinky 中按业务依赖顺序提交任务。"
echo "[INFO] 本脚本不会自动导入 MySQL 业务数据，也不会自动提交 Flink SQL 任务。"
