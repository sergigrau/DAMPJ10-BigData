# Execució: docker compose exec spark spark-submit exemple_spark.py
from pyspark.sql import SparkSession, functions as F

spark = SparkSession.builder.appName("exemple").enableHiveSupport().getOrCreate()

df = spark.read.csv("hdfs:///user/root/vendes.csv", header=True, inferSchema=True)
df.withColumn("import", F.col("quantitat") * F.col("preu")) \
  .groupBy("categoria").agg(F.round(F.sum("import"), 2).alias("total")) \
  .write.mode("overwrite").saveAsTable("default.vendes_per_categoria")

spark.sql("SELECT * FROM default.vendes_per_categoria ORDER BY total DESC").show()
spark.stop()
