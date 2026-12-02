# Comparaison S1 : Logins et Authentification

## SQL Server vs Oracle

### 1. Concept de Login
- **SQL Server** : Le **Login** est une entité au niveau de l'instance. Il permet de passer la "porte du serveur".
- **Oracle** : Il n'y a pas de distinction forte entre Login et User au niveau architectural. On crée un **User** (ex: `CREATE USER raminagrobis IDENTIFIED BY password`). Cet utilisateur est à la fois une identité de connexion et un propriétaire d'objets (Schéma).

### 2. Modes d'Authentification
- **SQL Server** : Mode Windows (AD) ou Mode Mixte (SQL + Windows).
- **Oracle** : Authentification par base de données, par OS (externally), ou via des services réseau (LDAP/Active Directory via Oracle Internet Directory).

### 3. Rôles Serveur vs Privilèges Système
- **SQL Server** : Utilise des **Fixed Server Roles** (`sysadmin`, `securityadmin`).
- **Oracle** : Utilise des **System Privileges** (plus de 200 types : `CREATE SESSION`, `ALTER SYSTEM`, `SYSDBA`). On les regroupe souvent dans des rôles comme `DBA` ou `RESOURCE`.

### 4. Gestion des Politiques de Mots de Passe
- **SQL Server** : S'appuie sur les politiques Windows (`CHECK_POLICY = ON`).
- **Oracle** : Utilise les **Profiles**. Un profil définit la complexité, l'expiration et le verrouillage des comptes (ex: `FAILED_LOGIN_ATTEMPTS`).

> [!INFO] **Équivalence**
> Le rôle `sysadmin` de SQL Server équivaut au privilège `SYSDBA` ou au rôle `DBA` sous Oracle.
