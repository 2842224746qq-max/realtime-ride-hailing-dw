#!/bin/bash
set -e

# Hadoop 安装目录
export HADOOP_HOME=/opt/hadoop
export HADOOP_CONF_DIR=/opt/flink/conf

# 获取 Hadoop 完整依赖 classpath
export HADOOP_CLASSPATH="$("${HADOOP_HOME}/bin/hadoop" classpath)"

# 调用 Flink 官方启动入口
exec /docker-entrypoint.sh "$@"