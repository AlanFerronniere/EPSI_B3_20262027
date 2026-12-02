> [!ABSTRACT] **Comparaison Oracle** : [[S2_Oracle_Vs_SQLServer]]

# 03 — Sécurité au niveau de la Base de Données (Utilisateurs & Rôles BDD)

Une fois authentifié sur l'instance via un **Login**, un compte ne peut toujours pas accéder aux tables d'une base de données. Il doit être associé (*mappé*) à un **Utilisateur de Base de Données (User)** dans chaque base concernée.

---

## 1. Mappage Login → Utilisateur de BDD

Un **User** représente l'identité d'un Login à l'intérieur d'une base donnée.

```sql
USE [MaBaseDeDonnees];
GO

-- Lier le login AssistantDBA à un utilisateur de base (même nom par convention)
CREATE USER [AssistantDBA] FOR LOGIN [AssistantDBA];
GO

-- Lister les utilisateurs de la base courante et leur login associé
SELECT
    dp.name        AS UtilisateurBDD,
    dp.type_desc   AS TypeUtilisateur,
    sp.name        AS LoginServeur,
    dp.default_schema_name
FROM sys.database_principals AS dp
LEFT JOIN sys.server_principals AS sp ON dp.sid = sp.sid
WHERE dp.type IN ('S', 'U', 'G')
  AND dp.principal_id > 4
ORDER BY dp.name;
GO
```

> [!INFO] Convention de nommage
> Un même Login peut techniquement porter un nom d'utilisateur différent dans chaque base, mais par convention (et pour éviter de s'y perdre en exploitation), on garde généralement le **même nom** ou un préfixe clair (`User_...`).

---

## 2. Rôles fixes de Base de Données (*Fixed Database Roles*)

Plutôt que d'attribuer des permissions table par table à chaque personne, on utilise des rôles :

| Rôle BDD | Description |
| :--- | :--- |
| **`db_owner`** | Propriétaire de la base. Tous les droits (données, structure, sécurité). Outrepasse les `DENY`. |
| **`db_datareader`** | Lecture (`SELECT`) sur toutes les tables et vues de la base. |
| **`db_datawriter`** | Modification (`INSERT`, `UPDATE`, `DELETE`) sur toutes les tables de la base. |
| **`db_ddladmin`** | Création et modification d'objets (`CREATE`, `ALTER`, `DROP`) sans droit de lecture des données. |
| **`db_securityadmin`** | Gestion des rôles et permissions dans la base. |
| **`db_denydatareader`** | Interdit explicitement la lecture sur toute la base (prioritaire sur `db_datareader`). |
| **`db_denydatawriter`** | Interdit explicitement toute modification de données. |

### Ajouter ou retirer un utilisateur d'un rôle fixe en T-SQL
```sql
USE [MaBaseDeDonnees];
GO

-- Donner le droit de lecture globale sur la base
ALTER ROLE [db_datareader] ADD MEMBER [AssistantDBA];
GO

-- Retirer le membre du rôle
ALTER ROLE [db_datareader] DROP MEMBER [AssistantDBA];
GO
```

#### À titre indicatif : mappage utilisateur et rôles dans SSMS
![[Pasted image 20260415163953.png]]

---

## 3. Rôles de Base de Données personnalisés (RBAC métier)

Dès qu'une base contient plusieurs métiers (ex. Ventes, RH, Support), les rôles fixes comme `db_datareader` sont **trop larges** (ils donnent accès à *toutes* les tables, y compris les salaires ou données sensibles). On crée alors des **rôles métiers personnalisés** :

```sql
USE [MaBaseDeDonnees];
GO

-- 1. Créer le rôle métier
CREATE ROLE [Role_Lecture_Compta];
GO

-- 2. Ajouter un utilisateur dans ce rôle
ALTER ROLE [Role_Lecture_Compta] ADD MEMBER [AssistantDBA];
GO

-- 3. Vérifier les membres de tous les rôles de la base
SELECT
    r.name AS RoleBDD,
    m.name AS Membre
FROM sys.database_role_members AS rm
JOIN sys.database_principals AS r ON rm.role_principal_id = r.principal_id
JOIN sys.database_principals AS m ON rm.member_principal_id = m.principal_id
ORDER BY r.name, m.name;
GO
```

> [!TIP] Active Directory vs Rôles BDD
> Dans un environnement Windows/AD, on mappe souvent des groupes AD directement dans des rôles BDD personnalisés : le DBA gère les droits des rôles dans SQL Server, et l'équipe IAM/Système gère qui entre ou sort du groupe AD. Sur une instance Linux autonome (nos VMs), on associe directement les utilisateurs SQL aux rôles métiers.

---

## 4. Cas particuliers : `dbo`, `public` et `guest`

- **`dbo` (*Database Owner*)** : utilisateur spécial auquel sont mappés `sa` et le propriétaire de la base. Possède tous les droits.
- **`public`** : rôle implicite auquel appartient **tout** utilisateur de la base. Ne jamais lui accorder de droits sur des tables métiers.
- **`guest`** : permet à un login serveur n'ayant pas d'utilisateur explicite dans la base d'y entrer quand même. Il est **désactivé par défaut** (`CONNECT` révoqué) et doit le rester :
  ```sql
  -- Vérifier si guest dispose du droit CONNECT dans la base courante
  SELECT state_desc, permission_name
  FROM sys.database_permissions
  WHERE grantee_principal_id = DATABASE_PRINCIPAL_ID('guest')
    AND permission_name = 'CONNECT';
  GO
  ```

---

## 5. Tester les droits d'un utilisateur sans changer de connexion (`EXECUTE AS`)

Sous VS Code ou `sqlcmd`, inutile d'ouvrir 5 onglets de connexion différents pour tester vos permissions ! En tant que `sysadmin` ou `db_owner`, vous pouvez **emprunter temporairement l'identité** d'un utilisateur de la base :

```sql
USE [MaBaseDeDonnees];
GO

-- Basculer dans le contexte de sécurité de AssistantDBA
EXECUTE AS USER = 'AssistantDBA';

SELECT USER_NAME() AS UtilisateurActif;
-- Exécuter ici les requêtes à tester (SELECT, UPDATE, DELETE...)

-- TOUJOURS revenir à son contexte d'origine !
REVERT;

SELECT USER_NAME() AS UtilisateurActif;
GO
```

> [!WARNING] N'oubliez jamais `REVERT;`
> Tant que `REVERT;` n'est pas exécuté dans votre session, toutes vos commandes suivantes s'exécutent avec les droits restreints de l'utilisateur usurpé.
