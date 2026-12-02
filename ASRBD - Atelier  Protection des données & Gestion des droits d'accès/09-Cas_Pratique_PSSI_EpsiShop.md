# 09 — Cas Pratique (Évaluation formative) : Application de la PSSI EpsiShop

> [!IMPORTANT] Cadre de l'évaluation formative (Séance 2 — ~2 h)
> - **Compétences évaluées :** `ASRBD1.7`, `ASRBD1.8`, `ASRBD1.9` (RNCP 41996 / BC01)
> - **Environnement :** votre VM **Debian 13 + SQL Server 2025**, base **`ERP_Epsi`** (avec les schémas, logins et rôles créés lors du [[05-TP1_RBAC_et_Isolation_ERP_Epsi|TP1]]).
> - **Consigne pédagogique :** aucune commande T-SQL n'est donnée prête à copier-coller ici. Appuyez-vous sur les fiches [[06-Chiffrement_DDM_et_RLS|06]], [[07-Audit_Monitoring_et_Triggers_DDL|07]] et [[08-Hardening_et_Communications_Securisees|08]] pour **adapter vos scripts** à `ERP_Epsi`.

---

## Contexte organisationnel & PSSI EpsiShop

Suite à un audit préalable à sa mise en conformité **RGPD** et **NIS 2**, la direction d'EpsiShop a validé sa nouvelle **Politique de Sécurité du Système d'Information (PSSI)** pour la base `ERP_Epsi`.

Lors du TP1, vous avez déjà cloisonné les accès par schémas et rôles (`Role_RH`, `Role_Commercial`, `Role_Support`, `Role_Auditeur`). Vous devez maintenant déployer les **6 exigences de protection avancée** ci-dessous (plus 1 étape **Bonus** réseau/Linux).

---

## Exigence 1 — Masquage dynamique des données sensibles (DDM)

Pour limiter l'exposition accidentelle des données personnelles lors des consultations quotidiennes :
1. Sur la table `metier.Clients`, appliquez un masquage dynamique :
   - Sur `Email` : afficher uniquement la première lettre et le domaine ;
   - Sur `Telephone` : masquer le numéro en ne laissant visibles que les **2 premiers** et les **2 derniers** caractères (ex. `06-XX-XX-XX-44`).
2. Sur la table `rh.Employes`, appliquez un masquage dynamique :
   - Sur `IBAN` : ne laisser visibles que les **4 premiers** et les **4 derniers** caractères ;
   - Sur `NumSecu` : masquer la totalité de la valeur par défaut ;
   - Sur `SalaireBrut` : masquer la valeur par défaut.
3. Accordez la permission `UNMASK` de façon **granulaire** uniquement au rôle `Role_RH` sur le schéma `rh` (et uniquement à ce schéma).
4. **Preuve attendue** : exécutez une requête `SELECT TOP 5` via `EXECUTE AS USER` en tant que `User_Support` (sur `metier.Clients`), `User_Auditeur` (sur `rh.Employes`) et `User_RH` (sur `rh.Employes`) pour prouver que les masques s'appliquent et que `User_RH` voit bien les données RH en clair.

---

## Exigence 2 — Isolation par agence (Row-Level Security)

EpsiShop compte 5 agences (`Paris`, `Lyon`, `Nantes`, `Bordeaux`, `Lille`). Un commercial d'une agence ne doit consulter que les clients de **son agence**.

1. Créez un schéma dédié `secu_rls` (appartenant à `dbo`).
2. Créez une fonction de prédicat `secu_rls.fn_FiltreAgence` qui compare la colonne `Agence` avec la valeur stockée dans `SESSION_CONTEXT(N'Agence')`, tout en laissant un accès complet à `db_owner` et au rôle `Role_Auditeur`.
3. Créez et activez une `SECURITY POLICY` appliquant ce filtre (`FILTER PREDICATE`) sur la table `metier.Clients`.
4. **Preuve attendue** : via `EXECUTE AS USER = 'User_Commercial'`, montrez que :
   - Sans contexte défini, `SELECT COUNT(*) FROM metier.Clients` renvoie `0` ;
   - Avec `SESSION_CONTEXT(N'Agence') = N'Nantes'`, seuls les clients de Nantes apparaissent ;
   - En tant que `User_Auditeur`, tous les clients restent visibles.

---

## Exigence 3 — Chiffrement au repos (TDE) et sauvegarde des clés

La PSSI impose que les fichiers `.mdf`, `.ldf` et sauvegardes `.bak` d'`ERP_Epsi` soient chiffrés sur disque en **AES-256**.

1. Préparez un répertoire Linux sécurisé `/var/opt/mssql/keys` appartenant à `mssql:mssql` avec des droits stricts (`700`).
2. Dans `master`, créez la *Database Master Key* (si absente) et un certificat serveur nommé `Cert_TDE_EpsiShop`.
3. **Sauvegardez impérativement** ce certificat et sa clé privée dans `/var/opt/mssql/keys/` (fichiers `.cer` et `.pvk` protégés par mot de passe).
4. Dans `ERP_Epsi`, créez la *Database Encryption Key* (`AES_256`) protégée par `Cert_TDE_EpsiShop` et activez le chiffrement (`SET ENCRYPTION ON`).
5. **Preuve attendue** : exécutez la requête de contrôle sur `sys.dm_database_encryption_keys` prouvant que `ERP_Epsi` atteint l'état `3` (`100 %`), et listez `/var/opt/mssql/keys/` côté Linux.

---

## Exigence 4 — Traçabilité et Audit (SQL Server Audit)

Pour répondre à l'obligation de traçabilité RGPD / NIS 2 :
1. Préparez le répertoire `/var/opt/mssql/audit` sur Debian 13 (propriétaire `mssql:mssql`, droits `750`).
2. Créez et activez un `SERVER AUDIT` nommé `Audit_EpsiShop` écrivant dans `/var/opt/mssql/audit/`.
3. Créez et activez une `SERVER AUDIT SPECIFICATION` traçant tous les échecs de connexion (`FAILED_LOGIN_GROUP`).
4. Créez et activez une `DATABASE AUDIT SPECIFICATION` dans `ERP_Epsi` traçant tous les `SELECT` sur le schéma `rh` par `public`.
5. **Preuve attendue** : générez volontairement une lecture sur `rh.Employes` (et un échec de connexion si possible), puis affichez les entrées capturées via `sys.fn_get_audit_file`.

---

## Exigence 5 — Protection de la structure (Triggers DDL)

1. Créez un trigger DDL `tr_ProtegerDropTable` sur `ERP_Epsi` qui **bloque et annule (`ROLLBACK`)** toute tentative de `DROP_TABLE` avec un message explicite.
2. Créez un second trigger DDL `tr_JournaliserModifsSchema` qui enregistre automatiquement chaque `CREATE_TABLE` et `ALTER_TABLE` dans la table `audit_secu.JournalDDL` en utilisant `EVENTDATA()`.
3. **Preuve attendue** :
   - Créez une table temporaire de test `dbo.Test_DDL_Epsi (Id INT)` ;
   - Tentez de la supprimer (`DROP TABLE dbo.Test_DDL_Epsi`) et vérifiez que le trigger bloque l'opération ;
   - Consultez `audit_secu.JournalDDL` pour prouver que la création a bien été journalisée.

---

## Exigence 6 — Contrôle de Hardening (Audit de configuration)

Rédigez un bloc de vérification commenté dans votre script qui :
1. Contrôle l'état des options de surface d'attaque (`xp_cmdshell`, `clr enabled`, `Ole Automation Procedures`, `Ad Hoc Distributed Queries`) via `sys.configurations` et vérifie qu'elles sont toutes à `0`.
2. Vérifie que `guest` n'a pas le droit `CONNECT` sur `ERP_Epsi`.
3. Indique en commentaire SQL **2 mesures complémentaires** à appliquer en production concernant le compte `sa` et le pare-feu Linux (`ufw`).

---

## Bonus — Chiffrement en transit (TLS sous Debian 13)

Si vous avez terminé les 6 exigences :
1. Générez un certificat TLS auto-signé avec OpenSSL dans `/var/opt/mssql/tls/` (permissions strictes pour `mssql`).
2. Configurez `mssql-conf` pour activer `network.forceencryption = 1` et redémarrez `mssql-server`.
3. Prouvez que votre session est chiffrée (`encrypt_option = TRUE`) via `sys.dm_exec_connections`.

---

## Livrable attendu & critères d'évaluation

> [!NOTE] Rendu (en fin de Séance 2)
> Déposez un **fichier `.sql` unique, structuré et commenté** (`Nom1_Nom2_PSSI_EpsiShop.sql`) contenant l'ensemble de vos scripts (Exigences 1 à 6 + commandes de test), accompagné d'un court compte-rendu (Markdown ou captures) montrant les sorties de vérification (DDM, RLS, TDE état 3, `fn_get_audit_file`, `JournalDDL`, Hardening, et Bonus TLS si réalisé).

| Critère évalué | Points |
| :--- | :---: |
| **Exigence 1 — DDM & `UNMASK` granulaire** (masques conformes + preuves `EXECUTE AS`) | 3 pts |
| **Exigence 2 — RLS par agence** (prédicat + politique + tests `SESSION_CONTEXT`) | 4 pts |
| **Exigence 3 — TDE complet + sauvegarde clés Linux** (AES-256 + backup `.cer`/`.pvk` + état 3) | 4 pts |
| **Exigence 4 — SQL Server Audit** (serveur + base + lecture `sys.fn_get_audit_file`) | 3 pts |
| **Exigence 5 — Triggers DDL** (blocage `DROP_TABLE` + journalisation `EVENTDATA()`) | 3 pts |
| **Exigence 6 — Contrôle Hardening & qualité du script** (clarté, commentaires, idempotence) | 3 pts |
| **Bonus — TLS forcé sous Debian 13** (`mssql-conf` + preuve `encrypt_option = TRUE`) | +2 pts |
