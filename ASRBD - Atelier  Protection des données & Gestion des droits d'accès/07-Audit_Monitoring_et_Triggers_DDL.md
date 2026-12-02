> [!ABSTRACT] **Comparaisons Oracle** : [[S4_Oracle_Vs_SQLServer|Monitoring & Audit]] · [[S6_Oracle_Vs_SQLServer|Triggers DDL]]

# 07 — Monitoring (DMVs), SQL Server Audit et Triggers DDL

La sécurité n'est efficace que si elle est **observable** (savoir qui s'est connecté, qui a consulté une table sensible, qui a tenté de modifier un schéma) et **activement défendue**.

---

## 1. Monitoring en temps réel via les DMVs (T-SQL)

SQL Server expose son état interne via des **Vues de Gestion Dynamique (DMVs)** commençant par `sys.dm_`. Sous VS Code ou `sqlcmd`, ce sont vos outils principaux de diagnostic (le Moniteur d'Activité de SSMS n'est qu'une interface graphique par-dessus ces vues).

### DMVs essentielles pour la sécurité et l'exploitation
| DMV | Rôle |
| :--- | :--- |
| `sys.dm_exec_sessions` | Liste toutes les sessions ouvertes (login, hôte, programme, CPU). |
| `sys.dm_exec_connections` | Détails réseau des connexions (IP client, chiffrement TLS `encrypt_option`). |
| `sys.dm_exec_requests` | Requêtes en cours d'exécution, attentes et sessions bloquantes. |
| `sys.dm_tran_locks` | Verrous actifs sur les tables/lignes. |
| `sys.dm_os_wait_stats` | Statistiques cumulées sur les temps d'attente du serveur. |

```sql
-- Voir les sessions utilisateurs actives avec leur IP et l'état du chiffrement TLS
SELECT
    s.session_id,
    s.login_name,
    s.host_name,
    s.program_name,
    c.client_net_address,
    c.encrypt_option,
    s.status,
    s.cpu_time
FROM sys.dm_exec_sessions AS s
LEFT JOIN sys.dm_exec_connections AS c ON s.session_id = c.session_id
WHERE s.is_user_process = 1
ORDER BY s.cpu_time DESC;
GO
```

---

## 2. Alertes et Opérateurs (SQL Server Agent en T-SQL)

L'**Agent SQL Server** (activable sous Linux via `mssql-conf set sqlagent.enabled true`) permet de réagir automatiquement aux erreurs critiques (sévérité 19 à 25, erreurs disque 823/824/825) :

```sql
USE msdb;
GO

-- 1. Créer un opérateur (destinataire des notifications)
EXEC msdb.dbo.sp_add_operator
    @name = N'Equipe_DBA',
    @enabled = 1,
    @email_address = N'dba@entreprise.local';
GO

-- 2. Créer une alerte sur les erreurs critiques de sévérité 19
EXEC msdb.dbo.sp_add_alert
    @name = N'Alerte_Severite_19',
    @severity = 19,
    @enabled = 1;
GO

-- 3. Lier l'alerte à l'opérateur
EXEC msdb.dbo.sp_add_notification
    @alert_name = N'Alerte_Severite_19',
    @operator_name = N'Equipe_DBA',
    @notification_method = 1; -- Email
GO
```

> [!TIP] Bonne pratique
> Configurez systématiquement des alertes sur les niveaux de sévérité **17 à 25** ainsi que sur les erreurs I/O **823, 824 et 825** pour détecter une corruption disque avant qu'elle ne devienne fatale.

---

## 3. SQL Server Audit : traçabilité RGPD / NIS 2

**SQL Server Audit** enregistre de façon fiable et performante *qui a fait quoi, quand et depuis quelle machine*. Il se compose de trois objets :
1. **Server Audit** : définit la destination (fichiers `.sqlaudit` sur disque, rotation, taille max).
2. **Server Audit Specification** : choisit les événements au niveau **instance** (ex. `FAILED_LOGIN_GROUP`, `SERVER_ROLE_MEMBER_CHANGE_GROUP`).
3. **Database Audit Specification** : choisit les actions au niveau **base de données** (ex. `SELECT` sur un schéma sensible).

### Prérequis Linux : créer le dossier des logs d'audit
```bash
sudo mkdir -p /var/opt/mssql/audit
sudo chown mssql:mssql /var/opt/mssql/audit
sudo chmod 750 /var/opt/mssql/audit
```

### Mise en œuvre en T-SQL (exemple générique)
```sql
USE master;
GO

-- 1. Créer et activer le Server Audit vers un dossier Linux
CREATE SERVER AUDIT [Audit_Securite_Demo]
TO FILE (
    FILEPATH = '/var/opt/mssql/audit/',
    MAXSIZE = 50 MB,
    MAX_ROLLOVER_FILES = 10
)
WITH (ON_FAILURE = CONTINUE);
GO
ALTER SERVER AUDIT [Audit_Securite_Demo] WITH (STATE = ON);
GO

-- 2. Tracer les échecs de connexion au niveau de l'instance
CREATE SERVER AUDIT SPECIFICATION [Spec_Echecs_Connexion]
FOR SERVER AUDIT [Audit_Securite_Demo]
ADD (FAILED_LOGIN_GROUP)
WITH (STATE = ON);
GO

-- 3. Tracer tous les SELECT sur le schéma Compta dans MaBaseTest
USE MaBaseTest;
GO
CREATE DATABASE AUDIT SPECIFICATION [Spec_Audit_Compta]
FOR SERVER AUDIT [Audit_Securite_Demo]
ADD (SELECT ON SCHEMA::[Compta] BY [public])
WITH (STATE = ON);
GO
```

### Lire les fichiers d'audit en T-SQL (`sys.fn_get_audit_file`)
```sql
SELECT TOP 50
    event_time,
    action_id,
    succeeded,
    server_principal_name,
    database_name,
    object_name,
    statement
FROM sys.fn_get_audit_file('/var/opt/mssql/audit/*.sqlaudit', DEFAULT, DEFAULT)
ORDER BY event_time DESC;
GO
```

> [!WARNING] Maîtrise du volume
> N'auditez jamais *toutes* les requêtes `SELECT` sur toute une base très sollicitée : ciblez uniquement les **schémas/tables sensibles** et les événements d'administration/sécurité pour préserver les performances et l'espace disque.

---

## 4. Triggers DDL : protéger et journaliser la structure

Contrairement aux triggers **DML** (`INSERT`, `UPDATE`, `DELETE` sur les données), les triggers **DDL** réagissent aux modifications de **structure** (`CREATE`, `ALTER`, `DROP`) au niveau d'une base (`ON DATABASE`) ou de tout le serveur (`ON ALL SERVER`).

### A. Empêcher la suppression accidentelle de tables
```sql
USE MaBaseTest;
GO

CREATE TRIGGER [tr_BloquerDropTable]
ON DATABASE
FOR DROP_TABLE
AS
BEGIN
    PRINT N'Action interdite par la PSSI : la suppression de tables est bloquée sur cette base.';
    ROLLBACK;
END;
GO
```

### B. Journaliser les changements de structure avec `EVENTDATA()`
La fonction `EVENTDATA()` retourne un document **XML** contenant tous les détails de l'événement DDL (`EventType`, `LoginName`, `UserName`, `ObjectName`, `TSQLCommand`).

```sql
USE MaBaseTest;
GO

CREATE TRIGGER [tr_JournaliserDDL]
ON DATABASE
FOR CREATE_TABLE, ALTER_TABLE
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @evt XML = EVENTDATA();

    INSERT INTO dbo.MonJournalDDL (DateEvenement, TypeEvenement, LoginName, UserName, NomObjet, CommandeTSQL)
    VALUES (
        SYSDATETIME(),
        @evt.value('(/EVENT_INSTANCE/EventType)[1]', 'NVARCHAR(100)'),
        @evt.value('(/EVENT_INSTANCE/LoginName)[1]', 'NVARCHAR(128)'),
        @evt.value('(/EVENT_INSTANCE/UserName)[1]', 'NVARCHAR(128)'),
        @evt.value('(/EVENT_INSTANCE/ObjectName)[1]', 'NVARCHAR(256)'),
        @evt.value('(/EVENT_INSTANCE/TSQLCommand/CommandText)[1]', 'NVARCHAR(MAX)')
    );
END;
GO
```

> [!TIP] Désactiver temporairement un trigger DDL lors d'une mise en production légitime
> ```sql
> DISABLE TRIGGER [tr_BloquerDropTable] ON DATABASE;
> -- Effectuer la maintenance validée...
> ENABLE TRIGGER [tr_BloquerDropTable] ON DATABASE;
> ```
