# 05 - Stratégie de sauvegarde/restauration et Plan de Reprise d'Activité (PRA)

---

## 1. Les 5 paramètres d'une procédure de sauvegarde

Définir une stratégie de sauvegarde consiste à répondre à 5 questions précises, dictées par les contraintes métier (**RPO** / **RTO**) :

| Paramètre | Ce qu'il faut définir | Exemple concret (SQL Server) |
| :--- | :--- | :--- |
| **1. Type de sauvegarde** | Complète (`FULL`), Différentielle (`DIFFERENTIAL`), Journal (`LOG`), à froid vs à chaud | `FULL` + `DIFFERENTIAL` + `LOG` (à chaud) |
| **2. Données à sauvegarder** | Bases applicatives, bases système, fichiers de configuration | `ERP_Epsi`, `master`, `msdb`, `/var/opt/mssql/mssql.conf` |
| **3. Fréquence** | Intervalle entre deux sauvegardes (dicté par le **RPO**) | `FULL` dimanche 02h, `DIFF` chaque nuit, `LOG` toutes les 15 min |
| **4. Durée de conservation** | Rétention à chaud (disque local/NAS) et à froid (archive/cloud) | 7 jours en local, 3 mois externalisés, 1 an pour clôtures |
| **5. Emplacement de stockage** | Support distinct des données (règle du **3-2-1**) | `/var/opt/mssql/backup` monté sur un disque/NAS dédié |

> [!TIP] La règle du 3-2-1
> Conserver **3** copies des données, sur **2** supports différents (ex. disque serveur + NAS), dont **1** copie hors site (cloud, datacenter distant ou bande) - idéalement immuable contre les ransomwares.

---

## 2. Sauvegarde à froid vs à chaud & Types de sauvegarde SQL Server

### 2.1 Sauvegarde à froid vs à chaud
- **Sauvegarde à froid (*Cold Backup*) :** le service `mssql-server` est arrêté (`systemctl stop mssql-server`), puis les fichiers `.mdf` et `.ldf` sont copiés au niveau OS. Simple et cohérente, mais impose une **coupure de service** incompatible avec un SLA élevé.
- **Sauvegarde à chaud (*Hot / Online Backup*) :** réalisée moteur démarré via `BACKUP DATABASE` / `BACKUP LOG`. Les utilisateurs continuent de travailler pendant la copie ; SQL Server garantit la cohérence transactionnelle grâce au journal.

### 2.2 Les 3 types de sauvegarde sous SQL Server
1. **Complète (`FULL`) :** copie toutes les pages de données allouées + la portion de journal nécessaire pour restaurer une base cohérente. Point de départ obligatoire de toute chaîne de restauration.
2. **Différentielle (`DIFFERENTIAL`) :** copie uniquement les pages modifiées depuis la **dernière `FULL`**. Accélère la restauration (on n'a besoin que de la dernière `FULL` + la dernière `DIFF`).
3. **Journal de transactions (`LOG`) :** copie les transactions validées depuis la dernière sauvegarde `LOG`. Permet la **restauration à la seconde près (*Point-in-Time Recovery*)** et évite que le fichier `.ldf` ne grossisse indéfiniment.

```mermaid
flowchart LR
    F["Dimanche 02h<br/>FULL"] --> L1["02h15..23h45<br/>LOG (toutes les 15 min)"]
    F --> D1["Lundi 02h<br/>DIFF"]
    D1 --> L2["02h15..23h45<br/>LOG (toutes les 15 min)"]
    D1 --> D2["Mardi 02h<br/>DIFF"]
    D2 --> S["Incident Mardi 14h32<br/>Restauration : FULL + DIFF Mardi + LOGs jusqu'à 14h31"]
```

---

## 3. Les Modèles de récupération (*Recovery Models*)

Le modèle de récupération d'une base conditionne ce qu'on peut sauvegarder et restaurer :

| Modèle | Comportement du journal (`.ldf`) | Sauvegarde `LOG` possible ? | Récupération temporelle (`STOPAT`) | Usage typique |
| :--- | :--- | :--- | :--- | :--- |
| **`SIMPLE`** | Tronqué automatiquement après chaque *checkpoint* | **Non** | **Non** (perte depuis la dernière `FULL`/`DIFF`) | Développement, tests, bases non critiques |
| **`FULL`** | Conservé jusqu'au prochain `BACKUP LOG` | **Oui** | **Oui** (à la seconde près) | **Production critique** (ERP, finance, e-commerce) |
| **`BULK_LOGGED`** | Journalisation minimale des opérations en masse (`BULK INSERT`) | **Oui** (avec restrictions sur `STOPAT`) | Partielle | Fenêtres d'imports massifs planifiés |

> [!WARNING] Piège classique en mode `FULL`
> Si une base est en mode `FULL` mais qu'aucun `BACKUP LOG` n'est jamais exécuté, le fichier `.ldf` grossit sans limite jusqu'à saturer le disque et bloquer la base (erreur `9002`).

---

## 4. Le Plan de Reprise d'Activité (PRA)

### 4.1 Définition et objectifs
- **PCA (*Plan de Continuité d'Activité*) :** maintenir le service sans interruption (ou bascule quasi instantanée via cluster / Always On).
- **PRA (*Plan de Reprise d'Activité*) :** ensemble des procédures techniques et organisationnelles permettant de **reconstruire et redémarrer** le SI après un sinistre majeur (panne disque, erreur humaine, cyberattaque) dans le respect du **RPO** et du **RTO**.

> [!INFO] Définitions : RPO et RTO
> - **RPO (*Recovery Point Objective* - Perte de données admissible) :** durée maximale de données que l'entreprise accepte de perdre en cas de sinistre (ex. un RPO de **15 min** impose au minimum une sauvegarde `LOG` toutes les 15 minutes). C'est le « retour en arrière » maximal toléré.
> - **RTO (*Recovery Time Objective* - Durée maximale d'interruption) :** temps maximal toléré entre l'incident et la remise en service complète de la base pour les utilisateurs (ex. un RTO de **1 h** impose d'avoir des sauvegardes `FULL` + `DIFF` rapides à restaurer et une procédure prête).

### 4.2 Tester ses sauvegardes : une obligation
> [!IMPORTANT] Une sauvegarde non testée n'est pas une sauvegarde
> Un fichier `.bak` présent sur disque ne garantit pas qu'il soit exploitable.

Deux niveaux de vérification complémentaires :
1. **Vérification d'intégrité (`RESTORE VERIFYONLY`) :** contrôle que le fichier `.bak` est lisible et complet (sans restaurer les données).
2. **Test de restauration réel :** restaurer périodiquement la base sur une VM de test, exécuter `DBCC CHECKDB` et vérifier l'accès applicatif tout en chronométrant le temps réel par rapport au **RTO**.

---

## 5. Les *Filegroups* SQL Server (équivalent des *Tablespaces* Oracle / PostgreSQL / Db2)

Un **Filegroup** est un regroupement logique d'un ou plusieurs fichiers de données physiques (`.mdf` ou `.ndf`) au sein d'une même base SQL Server. Toute base possède au minimum un filegroup par défaut nommé **`PRIMARY`** (qui contient le `.mdf` et les tables système), auquel on peut ajouter des **filegroups secondaires** (contenant des fichiers `.ndf`).

### À quoi servent les *Filegroups* ?
1. **Performance et placement stockage  :** placer les tables très sollicitées ou les index sur un disque rapide (**NVMe/SSD**) et les archives froides sur un disque capacitaire (**HDD**), ou répartir les écritures sur plusieurs disques en parallèle.
2. **Sauvegarde et restauration ciblées (PRA rapide) :** sur une très grosse base, on peut sauvegarder et restaurer **uniquement** le filegroup critique sans attendre la restauration des archives, réduisant fortement le **RTO**.
3. **Isolation en lecture seule (`READ_ONLY`) :** passer un filegroup d'archives en lecture seule évite de le sauvegarder à chaque cycle quotidien et empêche toute modification accidentelle.
4. **Extensibilité :** ajouter facilement un nouveau fichier `.ndf` sur un autre point de montage Linux lorsqu'un disque arrive à saturation.

---

## 6. Modèles de commandes SQL Server (Mémo syntaxique)

### Changer le modèle de récupération
```sql
ALTER DATABASE <NomBase> SET RECOVERY FULL; -- ou SIMPLE / BULK_LOGGED
```

### Sauvegardes (`BACKUP`)
```sql
-- 1. Sauvegarde complète (FULL) compressée avec somme de contrôle
BACKUP DATABASE <NomBase>
TO DISK = N'<Chemin/Fichier_FULL.bak>'
WITH INIT, COMPRESSION, CHECKSUM, STATS = 25;

-- 2. Sauvegarde différentielle (DIFFERENTIAL)
BACKUP DATABASE <NomBase>
TO DISK = N'<Chemin/Fichier_DIFF.bak>'
WITH DIFFERENTIAL, INIT, COMPRESSION, CHECKSUM;

-- 3. Sauvegarde du journal de transactions (LOG)
BACKUP LOG <NomBase>
TO DISK = N'<Chemin/Fichier_LOG.trn>'
WITH INIT, COMPRESSION, CHECKSUM;

-- 4. Sauvegarde du Tail-Log (juste avant une restauration après incident)
BACKUP LOG <NomBase>
TO DISK = N'<Chemin/Fichier_TailLog.trn>'
WITH NORECOVERY, INIT, COMPRESSION, CHECKSUM;

-- 5. Sauvegarde d'un Filegroup spécifique (équivalent Tablespace)
BACKUP DATABASE <NomBase>
FILEGROUP = N'<NomFilegroup>'
TO DISK = N'<Chemin/Fichier_FG.bak>'
WITH INIT, COMPRESSION, CHECKSUM;
```

### Vérifications et inspection
```sql
-- Vérifier l'intégrité d'un fichier de sauvegarde
RESTORE VERIFYONLY FROM DISK = N'<Chemin/Fichier.bak>' WITH CHECKSUM;

-- Lire les métadonnées (en-tête) d'un fichier de sauvegarde
RESTORE HEADERONLY FROM DISK = N'<Chemin/Fichier.bak>';

-- Contrôler l'intégrité logique et physique d'une base restaurée
DBCC CHECKDB ('<NomBase>') WITH NO_INFOMSGS;
```

### Restaurations (`RESTORE`)
```sql
-- Étape 1 : Restaurer la FULL en laissant la base en attente (NORECOVERY)
RESTORE DATABASE <NomBase>
FROM DISK = N'<Chemin/Fichier_FULL.bak>'
WITH NORECOVERY, REPLACE;

-- Étape 2 (optionnelle) : Restaurer la dernière DIFF en attente
RESTORE DATABASE <NomBase>
FROM DISK = N'<Chemin/Fichier_DIFF.bak>'
WITH NORECOVERY;

-- Étape 3 : Restaurer le LOG final (à l'instant T avec STOPAT) et remettre en ligne (RECOVERY)
RESTORE LOG <NomBase>
FROM DISK = N'<Chemin/Fichier_LOG.trn>'
WITH RECOVERY, STOPAT = 'AAAA-MM-JJ HH:MM:SS';

-- Variante : Restaurer un Filegroup spécifique (NORECOVERY) puis appliquer le LOG (RECOVERY)
RESTORE DATABASE <NomBase>
FILEGROUP = N'<NomFilegroup>'
FROM DISK = N'<Chemin/Fichier_FG.bak>'
WITH NORECOVERY, REPLACE;
```

### Gestion des *Filegroups* (création d'un groupe de fichiers secondaire)
```sql
ALTER DATABASE <NomBase> ADD FILEGROUP <NomFilegroup>;
ALTER DATABASE <NomBase> ADD FILE (
    NAME = N'<NomLogiqueFichier>',
    FILENAME = N'<Chemin/Fichier.ndf>',
    SIZE = 16MB,
    FILEGROWTH = 16MB
) TO FILEGROUP <NomFilegroup>;
```

---

## Points clés à retenir

> [!SUMMARY] Synthèse Partie 3
> - Une procédure de sauvegarde précise **5 éléments** : type, périmètre, fréquence, rétention et stockage (règle **3-2-1**).
> - Le **RPO** fixe la fréquence des sauvegardes (`LOG` toutes les 15 min) ; le **RTO** fixe la rapidité de restauration (`FULL` + `DIFF` + `LOG`).
> - En production, le modèle **`FULL`** est requis pour le *Point-in-Time Recovery* (`STOPAT`), ce qui impose d'exécuter régulièrement des `BACKUP LOG`.
> - Un **PRA** n'est validé que lorsque les tests de restauration réels prouvent le respect du RPO et du RTO.

