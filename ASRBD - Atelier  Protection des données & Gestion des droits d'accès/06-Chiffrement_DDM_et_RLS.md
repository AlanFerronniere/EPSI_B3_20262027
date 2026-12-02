> [!ABSTRACT] **Comparaisons Oracle** : [[S5_Oracle_Vs_SQLServer|Chiffrement & DDM]] · [[S7_Oracle_Vs_SQLServer|Row-Level Security (RLS / VPD)]]

# 06 — Chiffrement (TLS, TDE, Always Encrypted), Masquage (DDM) et RLS

Protéger une base de données ne s'arrête pas aux comptes et rôles : il faut sécuriser les données **en transit** (sur le réseau), **au repos** (sur le disque et dans les sauvegardes), **à l'affichage** (DDM) et **ligne par ligne** (RLS).

---

## 1. Chiffrement en transit (TLS) sous SQL Server Linux

Sans chiffrement réseau, les requêtes et résultats qui transitent sur le port `1433` peuvent être interceptés (*Man-in-the-Middle*). SQL Server sous Debian 13 supporte nativement **TLS 1.2 / 1.3** via `mssql-conf`.

### Mise en œuvre avec un certificat auto-signé (Debian 13)
```bash
# 1. Créer un dossier dédié pour le certificat TLS
sudo mkdir -p /var/opt/mssql/tls
sudo openssl req -x509 -nodes -newkey rsa:2048 \
  -subj "/CN=$(hostname -f)" \
  -keyout /var/opt/mssql/tls/mssql.key \
  -out /var/opt/mssql/tls/mssql.pem -days 365

# 2. Restreindre les droits au compte de service mssql
sudo chown -R mssql:mssql /var/opt/mssql/tls
sudo chmod 600 /var/opt/mssql/tls/mssql.key
sudo chmod 644 /var/opt/mssql/tls/mssql.pem

# 3. Configurer SQL Server pour imposer TLS sur toutes les connexions
sudo /opt/mssql/bin/mssql-conf set network.tlscert /var/opt/mssql/tls/mssql.pem
sudo /opt/mssql/bin/mssql-conf set network.tlskey /var/opt/mssql/tls/mssql.key
sudo /opt/mssql/bin/mssql-conf set network.tlsprotocols 1.2
sudo /opt/mssql/bin/mssql-conf set network.forceencryption 1

# 4. Redémarrer le service SQL Server
sudo systemctl restart mssql-server
```

### Vérification côté SQL Server (T-SQL)
```sql
-- Vérifier que les connexions actives sont bien chiffrées (encrypt_option = TRUE)
SELECT session_id, client_net_address, encrypt_option, auth_scheme
FROM sys.dm_exec_connections;
GO
```

> [!TIP] En production
> Utilisez un certificat signé par la PKI interne de l'entreprise (ou une autorité reconnue) plutôt qu'un certificat auto-signé, afin que les clients n'aient pas à activer `TrustServerCertificate=True`.

---

## 2. Chiffrement au repos : Transparent Data Encryption (TDE)

Le **TDE** chiffre automatiquement l'intégralité des fichiers de données (`.mdf`/`.ndf`), du journal de transactions (`.ldf`) et des sauvegardes (`.bak`) sur disque.
- **Transparent** : aucune modification du code applicatif.
- **Utilité** : protège contre le vol de disques, de snapshots VM ou de fichiers `.bak`.
- **Limite** : les données sont déchiffrées en mémoire pour tout utilisateur disposant d'un droit `SELECT`.

### Chaîne complète de mise en œuvre sous Linux
Avant de sauvegarder le certificat, créez un répertoire protégé sur la VM Linux :
```bash
sudo mkdir -p /var/opt/mssql/keys
sudo chown mssql:mssql /var/opt/mssql/keys
sudo chmod 700 /var/opt/mssql/keys
```

Puis exécutez la chaîne T-SQL (exemple générique sur `MaBaseTest`) :
```sql
-- 1. Créer la Database Master Key dans master
USE master;
GO
CREATE MASTER KEY ENCRYPTION BY PASSWORD = N'MasterKey_TresForte_2026!';
GO

-- 2. Créer un certificat serveur
CREATE CERTIFICATE Cert_TDE_Demo
WITH SUBJECT = N'Certificat TDE de démonstration';
GO

-- 3. CRITIQUE : sauvegarder le certificat et sa clé privée hors base
BACKUP CERTIFICATE Cert_TDE_Demo
TO FILE = '/var/opt/mssql/keys/Cert_TDE_Demo.cer'
WITH PRIVATE KEY (
    FILE = '/var/opt/mssql/keys/Cert_TDE_Demo.pvk',
    ENCRYPTION BY PASSWORD = N'BackupKey_TresForte_2026!'
);
GO

-- 4. Créer la Database Encryption Key (DEK) dans la base cible
USE MaBaseTest;
GO
CREATE DATABASE ENCRYPTION KEY
WITH ALGORITHM = AES_256
ENCRYPTION BY SERVER CERTIFICATE Cert_TDE_Demo;
GO

-- 5. Activer le chiffrement
ALTER DATABASE MaBaseTest
SET ENCRYPTION ON;
GO

-- 6. Suivre l'avancement (encryption_state = 3 => Chiffré)
SELECT db.name, dek.encryption_state, dek.percent_complete, dek.key_algorithm, dek.key_length
FROM sys.dm_database_encryption_keys AS dek
JOIN sys.databases AS db ON db.database_id = dek.database_id;
GO
```

> [!DANGER] Sauvegarde des clés indispensable !
> Sans les fichiers `.cer` + `.pvk` et leur mot de passe, **aucune sauvegarde `.bak` de la base chiffrée ne pourra être restaurée** sur un autre serveur en cas de sinistre ! Exportez toujours ces fichiers dans un coffre-fort externe (hors de la VM SQL). Voir aussi le mémo [atelier_TDE_Linux.sql](atelier_TDE_Linux.sql).

---

## 3. Chiffrement par cellule et Always Encrypted (panorama)

- **Chiffrement par cellule (clé symétrique `ENCRYPTBYKEY` / `DECRYPTBYKEY`)** : permet de chiffrer une colonne précise (ex. numéro de CB), mais impose à l'application d'ouvrir/fermer la clé explicitement. Rarement utilisé aujourd'hui car complexe à maintenir.
- **Always Encrypted** : le chiffrement/déchiffrement se fait **côté client** (driver applicatif). Les clés ne quittent jamais le client : **même le DBA (`sysadmin`) ne peut pas lire les données en clair**, ni sur disque ni en RAM. Contrepartie : certaines opérations SQL (`LIKE`, `ORDER BY` sur chiffrement aléatoire) sont limitées.

---

## 4. Dynamic Data Masking (DDM)

Le **DDM** n'est pas du chiffrement (la donnée reste en clair sur disque) : c'est une **obfuscation à l'affichage** destinée aux utilisateurs non privilégiés (support, stagiaires, environnements de préproduction).

### Fonctionnement exact
- Tout utilisateur disposant d'un simple droit `SELECT` voit les colonnes masquées **obfusquées** par défaut.
- Les membres de `db_owner` / `sysadmin` et les utilisateurs disposant de la permission **`UNMASK`** voient les données **en clair**.

### Fonctions de masquage disponibles
| Fonction | Usage typique | Exemple de résultat |
| :--- | :--- | :--- |
| `default()` | Remplace par `xxxx` (texte) ou `0` (nombre) | `xxxx` ou `0.00` |
| `email()` | Garde la 1re lettre et le domaine `.com`/`.fr` | `aXXX@XXXX.com` |
| `partial(prefix, padding, suffix)` | Garde N caractères au début et M à la fin | `FR76-XXXX-XXXX-0189` |
| `random(min, max)` | Remplace un nombre par une valeur aléatoire dans l'intervalle | `34812` |

### Mise en œuvre en T-SQL (exemple générique)
```sql
-- Ajouter un masque sur des colonnes existantes
ALTER TABLE [Compta].[Fournisseurs]
ALTER COLUMN [Email] ADD MASKED WITH (FUNCTION = 'email()');

ALTER TABLE [Compta].[Fournisseurs]
ALTER COLUMN [IBAN] ADD MASKED WITH (FUNCTION = 'partial(4, "-XXXX-XXXX-", 4)');

ALTER TABLE [Compta].[Fournisseurs]
ALTER COLUMN [ChiffreAffaires] ADD MASKED WITH (FUNCTION = 'default()');
GO

-- Depuis SQL Server 2022/2025 : permission UNMASK granulaire (schéma, table ou colonne)
GRANT UNMASK ON SCHEMA::[Compta] TO [Role_Direction];
GRANT UNMASK ON OBJECT::[Compta].[Fournisseurs]([Email]) TO [Role_Support];
GO
```

> [!WARNING] Limite sécurité du DDM
> Le DDM est une **pseudonymisation à l'affichage**, pas une barrière absolue : un utilisateur malveillant ayant `SELECT` peut parfois déduire une valeur via des clauses `WHERE` (ex. `WHERE SalaireBrut > 50000`). Il s'utilise en complément du RBAC, jamais seul pour des secrets critiques.

---

## 5. Row-Level Security (RLS)

Le **Row-Level Security** filtre automatiquement les lignes d'une table **au niveau du moteur SQL** selon l'identité de l'utilisateur connecté ou un contexte de session (`SESSION_CONTEXT`). Contrairement aux vues filtrées, même un `SELECT * FROM MaTable` direct ne peut pas contourner le filtre.

### Les deux briques du RLS
1. **Fonction de prédicat** (*Inline Table-Valued Function* `WITH SCHEMABINDING`) : renvoie `1` si la ligne est autorisée.
2. **Politique de sécurité** (`SECURITY POLICY`) : attache la fonction à une table avec :
   - **`FILTER PREDICATE`** : masque silencieusement les lignes non autorisées sur `SELECT`, `UPDATE`, `DELETE`.
   - **`BLOCK PREDICATE`** : empêche d'`INSERT` ou d'`UPDATE` une ligne hors périmètre.

### Exemple générique complet en T-SQL (avec `SESSION_CONTEXT`)
```sql
CREATE SCHEMA [Securite] AUTHORIZATION [dbo];
GO

-- 1. Fonction de prédicat : filtre sur la colonne Region
CREATE FUNCTION [Securite].[fn_FiltreRegion](@Region AS NVARCHAR(40))
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS fn_result
    WHERE
        @Region = CAST(SESSION_CONTEXT(N'Region') AS NVARCHAR(40))
        OR IS_MEMBER('db_owner') = 1
        OR IS_MEMBER('Role_Auditeur') = 1;
GO

-- 2. Politique de sécurité appliquée sur dbo.Ventes
CREATE SECURITY POLICY [Securite].[PolitiqueVentesRegion]
ADD FILTER PREDICATE [Securite].[fn_FiltreRegion](Region) ON [dbo].[Ventes],
ADD BLOCK PREDICATE  [Securite].[fn_FiltreRegion](Region) ON [dbo].[Ventes] AFTER INSERT
WITH (STATE = ON);
GO

-- 3. Test : définir le contexte de session pour un utilisateur restreint
EXECUTE AS USER = 'User_Commercial';
EXEC sys.sp_set_session_context @key = N'Region', @value = N'Nantes';
SELECT * FROM [dbo].[Ventes]; -- Ne renvoie que les lignes de Nantes !
REVERT;
GO
```

> [!TIP] Précautions RLS
> - Si `SESSION_CONTEXT(N'Region')` n'est pas défini (`NULL`), l'utilisateur restreint ne voit **aucune ligne** (comportement *Fail-Closed*, recommandé en sécurité).
> - Évitez de laisser un utilisateur applicatif modifier lui-même `SESSION_CONTEXT` en production : en pratique, c'est le backend applicatif (avec `@read_only = 1`) qui initialise le contexte à l'ouverture de la session.
