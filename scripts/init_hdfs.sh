#!/usr/bin/env bash
set -Eeuo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR"

COMPOSE=(sudo docker compose)

echo "[1/3] 检查 Docker Compose..."
"${COMPOSE[@]}" config --quiet

echo "[2/3] 等待 HDFS 就绪（最多 5 分钟）..."
ready=false

for attempt in $(seq 1 60); do
    if "${COMPOSE[@]}" exec -T master bash -c '
        set -e
        hdfs dfsadmin -safemode get 2>/dev/null | grep -q "Safe mode is OFF"
        hdfs dfsadmin -report 2>/dev/null |
            grep -Eq "Live datanodes \\([1-9][0-9]*\\):"
    ' >/dev/null 2>&1; then
        ready=true
        break
    fi

    sleep 5
done

if [[ "$ready" != true ]]; then
    echo "[ERROR] HDFS 在 5 分钟内未就绪，请检查 NameNode 和 DataNode 日志。" >&2
    exit 1
fi

echo "[3/3] 初始化 Paimon Warehouse 目录和 ACL..."

"${COMPOSE[@]}" exec -T master bash -c '
set -e

ACL_ENABLED="$(hdfs getconf -confKey dfs.namenode.acls.enabled)"
if [[ "$ACL_ENABLED" != "true" ]]; then
    echo "[ERROR] HDFS ACL 未启用，停止初始化。" >&2
    exit 1
fi

hdfs dfs -mkdir -p /data/paimon

hdfs dfs -setfacl -m \
    user::rwx,user:flink:rwx,user:root:rwx,group::r-x,mask::rwx,other::--- \
    /data/paimon

hdfs dfs -setfacl -m \
    default:user::rwx,default:user:flink:rwx,default:user:root:rwx,default:group::r-x,default:mask::rwx,default:other::--- \
    /data/paimon

hdfs dfs -getfacl /data/paimon
'

echo "[SUCCESS] HDFS Paimon Warehouse 初始化完成。"
