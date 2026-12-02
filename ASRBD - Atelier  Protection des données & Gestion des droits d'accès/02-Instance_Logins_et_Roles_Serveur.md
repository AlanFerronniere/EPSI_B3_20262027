> [!ABSTRACT] **Comparaison Oracle** : [[S1_Oracle_Vs_SQLServer]]

# 02 — Sécurité au niveau de l'Instance (Logins & Rôles Serveur)

La sécurité dans SQL Server est **hiérarchique** :
1. **Niveau Instance (Serveur)** : un **Login** (ou connexion) autorise à franchir la porte du serveur SQL.
2. **Niveau Base de données** : un **User** (utilisateur) donne accès à une base précise (vu en [[03-Base_Utilisateurs_et_Roles_BDD|03]]).
3. **Niveau Schéma / Objet** : les **Permissions** définissent ce que l'utilisateur peut lire, modifier ou exécuter (vu en [[04-Schemas_et_Permissions|04]]).

> [!NOTE] Outils de travail
> Toutes les opérations ci-dessous sont présentées en **T-SQL** (exécutables directement depuis **VS Code + extension MSSQL**, `sqlcmd` ou DBeaver). Les captures **SSMS** sont conservées à titre indicatif.

---

## 1. Les modes d'authentification

SQL Server propose deux modes d'authentification au niveau de l'instance :

1. **Authentification Windows / Active Directory (Kerberos)** :
   - SQL Server délègue la vérification d'identité à l'annuaire Active Directory (SSO).
   - Si le compte AD d'un collaborateur est désactivé à son départ, son accès SQL est immédiatement coupé.
   - **Sous Linux (Debian/RHEL)** : possible via jonction au domaine AD (**SSSD / Kerberos / `adutil`** et keytab pour le service `mssql`).
2. **Mode Mixte (SQL Server + Windows/AD)** :
   - Autorise les **Logins SQL** (identifiant + mot de passe stockés dans la base système `master`).
   - C'est le mode utilisé par défaut sur une instance **SQL Server sous Linux** autonome (comme nos VMs Debian 13).
   - *Risque* : mots de passe gérés localement ; il est impératif d'activer les politiques de complexité (`CHECK_POLICY = ON`).

---

## 2. Gestion des Logins en T-SQL

### Créer un Login SQL sécurisé
```sql
-- Création d'un login SQL Server avec politique de mot de passe active
CREATE LOGIN [AssistantDBA]
WITH
    PASSWORD = N'MotDePasseTresFort!2026',
    CHECK_POLICY = ON,         -- Impose les règles de complexité
    CHECK_EXPIRATION = OFF,    -- À passer à ON si rotation périodique exigée
    DEFAULT_DATABASE = [master];
GO
```

### Modifier, désactiver ou supprimer un Login
```sql
-- Changer le mot de passe d'un login
ALTER LOGIN [AssistantDBA]
WITH PASSWORD = N'NouveauMotDePasseFort!2026';
GO

-- Désactiver temporairement un compte (préférable à DROP lors d'un départ/incident)
ALTER LOGIN [AssistantDBA] DISABLE;
GO

-- Réactiver le compte
ALTER LOGIN [AssistantDBA] ENABLE;
GO

-- Supprimer définitivement un login
DROP LOGIN [AssistantDBA];
GO
```

### Lister les Logins existants sur l'instance
```sql
SELECT
    name,
    type_desc,
    is_disabled,
    create_date,
    default_database_name
FROM sys.server_principals
WHERE type IN ('S', 'U', 'G') -- SQL Login, Windows User, Windows Group
ORDER BY name;
GO
```

#### À titre indicatif : création d'un login dans SSMS
![[Pasted image 20260415163109.png]]
![[Pasted image 20260415163125.png]]

### Cas particulier : le compte `sa`
Le compte `sa` (*System Administrator*) est le super-administrateur SQL intégré.
> [!DANGER] Bonne pratique PSSI
> En production, ne jamais utiliser `sa` pour les applications. Créez un compte d'administration nominatif (ou un groupe AD) membre de `sysadmin`, puis **désactivez** (ou renommez) le compte `sa` :
> ```sql
> -- Toujours tester son autre compte sysadmin AVANT de désactiver sa !
> ALTER LOGIN [sa] DISABLE;
> ```

---

## 3. Rôles fixes au niveau du Serveur (*Fixed Server Roles*)

Les rôles serveur regroupent des privilèges d'administration d'instance :

| Rôle serveur | Privilèges principaux |
| :--- | :--- |
| **`sysadmin`** | Tous les droits sur l'instance et toutes les bases. Outrepasse les `DENY`. |
| **`securityadmin`** | Gère les logins, leurs propriétés et peut accorder/révoquer des droits serveur. |
| **`dbcreator`** | Peut créer, modifier, supprimer ou restaurer des bases de données. |
| **`processadmin`** | Peut arrêter (`KILL`) des processus/sessions en cours sur l'instance. |
| **`serveradmin`** | Peut modifier la configuration de l'instance et arrêter le serveur. |

Les autres rôles fixes (`diskadmin`, `bulkadmin`, `setupadmin`) sont plus rares en pratique.

### Affecter ou retirer un rôle serveur en T-SQL
```sql
-- Ajouter un login au rôle dbcreator
ALTER SERVER ROLE [dbcreator] ADD MEMBER [AssistantDBA];
GO

-- Retirer le login du rôle
ALTER SERVER ROLE [dbcreator] DROP MEMBER [AssistantDBA];
GO

-- Vérifier l'appartenance aux rôles serveur
SELECT
    r.name AS RoleServeur,
    m.name AS Membre
FROM sys.server_role_members AS rm
JOIN sys.server_principals AS r ON rm.role_principal_id = r.principal_id
JOIN sys.server_principals AS m ON rm.member_principal_id = m.principal_id
ORDER BY r.name, m.name;
GO
```

#### À titre indicatif : rôles serveur dans SSMS
![[Pasted image 20260415163252.png]]

---

## 4. Rôles serveur personnalisés

Si les rôles fixes sont trop larges, SQL Server permet de créer des rôles serveur personnalisés :

```sql
-- Création d'un rôle serveur personnalisé
CREATE SERVER ROLE [MonRoleAuditServeur] AUTHORIZATION [sysadmin];
GO

-- Attribution d'une permission précise au niveau instance
GRANT VIEW SERVER STATE TO [MonRoleAuditServeur];
GO

-- Ajout d'un membre
ALTER SERVER ROLE [MonRoleAuditServeur] ADD MEMBER [AssistantDBA];
GO
```

> [!TIP] Retour d'expérience DBA
> En entreprise, les rôles serveur personnalisés sont rarement utilisés : on s'appuie généralement sur les rôles fixes au niveau instance, et on applique la granularité fine (moindre privilège) au niveau de chaque base de données.
