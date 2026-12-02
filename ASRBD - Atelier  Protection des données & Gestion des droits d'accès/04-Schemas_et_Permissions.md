> [!ABSTRACT] **Comparaison Oracle** : [[S3_Oracle_Vs_SQLServer]]

# 04 — Schémas, Permissions (DCL) et Chaînage de Propriété

Une fois les accès serveur ([[02-Instance_Logins_et_Roles_Serveur|02]]) et base de données ([[03-Base_Utilisateurs_et_Roles_BDD|03]]) configurés, il faut définir avec précision ce que chaque rôle a le droit de faire sur les **schémas** et les **objets** (tables, vues, procédures stockées).

---

## 1. Les Schémas : frontière logique de sécurité

Un **schéma** est un conteneur logique d'objets. Par défaut, tout est placé dans `dbo`.

> [!TIP] Bonne pratique
> Ne placez jamais toutes vos tables en vrac dans `dbo`. Regroupez-les par domaine métier (`metier`, `rh`, `compta`, `audit_secu`). Vous pourrez alors accorder ou interdire des droits sur **l'ensemble d'un domaine en une seule instruction**, et toute nouvelle table créée dans ce schéma héritera automatiquement de cette politique.

### Créer un schéma et déplacer une table en T-SQL
```sql
USE [MaBaseDeDonnees];
GO

-- Créer un schéma appartenant à dbo
CREATE SCHEMA [Compta] AUTHORIZATION [dbo];
GO

-- Créer une table dans ce schéma
CREATE TABLE [Compta].[Factures] (
    IdFacture INT IDENTITY(1,1) PRIMARY KEY,
    Montant   DECIMAL(10,2) NOT NULL
);
GO

-- Déplacer une table existante d'un schéma vers un autre
ALTER SCHEMA [Compta] TRANSFER [dbo].[AncienneTableFactures];
GO
```

---

## 2. Le Contrôle des Permissions (DCL)

Trois instructions forment le *Data Control Language* (DCL) :

| Commande | Effet |
| :--- | :--- |
| **`GRANT`** | Accorde explicitement une permission. |
| **`DENY`** | Interdit explicitement une permission (prioritaire sur les `GRANT`). |
| **`REVOKE`** | Supprime un `GRANT` ou un `DENY` précédent (remet à l'état neutre). |

### Permissions courantes
- **`SELECT`** : lire les données d'une table ou d'une vue.
- **`INSERT`** / **`UPDATE`** / **`DELETE`** : ajouter, modifier ou supprimer des données.
- **`EXECUTE`** : exécuter une procédure stockée ou une fonction.
- **`ALTER`** : modifier la structure d'un objet (ex. `ALTER TABLE`).
- **`VIEW DEFINITION`** : lire le code source d'une vue, procédure ou définition de table.
- **`VIEW DATABASE STATE`** : consulter les DMVs de diagnostic au niveau de la base.

> [!DANGER] Piège de traduction dans SSMS (VF)
> Si vous utilisez SSMS en français, ne confondez pas **Modifier** (`ALTER`, structure) et **Mettre à jour** (`UPDATE`, données). En T-SQL, aucune ambiguïté !

### Exemples d'attribution en T-SQL (niveau Schéma ou Objet)
```sql
USE [MaBaseDeDonnees];
GO

-- Accorder la lecture sur TOUT le schéma Compta à un rôle
GRANT SELECT ON SCHEMA::[Compta] TO [Role_Lecture_Compta];
GO

-- Accorder lecture + écriture sur une table précise uniquement
GRANT SELECT, INSERT, UPDATE ON OBJECT::[Compta].[Factures] TO [Role_Gestion_Compta];
GO

-- Interdire explicitement la suppression sur le schéma Compta
DENY DELETE ON SCHEMA::[Compta] TO [Role_Gestion_Compta];
GO

-- Lister les permissions explicites attribuées dans la base courante
SELECT
    pr.name            AS Principal,
    dp.state_desc      AS Etat,
    dp.permission_name AS Permission,
    dp.class_desc      AS Portee,
    COALESCE(SCHEMA_NAME(dp.major_id), OBJECT_NAME(dp.major_id), DB_NAME()) AS Cible
FROM sys.database_permissions AS dp
JOIN sys.database_principals AS pr ON dp.grantee_principal_id = pr.principal_id
WHERE pr.principal_id > 4
ORDER BY pr.name, dp.class_desc;
GO
```

---

## 3. Différence entre `REVOKE` et `DENY`

C'est un classique incontournable (en exploitation comme en évaluation) :
- **`REVOKE`** : *« Je retire le droit que je t'avais directement donné. »* Si l'utilisateur appartient à un **autre rôle** qui possède encore ce droit, **il continue d'y accéder**.
- **`DENY`** : *« Je t'interdis formellement cet accès. »* Même si l'utilisateur appartient à plusieurs rôles disposant d'un `GRANT`, le `DENY` l'emporte et l'accès est **bloqué** — **à l'exception de `db_owner` et `sysadmin`**, qui outrepassent toujours les `DENY`.

---

## 4. Le Chaînage de Propriété (*Ownership Chaining*)

Le **chaînage de propriété** est l'un des mécanismes les plus propres pour exposer uniquement un sous-ensemble de colonnes sensibles :

- Si une **Vue** (ou une **Procédure Stockée**) et la **Table sous-jacente** ont le **même propriétaire** (en général `dbo`), SQL Server **ne vérifie pas** les permissions de l'utilisateur sur la table sous-jacente.
- Il suffit d'accorder `SELECT` sur la vue (ou `EXECUTE` sur la procédure), **sans donner aucun droit** sur la table sensible !

```sql
USE [MaBaseDeDonnees];
GO

-- La table Compta.Salaires contient des montants confidentiels.
-- On crée une vue qui n'expose que les colonnes non sensibles :
CREATE VIEW [dbo].[v_ListePersonnel]
AS
SELECT IdEmploye, Nom, Service
FROM [Compta].[Salaires];
GO

-- On autorise un rôle à lire UNIQUEMENT la vue (aucun droit sur Compta.Salaires)
GRANT SELECT ON OBJECT::[dbo].[v_ListePersonnel] TO [Role_Standard];
GO
```

Résultat : un membre de `Role_Standard` peut exécuter `SELECT * FROM dbo.v_ListePersonnel;`, mais recevra une erreur `The SELECT permission was denied` s'il tente `SELECT * FROM Compta.Salaires;`.
