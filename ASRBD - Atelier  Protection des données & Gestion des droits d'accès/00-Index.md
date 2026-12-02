# ASRBD - Atelier : Protection des données & Gestion des droits d'accès (`BDOE634`)

> [!INFO] Présentation du module
> - **Code :** `BDOE634` — **Volume :** 8 h (2 séances de 4 h)
> - **Certification :** ASRBD / RNCP 41996 — Bloc `BC01` (*Administrer le Système d'Information*)
> - **Environnement de TP :** **SQL Server 2025 sous Debian 13** (VMs Proxmox du module `BDOE633`)
> - **Base de données fil rouge :** `ERP_Epsi` (étendue avec le script `init_Secu_ERP_Epsi.sql`)
> - **Outils clients :** **VS Code + extension MSSQL** (`ms-mssql.mssql`), `sqlcmd` ou DBeaver (les captures SSMS dans les supports sont fournies à titre indicatif ; toutes les manipulations se font en **T-SQL**).

## Compétences visées
- **`ASRBD1.7`** : Administrer les bases de données avec méthode (instances, paramètres système, schémas, droits d'accès, stockages) et appliquer les bonnes pratiques d'exploitation pour assurer la disponibilité, l'intégrité et la confidentialité des données.
- **`ASRBD1.8`** : Analyser l'activité et les performances des bases de données à partir des rapports et journaux collectés.
- **`ASRBD1.9`** : Sécuriser et optimiser l'emplacement et la protection des fichiers de stockage (données, journaux, clés, audits).

> [!TIP] Connexion depuis VS Code (extension MSSQL)
> Lors de l'ajout de la connexion vers votre VM Debian 13 (`<IP_VM>,1433`), pensez à activer l'option **Trust Server Certificate** (`True`) si vous utilisez un certificat auto-signé sous Linux. En ligne de commande sur la VM, ajoutez le drapeau `-C` avec `sqlcmd` (`sqlcmd -S localhost -U sa -C`).

---

## Sommaire du cours

### Scripts & prérequis environnement
- [init_Secu_ERP_Epsi.sql](init_Secu_ERP_Epsi.sql) — Extension de la base `ERP_Epsi` (schémas `rh` et `audit_secu`, données personnelles et sensibles pour les ateliers)
- [atelier_TDE_Linux.sql](atelier_TDE_Linux.sql) — Mémo de référence pour la chaîne complète TDE sous Linux

### Séance 1 (4 h) — Gouvernance, RBAC & Isolation des accès
1. [[01-Gouvernance_RGPD_NIS2_DIC|01 - Cadre légal, Gouvernance (RGPD, CNIL, LPM, NIS 2) et triptyque DIC]]
2. [[02-Instance_Logins_et_Roles_Serveur|02 - Sécurité au niveau de l'Instance : Logins et Rôles Serveur]]
3. [[03-Base_Utilisateurs_et_Roles_BDD|03 - Sécurité au niveau de la Base : Utilisateurs et Rôles BDD]]
4. [[04-Schemas_et_Permissions|04 - Schémas, Permissions (DCL) et Chaînage de propriété]]
5. [[05-TP1_RBAC_et_Isolation_ERP_Epsi|05 - TP1 : Mise en place du RBAC et isolation des données sur ERP_Epsi]]

### Séance 2 (4 h) — Protection avancée, Audit, Hardening & Cas Pratique
6. [[06-Chiffrement_DDM_et_RLS|06 - Chiffrement (TLS, TDE, Always Encrypted), Masquage (DDM) et RLS]]
7. [[07-Audit_Monitoring_et_Triggers_DDL|07 - Monitoring (DMVs), SQL Server Audit et Triggers DDL]]
8. [[08-Hardening_et_Communications_Securisees|08 - Hardening SQL/Linux et Communications sécurisées (TLS, SSH, PAM/Kerberos)]]
9. [[09-Cas_Pratique_PSSI_EpsiShop|09 - Cas Pratique (Évaluation formative) : Application de la PSSI EpsiShop]]

---

## Références croisées : Équivalences Oracle / SQL Server

Le syllabus officiel prenant Oracle comme SGBD de référence, chaque fiche technique est reliée à son comparatif dans le dossier `Comparaison_Oracle/` :
- [[S1_Oracle_Vs_SQLServer|Logins & Instance]] · [[S2_Oracle_Vs_SQLServer|Utilisateurs & Rôles BDD]] · [[S3_Oracle_Vs_SQLServer|Schémas & Permissions]] · [[S4_Oracle_Vs_SQLServer|Monitoring & Audit]]
- [[S5_Oracle_Vs_SQLServer|Chiffrement & Masquage]] · [[S6_Oracle_Vs_SQLServer|Triggers DDL]] · [[S7_Oracle_Vs_SQLServer|Row-Level Security]] · [[S8_Oracle_Vs_SQLServer|Hardening & Réseau]]
