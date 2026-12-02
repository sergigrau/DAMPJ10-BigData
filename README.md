# DAMPJ10 · Big Data amb Docker: Hadoop, Hive i Spark

Aquest repositori conté un **clúster de Big Data complet** que funciona al teu ordinador amb **Docker Desktop**. Inclou:

- **Apache Hadoop 3.5.0**: HDFS per emmagatzemar dades, YARN per executar treballs i MapReduce.
- **Apache Hive 4.2.1**: SQL sobre les dades de HDFS.
- **Apache Spark 4.3.0**: processament en memòria amb Python (PySpark), Scala i SQL.

Està pensat per funcionar en un ordinador amb **8 GB de RAM**.

> [!TIP]
> Si ja tens Docker Desktop instal·lat i configurat, ves directament a l'[apartat 4](#4-descarregar-el-projecte).

## Índex

1. [Com és el clúster](#1-com-és-el-clúster)
2. [Requisits](#2-requisits)
3. [Instal·lar i configurar Docker Desktop](#3-installar-i-configurar-docker-desktop)
4. [Descarregar el projecte](#4-descarregar-el-projecte)
5. [Arrencar el clúster per primera vegada](#5-arrencar-el-clúster-per-primera-vegada)
6. [Comprovar que tot funciona](#6-comprovar-que-tot-funciona)
7. [Treballar amb el clúster](#7-treballar-amb-el-clúster)
8. [Aturar, reprendre i reiniciar](#8-aturar-reprendre-i-reiniciar)
9. [Resolució de problemes](#9-resolució-de-problemes)
10. [Referència ràpida](#10-referència-ràpida)

---

## 1. Com és el clúster

El clúster està format per **7 contenidors** que es comuniquen entre ells:

```mermaid
flowchart TB
    subgraph Hadoop
        NN["namenode<br/>HDFS: metadades"]
        RM["resourcemanager<br/>YARN: reparteix recursos"]
        DN1["datanode1<br/>DataNode + NodeManager"]
        DN2["datanode2<br/>DataNode + NodeManager"]
    end
    subgraph Hive
        MS["metastore<br/>catàleg de taules"]
        HS2["hiveserver2<br/>consultes SQL (beeline, JDBC)"]
    end
    SP["spark<br/>client Spark + History Server"]

    NN --- DN1
    NN --- DN2
    RM --- DN1
    RM --- DN2
    HS2 --> MS
    SP --> MS
    SP -- "envia treballs" --> RM
    HS2 -- "llegeix i escriu" --> NN
    SP -- "llegeix i escriu" --> NN
```

| Contenidor | Funció |
|---|---|
| `namenode` | Mestre de HDFS. Sap en quins nodes està guardat cada bloc de cada fitxer. |
| `datanode1`, `datanode2` | Guarden els blocs de dades (cada bloc es guarda **2 vegades**, una a cada node). També fan de **NodeManager**: executen els treballs de YARN. |
| `resourcemanager` | Mestre de YARN. Reparteix la memòria i la CPU dels NodeManagers entre els treballs. |
| `metastore` | Guarda la definició de les taules de Hive (noms, columnes, on són les dades). |
| `hiveserver2` | Rep consultes SQL i les executa. Hi connectes amb `beeline` o amb DBeaver. |
| `spark` | Des d'aquí llances `pyspark`, `spark-shell`, `spark-sql` i `spark-submit`. Els treballs s'executen a YARN. |

**Spark i Hive comparteixen el mateix metastore**: una taula creada amb Spark es veu des de Hive, i a l'inrevés.

---

## 2. Requisits

| | Mínim |
|---|---|
| **Memòria RAM** | 8 GB (n'hi haurem de donar 5-6 GB a Docker) |
| **Disc lliure** | 15 GB |
| **Sistema operatiu** | Windows 10/11 de 64 bits, macOS 13 o posterior (Intel o Apple Silicon M1/M2/M3/M4) o Linux de 64 bits |
| **Connexió a Internet** | Només la primera vegada: es descarreguen uns **5 GB** |
| **Processador** | Amb virtualització activada (a Windows es comprova a l'[apartat 3.1](#31-windows)) |

> [!IMPORTANT]
> Mentre fas servir el clúster, **tanca els programes que consumeixen molta memòria** (navegadors amb moltes pestanyes, IntelliJ, màquines virtuals...). Amb 8 GB de RAM, el clúster i el sistema operatiu ja n'ocupen la major part.

---

## 3. Instal·lar i configurar Docker Desktop

Si ja tens Docker Desktop, **comprova igualment l'apartat de memòria** del teu sistema operatiu.

### 3.1 Windows

**Pas 1. Comprova que la virtualització està activada.**

1. Obre l'**Administrador de tasques** (`Ctrl` + `Shift` + `Esc`).
2. Ves a la pestanya **Rendiment** → **CPU**.
3. A baix a la dreta ha de posar **Virtualització: Habilitat**.

Si posa *Deshabilitat*, l'has d'activar a la BIOS/UEFI de l'ordinador (l'opció s'anomena *Intel VT-x*, *Intel Virtualization Technology*, *AMD-V* o *SVM Mode*). Si no saps com fer-ho, demana-ho al professor.

**Pas 2. Instal·la WSL 2** (el subsistema Linux de Windows que fa servir Docker).

1. Fes clic dret al botó d'inici → **Terminal (Administrador)** o **Windows PowerShell (Administrador)**.
2. Escriu:

   ```powershell
   wsl --install
   ```

3. Si et diu que ja està instal·lat, actualitza'l:

   ```powershell
   wsl --update
   ```

4. **Reinicia l'ordinador.**

**Pas 3. Instal·la Docker Desktop.**

1. Descarrega'l de https://www.docker.com/products/docker-desktop/ → **Download for Windows – AMD64**. Si el teu ordinador és ARM (poc habitual), tria **ARM64**.
2. Executa l'instal·lador i deixa marcada l'opció **Use WSL 2 instead of Hyper-V**.
3. Quan acabi, reinicia si t'ho demana.
4. Obre **Docker Desktop**. Accepta les condicions. No cal crear cap compte: pots fer clic a **Skip** o **Continue without signing in**.
5. Espera que a baix a l'esquerra aparegui **Engine running** en verd.

**Pas 4. Dona-li prou memòria a Docker.**

A Windows, la memòria de Docker la decideix WSL 2, i per defecte pot ser massa poca. La configurem amb un fitxer:

1. Prem `Win` + `R`, escriu `notepad %UserProfile%\.wslconfig` i prem **Retorn**. Si et pregunta si vols crear el fitxer, digues que **Sí**.
2. Enganxa-hi aquest contingut:

   ```ini
   [wsl2]
   memory=6GB
   processors=4
   swap=4GB
   ```

3. Desa el fitxer (`Ctrl` + `S`) i tanca el Bloc de notes.

   > [!WARNING]
   > Comprova que el fitxer es diu exactament `.wslconfig`, sense `.txt` al final. A l'Explorador de fitxers, activa **Visualitza → Mostra → Extensions de noms de fitxer** per veure-ho.

4. Tanca Docker Desktop (clic dret a la icona de la balena a la barra de tasques → **Quit Docker Desktop**).
5. Obre PowerShell i executa:

   ```powershell
   wsl --shutdown
   ```

6. Torna a obrir Docker Desktop.

**Pas 5. Instal·la Git** (opcional, però recomanat): https://git-scm.com/download/win. Deixa totes les opcions per defecte.

### 3.2 macOS

**Pas 1. Esbrina quin processador tens.**

Menú  → **Quant a aquest Mac**. Si a *Xip* posa **Apple M1, M2, M3 o M4**, és **Apple Silicon**. Si posa *Processador Intel*, és **Intel**.

**Pas 2. Instal·la Docker Desktop.**

1. Descarrega'l de https://www.docker.com/products/docker-desktop/ triant **Download for Mac – Apple Silicon** o **Download for Mac – Intel** segons el pas anterior.
2. Obre el fitxer `Docker.dmg` i arrossega la icona de Docker a la carpeta **Aplicacions**.
3. Obre **Docker** des d'Aplicacions. Accepta les condicions i els permisos que demani. No cal crear cap compte.
4. Espera que a baix a l'esquerra aparegui **Engine running** en verd.

**Pas 3. Dona-li prou memòria a Docker.**

1. A Docker Desktop, fes clic a la **roda dentada** (Settings), a dalt a la dreta.
2. Ves a **Resources** → **Advanced**.
3. Posa:
   - **CPU limit**: 4 (o el màxim si en tens menys)
   - **Memory limit**: **6 GB** (mínim 5 GB)
   - **Swap**: 2 GB
   - **Disk usage limit**: almenys 64 GB
4. Fes clic a **Apply & restart**.

**Pas 4. Git** ja ve amb macOS. La primera vegada que escriguis `git` al Terminal, potser et demanarà instal·lar les *Command Line Tools*: accepta-ho.

### 3.3 Linux (Ubuntu)

Segueix la guia oficial: https://docs.docker.com/desktop/setup/install/linux/ubuntu/

També pots fer servir **Docker Engine** sense l'aplicació gràfica (https://docs.docker.com/engine/install/ubuntu/). En aquest cas no cal configurar la memòria: els contenidors fan servir directament la de l'ordinador.

### 3.4 Comprova la instal·lació

Obre un terminal (a Windows, **PowerShell**; a macOS, l'aplicació **Terminal**) i escriu:

```bash
docker version
```

```bash
docker compose version
```

Totes dues ordres han de mostrar un número de versió, sense errors. Comprova també la memòria disponible per a Docker:

```bash
docker info
```

Busca la línia `Total Memory`: ha de ser **5 GiB o més**.

---

## 4. Descarregar el projecte

> [!TIP]
> Fes servir una carpeta amb una ruta curta, **sense espais ni accents**. Per exemple, `C:\bigdata` a Windows o `~/bigdata` a macOS/Linux.

### Opció A: amb Git (recomanada)

Així podràs obtenir les actualitzacions que publiqui el professor amb `git pull`.

**Windows (PowerShell):**

```powershell
mkdir C:\bigdata
cd C:\bigdata
git clone https://github.com/sergigrau/DAMPJ10-BigData.git
cd DAMPJ10-BigData
```

**macOS / Linux (Terminal):**

```bash
mkdir -p ~/bigdata
cd ~/bigdata
git clone https://github.com/sergigrau/DAMPJ10-BigData.git
cd DAMPJ10-BigData
```

### Opció B: descarregant un ZIP

1. Ves a https://github.com/sergigrau/DAMPJ10-BigData
2. Fes clic al botó verd **Code** → **Download ZIP**.
3. Descomprimeix el ZIP a la carpeta `C:\bigdata` (Windows) o `~/bigdata` (macOS).
4. Obre un terminal dins de la carpeta descomprimida, que es dirà `DAMPJ10-BigData-master`:
   - **Windows**: obre la carpeta a l'Explorador, fes clic dret en un espai buit → **Obre al Terminal**.
   - **macOS**: obre el Terminal, escriu `cd ` (amb un espai al final), arrossega la carpeta a la finestra del Terminal i prem **Retorn**.

### Comprova que ets a la carpeta correcta

Escriu `ls` (o `dir` a Windows). Has de veure, entre d'altres:

```
config  data  docker-compose.yml  Dockerfile  README.md  scripts
```

> [!IMPORTANT]
> **Totes les ordres `docker compose` d'aquesta guia s'han d'executar des d'aquesta carpeta.**

---

## 5. Arrencar el clúster per primera vegada

1. Assegura't que **Docker Desktop està obert** i posa **Engine running**.
2. Al terminal, dins de la carpeta del projecte, escriu:

   ```bash
   docker compose up -d --build
   ```

   Aquesta ordre:
   - descarrega les imatges oficials d'Apache (≈ 5 GB);
   - construeix la imatge del clúster, que s'anomena `bigdata/hadoop-spark`;
   - crea i arrenca els 7 contenidors.

   **La primera vegada pot trigar de 10 a 30 minuts**, segons la connexió. Les següents vegades arrenca en menys d'un minut.

3. Quan acabi, veuràs una cosa semblant a:

   ```
    ✔ Container bigdata-namenode-1          Started
    ✔ Container bigdata-datanode1-1         Started
    ✔ Container bigdata-datanode2-1         Started
    ✔ Container bigdata-resourcemanager-1   Started
    ✔ Container bigdata-metastore-1         Started
    ✔ Container bigdata-hiveserver2-1       Started
    ✔ Container bigdata-spark-1             Started
   ```

4. **Espera 1 o 2 minuts** perquè tots els serveis acabin d'arrencar per dins. Hive és el que triga més.

---

## 6. Comprovar que tot funciona

### 6.1 Estat dels contenidors

```bash
docker compose ps
```

Tots els contenidors han d'estar en estat **Up** (o *running*). Si algun posa *Restarting*, ves a la [resolució de problemes](#9-resolució-de-problemes).

També ho pots veure a **Docker Desktop → Containers**: hi apareix un grup anomenat **bigdata** amb els 7 contenidors en verd.

### 6.2 Prova automàtica

Hi ha un script que prova totes les parts del clúster: HDFS, YARN, MapReduce, Spark i Hive. Triga uns 2 minuts.

**Windows (PowerShell):**

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\prova.ps1
```

**macOS / Linux:**

```bash
./scripts/prova.sh
```

Si tot va bé, a la part final veuràs:

```
== Spark sobre YARN + taula Hive
+------------+-------+
|   categoria|  total|
+------------+-------+
| Informàtica|2564.77|
|      Mobles|  730.0|
|Il·luminació|  210.0|
+------------+-------+
== Hive (beeline) llegeix la taula creada per Spark
...
TOT CORRECTE
```

### 6.3 Interfícies web

Obre-les al navegador:

| Servei | Adreça | Què hi veuràs |
|---|---|---|
| **HDFS** | http://localhost:9870 | A *Datanodes* han d'aparèixer els 2 nodes. A *Utilities → Browse the file system* pots navegar per HDFS. |
| **YARN** | http://localhost:8088 | A *Nodes* han d'aparèixer els 2 NodeManagers. A *Applications* veuràs els treballs executats. |
| **Spark History Server** | http://localhost:18080 | Historial de les aplicacions de Spark que ja han acabat. |
| **Spark (aplicació activa)** | http://localhost:4040 | Només funciona mentre tens una sessió de Spark oberta. |
| **HiveServer2** | http://localhost:10002 | Sessions i consultes de Hive. |
| DataNode 1 / DataNode 2 | http://localhost:9864 · http://localhost:9865 | |
| NodeManager 1 / NodeManager 2 | http://localhost:8042 · http://localhost:8043 | |

> [!NOTE]
> Alguns enllaços de la web de YARN apunten a adreces com `http://datanode1:8042`, que el navegador no troba. Fes servir les adreces `localhost` de la taula.

---

## 7. Treballar amb el clúster

### 7.1 Obrir un terminal dins del clúster

Gairebé tot ho farem des del contenidor **`spark`**, que té totes les eines: `hdfs`, `yarn`, `pyspark`, `spark-shell`, `spark-sql`, `spark-submit`...

**Des del terminal:**

```bash
docker compose exec spark bash
```

El símbol del sistema canviarà a una cosa com `root@spark:/data/shared#`. Ara ets **dins del contenidor**. Per sortir-ne, escriu `exit`.

**Des de Docker Desktop:** ves a **Containers** → **bigdata** → **spark-1** → pestanya **Exec**. Escriu `bash` per tenir un terminal més còmode.

### 7.2 La carpeta compartida `data`

La carpeta **`data`** del projecte, al teu ordinador, és la mateixa carpeta que **`/data/shared`** dins dels contenidors.

- Si hi copies un fitxer des del teu ordinador (per exemple, `data/clients.csv`), el trobaràs dins del contenidor a `/data/shared/clients.csv`.
- Els scripts de Python que hi escriguis (amb VS Code, per exemple) els pots executar directament amb `spark-submit`.

Hi trobaràs dos fitxers d'exemple: `vendes.csv` i `exemple_spark.py`.

### 7.3 HDFS

Dins del contenidor `spark`:

```bash
# Veure el contingut de l'arrel de HDFS
hdfs dfs -ls /

# Crear una carpeta
hdfs dfs -mkdir -p /user/root/practica1

# Pujar un fitxer del teu ordinador (carpeta data) a HDFS
hdfs dfs -put /data/shared/vendes.csv /user/root/practica1/

# Veure'n el contingut
hdfs dfs -cat /user/root/practica1/vendes.csv

# Veure en quins datanodes s'ha guardat cada bloc (n'hi ha d'haver 2 còpies)
hdfs fsck /user/root/practica1/vendes.csv -files -blocks -locations

# Baixar un fitxer de HDFS a la carpeta data
hdfs dfs -get /user/root/practica1/vendes.csv /data/shared/vendes_copia.csv

# Esborrar
hdfs dfs -rm -r /user/root/practica1

# Estat del clúster: espai i datanodes
hdfs dfsadmin -report
```

### 7.4 MapReduce

Exemple del càlcul de π amb MapReduce sobre YARN:

```bash
yarn jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-*.jar pi 2 100
```

Mentre s'executa, obre http://localhost:8088 i veuràs l'aplicació en estat *RUNNING*.

Altres ordres útils de YARN:

```bash
yarn node -list               # NodeManagers actius
yarn application -list        # aplicacions en execució
yarn application -kill <id>   # aturar una aplicació
yarn logs -applicationId <id> # registres d'una aplicació acabada
```

### 7.5 Spark

Totes les eines de Spark s'executen **sobre YARN** per defecte.

**PySpark interactiu:**

```bash
pyspark
```

```python
df = spark.read.csv("hdfs:///user/root/vendes.csv", header=True, inferSchema=True)
df.show()
df.groupBy("categoria").sum("quantitat").show()
spark.sql("SHOW TABLES").show()
exit()
```

> [!NOTE]
> Si et diu que `vendes.csv` no existeix, puja'l primer: `hdfs dfs -put /data/shared/vendes.csv /user/root/`.

**Scala interactiu:**

```bash
spark-shell
```

**SQL** (amb les taules de Hive):

```bash
spark-sql
```

```sql
SHOW TABLES;
SELECT * FROM vendes_per_categoria;
```

**Executar un programa:**

```bash
spark-submit /data/shared/exemple_spark.py
```

Obre el fitxer `data/exemple_spark.py` per veure com es llegeix un CSV de HDFS, es transforma i es desa com a taula de Hive.

> [!TIP]
> Per a proves ràpides, pots executar Spark en mode local, sense YARN. Arrenca més de pressa i fa servir menys memòria:
> ```bash
> pyspark --master "local[2]"
> ```

### 7.6 Hive

Hive es fa servir amb **beeline**, el client de línia d'ordres. S'executa al contenidor `hiveserver2`:

```bash
docker compose exec hiveserver2 beeline -u jdbc:hive2://localhost:10000/
```

```sql
SHOW DATABASES;
CREATE DATABASE IF NOT EXISTS botiga;
USE botiga;

CREATE TABLE persones (nom STRING, edat INT) STORED AS PARQUET;
INSERT INTO persones VALUES ('Anna', 30), ('Pau', 25), ('Marta', 41);
SELECT * FROM persones WHERE edat > 26;

-- Taula externa sobre un CSV que ja és a HDFS
CREATE EXTERNAL TABLE vendes_csv (
  id INT, producte STRING, categoria STRING, quantitat INT, preu DOUBLE)
ROW FORMAT DELIMITED FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/user/hive/externes/vendes'
TBLPROPERTIES ('skip.header.line.count'='1');
```

Per sortir de beeline: `!quit`.

Per omplir la taula externa, copia el CSV a la seva carpeta des del contenidor `spark`:

```bash
hdfs dfs -mkdir -p /user/hive/externes/vendes
hdfs dfs -put /data/shared/vendes.csv /user/hive/externes/vendes/
```

**Connectar-s'hi des de DBeaver** (o un altre client JDBC):

1. **Nova connexió** → **Apache Hive**.
2. **Host**: `localhost`, **Port**: `10000`, **Database**: `default`.
3. Deixa l'usuari i la contrasenya en blanc.
4. DBeaver et demanarà descarregar el controlador: accepta-ho.

> [!NOTE]
> Les taules de Hive d'aquest clúster **no són transaccionals (ACID)**, perquè Spark les pugui llegir i escriure. Si vols practicar amb ACID, crea la taula amb `TBLPROPERTIES ('transactional'='true')`. Tingues en compte que aleshores Spark no la podrà llegir.

---

## 8. Aturar, reprendre i reiniciar

Totes aquestes ordres s'executen des de la carpeta del projecte.

| Vull... | Ordre | Es conserven les dades? |
|---|---|---|
| Aturar el clúster en acabar la sessió | `docker compose stop` | ✅ Sí |
| Tornar-lo a engegar | `docker compose start` | ✅ Sí |
| Aturar-lo i esborrar els contenidors | `docker compose down` | ✅ Sí (són als volums) |
| Engegar-lo després d'un `down` | `docker compose up -d` | ✅ Sí |
| **Començar de zero**, esborrant totes les dades de HDFS i Hive | `docker compose down -v` | ❌ **No** |

També pots aturar i engegar el grup **bigdata** des de **Docker Desktop → Containers**, amb els botons ⏹ i ▶.

> [!TIP]
> Quan no facis servir el clúster, **atura'l**. Ocupa uns 3 GB de memòria encara que no hi facis res.

### Actualitzar el projecte

Si el professor publica canvis i has descarregat el projecte amb Git:

```bash
git pull
docker compose up -d --build
```

Si l'has descarregat en ZIP, torna'l a descarregar, descomprimeix-lo en una carpeta nova i, des d'aquesta carpeta, executa `docker compose up -d --build`.

---

## 9. Resolució de problemes

Per veure què passa dins d'un contenidor, mira'n els registres:

```bash
docker compose logs -f hiveserver2
```

Canvia `hiveserver2` pel nom del servei que vulguis revisar. Prem `Ctrl` + `C` per sortir. També els pots veure a **Docker Desktop → Containers →** el contenidor **→ Logs**.

### Un contenidor està en estat *Restarting* o *Exited*

Gairebé sempre és **falta de memòria**.

1. Comprova la memòria de Docker amb `docker info` (línia `Total Memory`). Ha de ser de 5 GiB o més. Si no ho és, revisa l'[apartat 3](#3-installar-i-configurar-docker-desktop).
2. Tanca altres programes.
3. Reinicia el clúster:

   ```bash
   docker compose down
   docker compose up -d
   ```

### `Bind for 0.0.0.0:XXXX failed: port is already allocated`

Un altre programa ja fa servir aquest port. Pot ser un altre clúster de Docker d'una altra assignatura, un MySQL, etc.

- Atura els altres contenidors: a **Docker Desktop → Containers**, atura tot el que no sigui **bigdata**.
- Si és un programa del teu ordinador, tanca'l. Una altra opció és canviar el port a `docker-compose.yml`: per exemple, `"8088:8088"` → `"18088:8088"`. Aleshores la web serà a http://localhost:18088.

### `docker: command not found` o `Cannot connect to the Docker daemon`

Docker Desktop no està obert, o encara està arrencant. Obre'l i espera que posi **Engine running**.

### Windows: `WSL 2 installation is incomplete` o Docker Desktop no arrenca

Executa en PowerShell com a administrador i reinicia l'ordinador:

```powershell
wsl --update
```

Si continua fallant, comprova que la virtualització està activada (apartat 3.1, pas 1).

### Windows: `exec /entrypoint.sh: no such file or directory`

El projecte s'ha descarregat amb salts de línia de Windows. Reconstrueix la imatge:

```powershell
docker compose build --no-cache
docker compose up -d
```

### Un treball de Spark es queda en estat `ACCEPTED` i no avança

YARN no té prou memòria lliure per executar-lo. Normalment és perquè hi ha una altra sessió de Spark oberta (un `pyspark` en un altre terminal, per exemple).

- Tanca les altres sessions de Spark.
- Mira les aplicacions actives a http://localhost:8088, o amb `yarn application -list`, i atura les que sobrin amb `yarn application -kill <id>`.

### `Name node is in safe mode`

Passa després d'apagar l'ordinador sense aturar el clúster. Normalment se soluciona sol en uns segons. Si no, des del contenidor `spark`:

```bash
hdfs dfsadmin -safemode leave
```

### Beeline diu `Connection refused`

HiveServer2 encara està arrencant. Espera un minut i torna-ho a provar. Pots seguir com arrenca amb `docker compose logs -f hiveserver2`.

### Mac amb Apple Silicon (M1/M2/M3/M4)

Funciona igual. Durant la construcció potser veuràs un avís sobre la plataforma `linux/amd64` de la imatge de Hadoop: és normal, i no afecta el funcionament.

### Res funciona i vull començar de zero

> [!CAUTION]
> Això esborra totes les dades de HDFS i totes les taules de Hive.

```bash
docker compose down -v
docker compose up -d --build
```

---

## 10. Referència ràpida

### Versions

| Programari | Versió |
|---|---|
| Apache Hadoop | 3.5.0 |
| Apache Spark | 4.3.0 (Scala 2.13, Python 3.10) |
| Apache Hive | 4.2.1 (motor Tez en mode local) |
| Java | 17 (Hadoop i Spark), 21 (Hive) |

### Ports

| Port | Servei |
|---|---|
| 9870 | HDFS NameNode (web) |
| 9864 / 9865 | DataNode 1 / 2 (web) |
| 8088 | YARN ResourceManager (web) |
| 8042 / 8043 | NodeManager 1 / 2 (web) |
| 10000 | HiveServer2 (JDBC) |
| 10002 | HiveServer2 (web) |
| 4040 | Aplicació Spark activa (web) |
| 18080 | Spark History Server (web) |

### Memòria

| Contenidor | En repòs | Límit |
|---|---|---|
| namenode | 210 MB | 640 MB |
| resourcemanager | 285 MB | 640 MB |
| datanode1, datanode2 | ≈ 500 MB cadascun | 2,25 GB cadascun (inclou els treballs) |
| metastore | 345 MB | 640 MB |
| hiveserver2 | 670 MB | 1,5 GB |
| spark | 200 MB | 1,5 GB |
| **Total** | **≈ 2,7 GB** | ≈ 4,7 GB executant un treball de Spark |

YARN disposa de **3 GB i 4 nuclis** en total (1,5 GB i 2 nuclis per NodeManager). Per defecte, una aplicació de Spark fa servir 2 executors de 512 MB.

### Estructura del projecte

```
DAMPJ10-BigData/
├── docker-compose.yml          Definició dels 7 contenidors, ports i memòria
├── Dockerfile                  Imatge Hadoop + Spark (+ client del metastore de Hive)
├── config/
│   ├── hadoop/                 core-site, hdfs-site, yarn-site, mapred-site
│   ├── hive/                   hive-site (compartit amb Spark), tez-site
│   └── spark/                  spark-defaults.conf
├── scripts/
│   ├── entrypoint.sh           Arrencada de cada servei
│   ├── prova.sh                Prova del clúster (macOS / Linux)
│   └── prova.ps1               Prova del clúster (Windows)
└── data/                       Carpeta compartida amb els contenidors (/data/shared)
    ├── vendes.csv
    └── exemple_spark.py
```

### Ordres més habituals

```bash
docker compose up -d                       # engegar
docker compose stop                        # aturar
docker compose ps                          # estat
docker compose logs -f <servei>            # registres
docker compose exec spark bash             # terminal amb hdfs, yarn i spark
docker compose exec hiveserver2 beeline -u jdbc:hive2://localhost:10000/   # Hive
```
