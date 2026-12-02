#!/usr/bin/env bash
# Prova ràpida de tot el clúster. Executa-la des de la carpeta del projecte: ./scripts/prova.sh
set -e
echo "== HDFS: datanodes actius"
docker compose exec -T namenode hdfs dfsadmin -report | grep -E "Live datanodes|^Name:"
echo "== YARN: nodemanagers"
docker compose exec -T resourcemanager yarn node -list
echo "== HDFS: pujar dades"
docker compose exec -T spark hdfs dfs -put -f /data/shared/vendes.csv /user/root/
echo "== MapReduce: wordcount sobre YARN"
docker compose exec -T spark bash -c 'hdfs dfs -rm -r -f -skipTrash /tmp/wc-out; yarn jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar wordcount /user/root/vendes.csv /tmp/wc-out && hdfs dfs -cat /tmp/wc-out/part-r-00000 | head -5'
echo "== Spark sobre YARN + taula Hive"
docker compose exec -T spark spark-submit /data/shared/exemple_spark.py
echo "== Hive (beeline) llegeix la taula creada per Spark"
docker compose exec -T -e HADOOP_CLIENT_OPTS="-Dorg.jline.terminal.provider=dumb" hiveserver2 beeline -u jdbc:hive2://localhost:10000/ --silent=true -e "SHOW TABLES; SELECT * FROM vendes_per_categoria;"
echo "TOT CORRECTE"
