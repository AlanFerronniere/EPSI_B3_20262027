# Comparaison S2 : Utilisateurs et Rôles

## SQL Server vs Oracle

### 1. Liaison Login / Utilisateur
- **SQL Server** : Un Login doit être explicitement mappé à un **User** dans chaque base de données.
- **Oracle** : Comme l'utilisateur est créé au niveau de la base de données (ou du CDB en multitenant), il a nativement accès à son propre schéma.

### 2. Rôles de Base de Données
- **SQL Server** : Possède des rôles fixes (`db_datareader`, `db_owner`).
- **Oracle** : Ne possède pas de rôles "lecteur de tout" par défaut. Il faut créer un rôle personnalisé et lui attribuer les privilèges, ou utiliser des rôles historiques comme `CONNECT` (qui ne donne plus que le droit de session depuis la 10g).

### 3. Le concept de "Schéma"
- **SQL Server** : Un schéma est un conteneur d'objets indépendant de l'utilisateur.
- **Oracle** : Un schéma **est** un utilisateur. Tout ce que crée l'utilisateur `SCOTT` appartient au schéma `SCOTT`.

### 4. Droits Publics
- **SQL Server** : Rôle `public` (tous les utilisateurs y appartiennent).
- **Oracle** : Utilisateur `PUBLIC`. Attention : accorder un droit à `PUBLIC` sous Oracle est souvent considéré comme une faille de sécurité majeure car il est très permissif par défaut.

> [!DANGER] **Différence majeure**
> Sous SQL Server, vous pouvez être propriétaire d'une base sans être l'utilisateur `dbo`. Sous Oracle, vous possédez obligatoirement les objets que vous créez dans votre schéma.
