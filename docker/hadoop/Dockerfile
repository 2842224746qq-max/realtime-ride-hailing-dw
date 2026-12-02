
FROM apache/hadoop:3.4.3

USER root

COPY config/hadoop/core-site.xml /opt/hadoop/etc/hadoop/core-site.xml
COPY config/hadoop/hdfs-site.xml /opt/hadoop/etc/hadoop/hdfs-site.xml

RUN mkdir -p /opt/hadoop/data/namenode \
    /opt/hadoop/data/datanode \
    /opt/hadoop/tmp \
    && chown -R hadoop:users /opt/hadoop/data /opt/hadoop/tmp

USER hadoop
