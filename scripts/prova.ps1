# Prova rapida de tot el cluster per a Windows (PowerShell).
# Executa-la des de la carpeta del projecte:
#   powershell -ExecutionPolicy Bypass -File .\scripts\prova.ps1

function Pas($text) { Write-Host "`n== $text" -ForegroundColor Cyan }
function Comprova($nom) {
    if ($LASTEXITCODE -ne 0) {
        Write-Host "ERROR a: $nom (codi $LASTEXITCODE)" -ForegroundColor Red
        exit 1
    }
}

Pas "HDFS: datanodes actius"
docker compose exec -T namenode hdfs dfsadmin -report | Select-String "Live datanodes|^Name:"
Comprova "HDFS"

Pas "YARN: nodemanagers"
docker compose exec -T resourcemanager yarn node -list
Comprova "YARN"

Pas "HDFS: pujar dades"
docker compose exec -T spark hdfs dfs -put -f /data/shared/vendes.csv /user/root/
Comprova "pujar dades"

Pas "MapReduce: wordcount sobre YARN"
docker compose exec -T spark bash -c 'hdfs dfs -rm -r -f -skipTrash /tmp/wc-out; yarn jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar wordcount /user/root/vendes.csv /tmp/wc-out && hdfs dfs -cat /tmp/wc-out/part-r-00000 | head -5'
Comprova "MapReduce"

Pas "Spark sobre YARN + taula Hive"
docker compose exec -T spark spark-submit /data/shared/exemple_spark.py
Comprova "Spark"

Pas "Hive (beeline) llegeix la taula creada per Spark"
docker compose exec -T -e HADOOP_CLIENT_OPTS="-Dorg.jline.terminal.provider=dumb" hiveserver2 beeline -u jdbc:hive2://localhost:10000/ --silent=true -e "SHOW TABLES; SELECT * FROM vendes_per_categoria;"
Comprova "Hive"

Write-Host "`nTOT CORRECTE" -ForegroundColor Green
