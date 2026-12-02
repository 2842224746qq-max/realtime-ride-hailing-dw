FROM ride-hailing-flink:1.20.5 AS flink-deps
FROM eclipse-temurin:11-jre

WORKDIR /opt

# 解压 Dinky 官方发行包
COPY docker/dinky/dinky-release-1.20-1.2.0.tar.gz /tmp/dinky-release.tar.gz

RUN mkdir -p /opt/dinky \
    && tar -xzf /tmp/dinky-release.tar.gz \
       --strip-components=1 \
       -C /opt/dinky \
    && rm /tmp/dinky-release.tar.gz
COPY --from=flink-deps /opt/flink/lib/ /opt/dinky/extends/flink1.20/flink/
COPY --from=flink-deps /opt/flink/opt/flink-table-planner_2.12-1.20.5.jar /opt/dinky/extends/flink1.20/flink/
# 安装 Hadoop 3.4.3 客户端依赖
COPY --from=flink-deps /opt/hadoop/share/hadoop/client/hadoop-client-api-3.4.3.jar /opt/dinky/extends/flink1.20/flink/
COPY --from=flink-deps /opt/hadoop/share/hadoop/client/hadoop-client-runtime-3.4.3.jar /opt/dinky/extends/flink1.20/flink/

# 配置 Hadoop 客户端
COPY config/hadoop/core-site.xml /opt/dinky/config/
COPY config/hadoop/hdfs-site.xml /opt/dinky/config/

RUN rm -f /opt/dinky/extends/flink1.20/flink/flink-table-planner-loader-*.jar
# 安装 MySQL JDBC 驱动
COPY docker/dinky/customJar/mysql-connector-j-26.10.0.jar /opt/dinky/customJar/

# 修正 Java 11 启动参数
RUN sed -i \
    's/-XX:PermSize=512M -XX:MaxPermSize=1024M//g' \
    /opt/dinky/bin/auto.sh \
    && sed -i \
    's|-XX:+UseG1GC -XX:+PrintGCDetails -Xloggc:${APP_HOME}/logs/gc-%t.log|-XX:+UseG1GC -Xlog:gc*:file=${APP_HOME}/logs/gc.log:time,uptime,level,tags:filecount=10,filesize=20M|' \
    /opt/dinky/bin/auto.sh \
    && chmod +x /opt/dinky/bin/auto.sh \
    && mkdir -p /opt/dinky/logs /opt/dinky/run

WORKDIR /opt/dinky

EXPOSE 8888

ENTRYPOINT ["bash", "/opt/dinky/bin/auto.sh"]
CMD ["startOnPending", "1.20"]
