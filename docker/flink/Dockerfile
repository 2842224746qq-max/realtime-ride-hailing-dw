# 第一阶段：使用 Hadoop 3.4.3 官方镜像提供客户端依赖
FROM apache/hadoop:3.4.3 AS hadoop

# 第二阶段：下载 Paimon Flink Connector
FROM curlimages/curl:8.12.1 AS paimon

RUN curl -fL \
    https://repo.maven.apache.org/maven2/org/apache/paimon/paimon-flink-1.20/1.4.2/paimon-flink-1.20-1.4.2.jar \
    -o /tmp/paimon-flink-1.20-1.4.2.jar

# 第三阶段：下载 Doris Flink Connector
FROM curlimages/curl:8.12.1 AS doris

RUN curl -fL -C - \
    --retry 8 --retry-all-errors --retry-delay 5 \
    --connect-timeout 30 --max-time 1800 \
    https://repo.maven.apache.org/maven2/org/apache/doris/flink-doris-connector-1.20/26.3.0/flink-doris-connector-1.20-26.3.0.jar \
    -o /tmp/flink-doris-connector-1.20-26.3.0.jar \
    && echo "34eeead8d431b1a8ae02455f7b4fae044af11308  /tmp/flink-doris-connector-1.20-26.3.0.jar" | sha1sum -c -

# 第四阶段：构建 Flink 镜像

FROM flink:1.20.5-scala_2.12-java11

USER root

# 复制 Hadoop 客户端
COPY --from=hadoop /opt/hadoop /opt/hadoop

# 安装 Paimon Connector
COPY --from=paimon /tmp/paimon-flink-1.20-1.4.2.jar /opt/flink/lib/

# 安装 Doris Flink Connector
COPY --from=doris /tmp/flink-doris-connector-1.20-26.3.0.jar /opt/flink/lib/

# MySQL JDBC 依赖
COPY docker/dinky/customJar/flink-connector-jdbc-3.4.0-1.20.jar /opt/flink/lib/
COPY docker/dinky/customJar/mysql-connector-j-26.10.0.jar /opt/flink/lib/

# 复制 Flink 配置
COPY config/flink/flink-conf.yaml /opt/flink/conf/flink-conf.yaml
COPY config/flink/core-site.xml /opt/flink/conf/core-site.xml
COPY config/flink/hdfs-site.xml /opt/flink/conf/hdfs-site.xml

# 复制启动脚本
COPY docker/flink/entrypoint.sh /entrypoint.sh

# 设置权限
RUN chmod +x /entrypoint.sh \
    && chmod -R a+rX /opt/hadoop \
    && chown flink:flink /entrypoint.sh \
    /opt/flink/conf/flink-conf.yaml \
    /opt/flink/conf/core-site.xml \
    /opt/flink/conf/hdfs-site.xml

# Hadoop 环境变量
ENV HADOOP_HOME=/opt/hadoop
ENV HADOOP_CONF_DIR=/opt/flink/conf

# 使用自定义入口
ENTRYPOINT ["/entrypoint.sh"]

USER flink
