# 06 - Cas pratique n°1 : Stratégie, sauvegarde et restauration sous SQL Server Linux

> [!INFO] Contexte & Cahier des charges
> L'entreprise **EpsiShop** exploite la base `ERP_Epsi` (créée lors du [[04-TP1_Administration_SQLServer_Debian13|TP1]]) sur un serveur **Debian 13 / SQL Server 2025**.
> - **Engagement de service (SLA) :** disponibilité 99,5 % en heures ouvrées.
> - **RPO maximum :** **15 minutes** (perte maximale de données tolérée).
> - **RTO maximum :** **1 heure** (temps maximal d'indisponibilité toléré).
> - **Contraintes d'exploitation :** les sauvegardes doivent être compressées, vérifiées par somme de contrôle (`CHECKSUM`) et stockées hors des répertoires de données (`/var/opt/mssql/backup`).

> [!TIP] Pour ceux qui n'ont pas suivi
> Les modèles de commandes sont dans la fiche [[05-Strategie_Sauvegarde_et_PRA]]

---

## Partie A - Conception de la stratégie et du PRA (30 min)

Rédigez vos réponses dans votre note de groupe avant de passer aux manipulations :

1. **Stratégie de sauvegarde/restauration :**
   - Quel **modèle de récupération** (`SIMPLE`, `FULL` ou `BULK_LOGGED`) devez-vous choisir pour `ERP_Epsi` afin de respecter un RPO de 15 minutes ? Justifiez.
   - Quelle combinaison de sauvegardes (`FULL`, `DIFFERENTIAL`, `LOG`) permet de concilier RPO = 15 min et RTO = 1 h ?

2. **Procédure de sauvegarde (tableau à compléter) :**

| Donnée / Base | Type de sauvegarde | Fréquence | Rétention | Emplacement |
| :--- | :--- | :--- | :--- | :--- |
| `ERP_Epsi` | | | | |
| `ERP_Epsi` | | | | |
| `ERP_Epsi` | | | | |
| `master` & `msdb` | | | | |
| `/var/opt/mssql/mssql.conf` | | | | |

3. **Tests de capacité à récupérer et réutiliser les données :**
   - Expliquez comment vous validez techniquement qu'une sauvegarde est restaurable (vérification d'intégrité, restauration sur environnement de test, contrôle de cohérence logique et validation applicative).

---

## Partie B - Mise en œuvre sous SQL Server 2025 / Debian 13 (1 h 30)

### Étape 1 - Préparation de l'environnement et des données de test
1. Sur votre VM Debian 13, créez le répertoire `/var/opt/mssql/backup` et attribuez les droits au compte système `mssql`.
2. Passez la base `ERP_Epsi` en modèle de récupération **`FULL`**.
3. Vérifiez que la base `ERP_Epsi` contient bien les tables et données du schéma `metier` (si elle est vide, exécutez `init_ERP_Epsi.sql` depuis le TP1), puis insérez **2 nouveaux clients** de test dans `metier.Clients` (`Alice Martin` et `Bob Durand`).

---

### Étape 2 - Sauvegarde à froid vs sauvegarde à chaud

1. **Sauvegarde à froid (base arrêtée) :**
   - Arrêtez proprement le service `mssql-server`, copiez manuellement les fichiers `.mdf` et `.ldf` d'`ERP_Epsi` dans `/var/opt/mssql/backup/cold/`, puis redémarrez le service.
   - *Question :* Pourquoi cette méthode est-elle inadaptée en production avec un SLA strict ?

2. **Sauvegarde à chaud (base ouverte) + bases système :**
   - Réalisez une **sauvegarde complète (`FULL`)** d'`ERP_Epsi` vers `/var/opt/mssql/backup/ERP_Epsi_FULL.bak` en activant l'écrasement (`INIT`), la compression et le `CHECKSUM`.
   - Vérifiez immédiatement l'intégrité du fichier `.bak` généré sans le restaurer.
   - Réalisez également une sauvegarde complète des bases système **`master`** et **`msdb`** dans `/var/opt/mssql/backup/`.

---

### Étape 3 - Scénario de sinistre et récupération temporelle (`STOPAT`)

Vous allez simuler une **erreur humaine** (suppression accidentelle de toutes les lignes de commande dans `metier.LignesCommande`) et restaurer la base **à la seconde précédant l'erreur**.

1. Insérez un **3e client** dans `metier.Clients`, puis réalisez une **sauvegarde différentielle (`DIFF`)** vers `/var/opt/mssql/backup/ERP_Epsi_DIFF.bak`.
2. Insérez un **4e client**, puis affichez et **notez précieusement l'horodatage exact du serveur** (`SYSDATETIME()`).
3. Attendez ~5 secondes, puis **simulez l'incident** en exécutant un `DELETE` sur `metier.LignesCommande` **sans clause `WHERE`** (vérifiez que la table affiche désormais 0 ligne).
4. **Sauvegardez le *Tail-Log*** d'`ERP_Epsi` vers `/var/opt/mssql/backup/ERP_Epsi_TailLog.trn` en passant la base en état de restauration (`NORECOVERY`).
5. **Restaurez la chaîne complète** (`FULL` → `DIFF` → `TailLog`) en utilisant l'horodatage noté à l'étape 3.2 (`STOPAT`) pour récupérer toutes les lignes de `metier.LignesCommande` ainsi que vos **4 clients** ajoutés, puis remettez la base en ligne (`RECOVERY`).
6. Vérifiez que les 5 000 lignes de `metier.LignesCommande` et vos clients sont de retour, puis contrôlez l'intégrité logique/physique d'`ERP_Epsi` avec `DBCC CHECKDB`.

---

### Étape 4 - Restauration d'un *Filegroup* (équivalent *Tablespace*)

1. Ajoutez à `ERP_Epsi` un filegroup secondaire nommé **`FG_Archives`** contenant un fichier `.ndf` stocké dans `/var/opt/mssql/data_app/ERP_Epsi_Archives.ndf`.
2. Créez une table `metier.Archives_2025` placée explicitement sur **`FG_Archives`** et insérez-y une ligne de test.
3. Réalisez une **sauvegarde ciblée** uniquement sur le filegroup `FG_Archives` (`ERP_Epsi_FG_Archives.bak`), suivie d'une sauvegarde du journal de transactions (`ERP_Epsi_LOG_FG.trn`).
4. Restaurez uniquement le filegroup `FG_Archives` (en `NORECOVERY`), puis appliquez le journal de transactions (en `RECOVERY`) et vérifiez que les données de `metier.Archives_2025` sont accessibles.

---

### Étape 5 - Restauration sans archivage (`SIMPLE`) et inspection de `msdb`

1. **Test avec vs sans journal :** créez une petite base `Test_Simple` en modèle de récupération **`SIMPLE`**, réalisez une sauvegarde complète, insérez une ligne, puis tentez d'exécuter une sauvegarde du journal (`BACKUP LOG`).
   - Relevez le message d'erreur retourné par SQL Server et expliquez ce que cela implique sur les possibilités de restauration.
2. **Inspection d'une sauvegarde système :** affichez les métadonnées d'en-tête du fichier `msdb_FULL.bak` créé à l'étape 2, et recherchez quelles sont les conditions particulières pour restaurer `master` (mode mono-utilisateur) et `msdb` (arrêt de SQL Server Agent).

---

## Points clés à retenir (Synthèse du Cas pratique n°1)

> [!SUMMARY] Ce qu'il faut maîtriser à l'issue de ce cas pratique
> - **Chaîne de restauration SQL Server :** toujours partir de la dernière **`FULL`**, appliquer éventuellement la dernière **`DIFF`**, puis tous les **`LOG`** suivants dans l'ordre chronologique.
> - **`NORECOVERY` vs `RECOVERY` :** laisser la base en `WITH NORECOVERY` tant qu'il reste des sauvegardes (`DIFF` ou `LOG`) à appliquer ; n'utiliser `WITH RECOVERY` qu'à la toute dernière étape pour remettre la base en ligne.
> - **Sauvegarde du *Tail-Log* :** réflexe vital avant toute restauration après incident afin de ne perdre aucune transaction validée depuis le dernier `BACKUP LOG`.
> - **Récupération temporelle (`STOPAT`) :** permet d'annuler une erreur humaine (`DELETE`/`DROP`) à la seconde près, à condition d'être en modèle **`FULL`**.
> - **Filegroups & bases système :** les *filegroups* permettent d'isoler et de restaurer une partie des données ; `master` et `msdb` doivent impérativement faire partie du plan de sauvegarde.
