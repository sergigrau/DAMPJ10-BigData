#!/usr/bin/env bash
# Arrenca el servei indicat pel primer argument.
set -e
ROLE="$1"

# Escriu JAVA_HOME a hadoop-env.sh perquè els contenidors YARN el trobin
grep -q "^export JAVA_HOME=" "$HADOOP_CONF_DIR/hadoop-env.sh" 2>/dev/null \
  || echo "export JAVA_HOME=$JAVA_HOME" >> "$HADOOP_CONF_DIR/hadoop-env.sh" 2>/dev/null || true

wait_for() { # host port
  until nc -z "$1" "$2" 2>/dev/null; do echo "Esperant $1:$2 ..."; sleep 3; done
}

case "$ROLE" in
  namenode)
    if [ ! -d /data/namenode/current ]; then
      echo "Formatant HDFS..."
      hdfs namenode -format -force -nonInteractive clusterdocker
    fi
    exec hdfs namenode
    ;;
  datanode)  # DataNode + NodeManager al mateix node (com en un clúster real)
    wait_for namenode 9000
    mkdir -p /data/datanode /data/yarn/local /data/yarn/logs
    hdfs --daemon start datanode
    wait_for resourcemanager 8031
    exec yarn nodemanager
    ;;
  resourcemanager)
    wait_for namenode 9000
    exec yarn resourcemanager
    ;;
  client)
    wait_for namenode 9000
    hdfs dfsadmin -safemode wait
    # Directoris bàsics a HDFS
    hdfs dfs -mkdir -p /tmp /user/root /user/hive/warehouse /spark-logs /apps/spark /tmp/logs
    hdfs dfs -chmod -R 1777 /tmp /spark-logs
    hdfs dfs -chmod -R 777 /user/hive
    # Puja una sola vegada els jars de Spark perquè YARN no els hagi de copiar a cada treball
    if ! hdfs dfs -test -e /apps/spark/spark-jars.zip; then
      echo "Pujant els jars de Spark a HDFS..."
      (cd "$SPARK_HOME/jars" && zip -q -r -0 /tmp/spark-jars.zip .)
      hdfs dfs -put -f /tmp/spark-jars.zip /apps/spark/ && rm /tmp/spark-jars.zip
    fi
    echo "Client preparat."
    # Spark History Server (http://localhost:18080)
    "$SPARK_HOME/sbin/start-history-server.sh" || true
    exec tail -f /dev/null
    ;;
  *)
    exec "$@"
    ;;
esac
