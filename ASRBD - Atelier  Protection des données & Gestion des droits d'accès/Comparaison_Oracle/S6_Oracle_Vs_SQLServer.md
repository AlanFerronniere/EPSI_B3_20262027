# Comparaison S6 : Triggers DDL

## SQL Server vs Oracle

### 1. Portée des Triggers
- **SQL Server** : Les triggers DDL peuvent être au niveau de la **Base** (`ON DATABASE`) ou du **Serveur** (`ON ALL SERVER`).
- **Oracle** : Les triggers système peuvent être au niveau du **Schéma** (`BEFORE/AFTER CREATE ON SCHEMA`) ou de la **Base** (`BEFORE/AFTER CREATE ON DATABASE`).

### 2. Événements supportés
- **SQL Server** : Capture presque tout (CREATE TABLE, ALTER LOGIN, DROP DATABASE, etc.).
- **Oracle** : Supporte les événements DDL mais aussi les événements **Système** (STARTUP, SHUTDOWN, LOGON, LOGOFF, SERVERERROR).

### 3. Récupération des données d'événement
- **SQL Server** : Utilise la fonction `EVENTDATA()` qui renvoie un flux **XML** contenant les détails de l'action.
- **Oracle** : Utilise des attributs d'événement prédéfinis (ex: `ora_sysevent`, `ora_dict_obj_name`, `ora_login_user`).

### 4. Blocage d'action
- **SQL Server** : On utilise `ROLLBACK` pour annuler la transaction DDL en cours.
- **Oracle** : On utilise `RAISE_APPLICATION_ERROR` pour bloquer l'action et renvoyer un message d'erreur au client.

> [!INFO] **Cas d'usage commun**
> Dans les deux systèmes, les triggers DDL sont principalement utilisés pour empêcher les développeurs de supprimer des tables en production ou pour auditer les modifications de schéma en temps réel.
