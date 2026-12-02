/******************************************************************************
 * MÉMO DE RÉFÉRENCE : CHIFFREMENT AU REPOS (TDE) SOUS SQL SERVER LINUX
 * Environnement : SQL Server 2025 sur Debian 13
 *
 * PRÉREQUIS LINUX (à exécuter dans le terminal de la VM avant l'étape 3) :
 *   sudo mkdir -p /var/opt/mssql/keys
 *   sudo chown mssql:mssql /var/opt/mssql/keys
 *   sudo chmod 700 /var/opt/mssql/keys
 *
 * Ce script est un modèle générique (base MaBaseTest) à adapter à votre contexte.
 ******************************************************************************/

-- 1. CRÉATION DE LA CLÉ MAÎTRE AU NIVEAU DE L'INSTANCE (Database Master Key)
USE master;
GO

IF NOT EXISTS (SELECT 1 FROM sys.symmetric_keys WHERE name = N'##MS_DatabaseMasterKey##')
BEGIN
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = N'MasterKey_TresForte_2026!';
END
GO

-- 2. CRÉATION DU CERTIFICAT SERVEUR POUR LE TDE
IF NOT EXISTS (SELECT 1 FROM sys.certificates WHERE name = N'Cert_TDE_Demo')
BEGIN
    CREATE CERTIFICATE Cert_TDE_Demo
    WITH SUBJECT = N'Certificat TDE de démonstration';
END
GO

-- 3. SAUVEGARDE DU CERTIFICAT ET DE SA CLÉ PRIVÉE (ÉTAPE CRITIQUE)
-- Sans ces fichiers + le mot de passe, vos backups chiffrés sont irrécupérables !
/*
BACKUP CERTIFICATE Cert_TDE_Demo
TO FILE = '/var/opt/mssql/keys/Cert_TDE_Demo.cer'
WITH PRIVATE KEY (
    FILE = '/var/opt/mssql/keys/Cert_TDE_Demo.pvk',
    ENCRYPTION BY PASSWORD = N'BackupKey_TresForte_2026!'
);
GO
*/

-- 4. CRÉATION DE LA CLÉ DE CHIFFREMENT DE LA BASE (DEK)
/*
USE MaBaseTest;
GO

CREATE DATABASE ENCRYPTION KEY
WITH ALGORITHM = AES_256
ENCRYPTION BY SERVER CERTIFICATE Cert_TDE_Demo;
GO

-- 5. ACTIVATION DU CHIFFREMENT
ALTER DATABASE MaBaseTest
SET ENCRYPTION ON;
GO
*/

-- 6. SUIVI DE LA PROGRESSION DU CHIFFREMENT
-- encryption_state = 3 => Chiffrement terminé (Encrypted)
SELECT
    db.name AS [Base de Données],
    dek.encryption_state,
    CASE dek.encryption_state
        WHEN 0 THEN N'Pas de clé'
        WHEN 1 THEN N'Non chiffré'
        WHEN 2 THEN N'Chiffrement en cours...'
        WHEN 3 THEN N'CHIFFRÉ'
        WHEN 4 THEN N'Rotation de clé'
        WHEN 5 THEN N'Déchiffrement en cours...'
        WHEN 6 THEN N'Changement de protection en cours...'
    END AS [Statut],
    dek.percent_complete AS [% Terminé],
    dek.key_algorithm,
    dek.key_length
FROM sys.dm_database_encryption_keys AS dek
JOIN sys.databases AS db ON db.database_id = dek.database_id;
GO
