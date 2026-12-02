# Comparaison S3 : Schémas et Permissions (DCL)

## SQL Server vs Oracle

### 1. La commande DENY
- **SQL Server** : Possède la commande `DENY` qui est prioritaire sur tout. C'est un outil de sécurité puissant pour interdire l'accès à un membre d'un groupe autorisé.
- **Oracle** : **N'existe pas**. Oracle fonctionne uniquement par addition de droits. Pour interdire un accès, il faut révoquer (`REVOKE`) le privilège ou utiliser des mécanismes complexes comme le *Virtual Private Database* (VPD).

### 2. Organisation Logique
- **SQL Server** : `Instance > Database > Schema > Table`. On peut avoir plusieurs bases de données totalement isolées sur une même instance.
- **Oracle** : Traditionnellement, une instance = une base de données. L'isolation se fait par les **Schémas** (utilisateurs). *Note : Depuis la 12c, le mode Multitenant (CDB/PDB) rapproche Oracle du modèle SQL Server.*

### 3. Ownership Chaining (Chaînage de propriété)
- **SQL Server** : Si le propriétaire de la vue et de la table est le même, SQL Server ne vérifie pas les droits sur la table.
- **Oracle** : Utilise les **Definer's Rights** par défaut pour les procédures stockées. Si l'utilisateur A crée une procédure qui tape dans sa table, et donne le droit `EXECUTE` à l'utilisateur B, B pourra modifier la table via la procédure sans avoir de droits directs sur la table.

### 4. Synonymes
- **SQL Server** : Peu utilisés, servent principalement à masquer la localisation d'une table (ex: table liée).
- **Oracle** : Très courants pour masquer le nom du propriétaire (ex: `CREATE PUBLIC SYNONYM emp FOR hr.employees`).

> [!IMPORTANT] **À retenir**
> L'absence de `DENY` sous Oracle oblige le DBA à être beaucoup plus rigoureux sur l'attribution initiale des rôles.
