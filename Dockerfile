# Imatge única per a tots els nodes Hadoop i per al client Spark.
# Es basa en la imatge oficial d'Apache Spark (Java 17, el mateix que Hadoop 3.5 + Python 3) i hi afegeix
# Hadoop des de la imatge oficial d'Apache Hadoop. Així tots els nodes YARN
# tenen la mateixa versió de Java i de Python que el client Spark.
ARG HADOOP_VERSION=3.5.0
ARG SPARK_VERSION=4.3.0

# La imatge oficial de Hadoop només es publica per a amd64. Només en copiem
# /opt/hadoop (Java pur), així que també funciona en Mac amb Apple Silicon (arm64).
FROM --platform=linux/amd64 apache/hadoop:${HADOOP_VERSION} AS hadoop
# Client del metastore per a Spark. Hive 4.2 ja no accepta el client Hive 2.3
# que porta Spark, i els jars de Hive 4.2 requereixen Java 21. Hive 4.1 (Java 17)
# és la versió de client més nova que admet Spark i parla bé amb el metastore 4.2.
FROM apache/hive:4.1.0 AS hiveclient

FROM apache/spark:${SPARK_VERSION}-scala2.13-java17-python3-ubuntu
USER root

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      zip unzip curl netcat-openbsd procps less nano python3-pip \
 && rm -rf /var/lib/apt/lists/*

COPY --from=hadoop /opt/hadoop /opt/hadoop
COPY --from=hiveclient /opt/hive/lib /opt/hive-metastore-client

ENV HADOOP_HOME=/opt/hadoop \
    HADOOP_CONF_DIR=/opt/hadoop/etc/hadoop \
    HADOOP_MAPRED_HOME=/opt/hadoop \
    YARN_CONF_DIR=/opt/hadoop/etc/hadoop \
    SPARK_HOME=/opt/spark \
    PYSPARK_PYTHON=python3 \
    HDFS_NAMENODE_USER=root HDFS_DATANODE_USER=root \
    YARN_RESOURCEMANAGER_USER=root YARN_NODEMANAGER_USER=root
ENV PATH=$PATH:/opt/hadoop/bin:/opt/hadoop/sbin:/opt/spark/bin:/opt/spark/sbin

COPY scripts/entrypoint.sh /entrypoint.sh
# sed: per si el fitxer arriba amb salts de línia de Windows (CRLF)
RUN sed -i 's/\r$//' /entrypoint.sh && chmod +x /entrypoint.sh && mkdir -p /data
WORKDIR /root
ENTRYPOINT ["/entrypoint.sh"]
