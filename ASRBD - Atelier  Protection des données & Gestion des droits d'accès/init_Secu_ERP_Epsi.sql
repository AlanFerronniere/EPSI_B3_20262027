-- ============================================================================
-- Script d'extension sécurité de la base ERP_Epsi (Module BDOE634)
-- Compatible SQL Server 2022 / 2025 sous Linux (Debian 13)
-- Idempotent : peut être relancé sans erreur.
--
-- Exécution depuis la VM Linux :
--   sqlcmd -S localhost -U sa -P 'VotreMotDePasse' -C -i init_Secu_ERP_Epsi.sql
-- ============================================================================

-- 0. Création de la base ERP_Epsi si la VM repart d'une instance vierge
IF DB_ID(N'ERP_Epsi') IS NULL
BEGIN
    CREATE DATABASE ERP_Epsi;
END
GO

USE ERP_Epsi;
GO

-- 1. Vérification / création des schémas métiers et sécurité
IF SCHEMA_ID(N'metier') IS NULL
    EXEC(N'CREATE SCHEMA metier AUTHORIZATION dbo;');
GO

IF SCHEMA_ID(N'rh') IS NULL
    EXEC(N'CREATE SCHEMA rh AUTHORIZATION dbo;');
GO

IF SCHEMA_ID(N'audit_secu') IS NULL
    EXEC(N'CREATE SCHEMA audit_secu AUTHORIZATION dbo;');
GO

-- 2. Sécurité : si metier.Clients n'existe pas encore (VM fraîche), on la crée
IF OBJECT_ID(N'metier.Clients', N'U') IS NULL
BEGIN
    CREATE TABLE metier.Clients (
        IdClient     INT IDENTITY(1,1) PRIMARY KEY,
        Nom          NVARCHAR(100) NOT NULL,
        Email        NVARCHAR(150) UNIQUE NOT NULL,
        Ville        NVARCHAR(80)  NOT NULL,
        DateCreation DATETIME2     DEFAULT SYSDATETIME()
    );

    INSERT INTO metier.Clients (Nom, Email, Ville, DateCreation)
    SELECT
        N'Client_' + CAST(v.value AS NVARCHAR(10)),
        N'client' + CAST(v.value AS NVARCHAR(10)) + N'@epsishop.fr',
        CASE v.value % 5
            WHEN 0 THEN N'Paris'
            WHEN 1 THEN N'Lyon'
            WHEN 2 THEN N'Nantes'
            WHEN 3 THEN N'Bordeaux'
            ELSE N'Lille'
        END,
        DATEADD(DAY, -(v.value % 365), SYSDATETIME())
    FROM GENERATE_SERIES(1, 100) AS v;
END
GO

-- 3. Extension de metier.Clients : ajout des colonnes Telephone et Agence
IF COL_LENGTH(N'metier.Clients', N'Telephone') IS NULL
BEGIN
    ALTER TABLE metier.Clients ADD Telephone NVARCHAR(25) NULL;
END
GO

IF COL_LENGTH(N'metier.Clients', N'Agence') IS NULL
BEGIN
    ALTER TABLE metier.Clients ADD Agence NVARCHAR(40) NULL;
END
GO

-- Peuplement déterministe des nouvelles colonnes sur metier.Clients
UPDATE metier.Clients
SET
    Telephone = COALESCE(
        Telephone,
        N'06-' + RIGHT(N'00' + CAST((IdClient * 13) % 99 AS NVARCHAR(2)), 2)
        + N'-' + RIGHT(N'00' + CAST((IdClient * 29) % 99 AS NVARCHAR(2)), 2)
        + N'-' + RIGHT(N'00' + CAST((IdClient * 47) % 99 AS NVARCHAR(2)), 2)
        + N'-' + RIGHT(N'00' + CAST((IdClient * 71) % 99 AS NVARCHAR(2)), 2)
    ),
    Agence = COALESCE(Agence, Ville)
WHERE Telephone IS NULL OR Agence IS NULL;
GO

-- 4. Création de la table rh.Employes (données personnelles et sensibles RGPD)
IF OBJECT_ID(N'rh.Employes', N'U') IS NULL
BEGIN
    CREATE TABLE rh.Employes (
        IdEmploye    INT IDENTITY(1,1) PRIMARY KEY,
        Nom          NVARCHAR(80)   NOT NULL,
        Prenom       NVARCHAR(80)   NOT NULL,
        Email        NVARCHAR(150)  UNIQUE NOT NULL,
        Telephone    NVARCHAR(25)   NOT NULL,
        Agence       NVARCHAR(40)   NOT NULL,
        Poste        NVARCHAR(80)   NOT NULL,
        SalaireBrut  DECIMAL(10,2)  NOT NULL,
        IBAN         NVARCHAR(34)   NOT NULL,
        NumSecu      NVARCHAR(20)   NOT NULL,
        DateEmbauche DATE           NOT NULL
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM rh.Employes)
BEGIN
    INSERT INTO rh.Employes (Nom, Prenom, Email, Telephone, Agence, Poste, SalaireBrut, IBAN, NumSecu, DateEmbauche)
    VALUES
        (N'Martin',    N'Alice',    N'alice.martin@epsishop.fr',    N'06-11-22-33-44', N'Paris',    N'Directrice RH',       58000.00, N'FR7630006000011234567890189', N'2-85-04-75-114-023', '2019-03-01'),
        (N'Bernard',   N'Lucas',    N'lucas.bernard@epsishop.fr',   N'06-22-33-44-55', N'Lyon',     N'Commercial Senior',   44500.00, N'FR7630004000031234567890143', N'1-91-07-69-123-045', '2020-09-15'),
        (N'Dubois',    N'Camille',  N'camille.dubois@epsishop.fr',  N'06-33-44-55-66', N'Nantes',   N'Commerciale',         38000.00, N'FR7610278000051234567890112', N'2-94-11-44-109-087', '2021-02-10'),
        (N'Thomas',    N'Hugo',     N'hugo.thomas@epsishop.fr',     N'06-44-55-66-77', N'Bordeaux', N'Technicien Support',  33500.00, N'FR7620041000071234567890198', N'1-96-02-33-063-019', '2022-05-02'),
        (N'Robert',    N'Chloé',    N'chloe.robert@epsishop.fr',    N'06-55-66-77-88', N'Lille',    N'Commerciale',         39500.00, N'FR7630003000091234567890176', N'2-93-08-59-350-054', '2021-06-21'),
        (N'Richard',   N'Nathan',   N'nathan.richard@epsishop.fr',  N'06-66-77-88-99', N'Paris',    N'DBA SQL Server',      52000.00, N'FR7630006000111234567890155', N'1-89-01-75-112-031', '2018-11-12'),
        (N'Petit',     N'Léa',      N'lea.petit@epsishop.fr',       N'06-12-23-34-45', N'Lyon',     N'Gestionnaire Paie',   41000.00, N'FR7630004000131234567890122', N'2-92-05-69-266-078', '2020-01-06'),
        (N'Durand',    N'Enzo',     N'enzo.durand@epsishop.fr',     N'06-23-34-45-56', N'Nantes',   N'Technicien Support',  32000.00, N'FR7610278000151234567890164', N'1-98-09-44-109-092', '2023-04-03'),
        (N'Leroy',     N'Manon',    N'manon.leroy@epsishop.fr',     N'06-34-45-56-67', N'Bordeaux', N'Commerciale Senior',  46000.00, N'FR7620041000171234567890131', N'2-90-12-33-063-011', '2019-10-14'),
        (N'Moreau',    N'Théo',     N'theo.moreau@epsishop.fr',     N'06-45-56-67-78', N'Lille',    N'Auditeur Interne',    49000.00, N'FR7630003000191234567890148', N'1-88-03-59-350-066', '2020-07-01'),
        (N'Simon',     N'Inès',     N'ines.simon@epsishop.fr',      N'06-56-67-78-89', N'Paris',    N'Commerciale',         42000.00, N'FR7630006000211234567890119', N'2-95-06-75-115-042', '2022-01-17'),
        (N'Laurent',   N'Maxime',   N'maxime.laurent@epsishop.fr',  N'06-67-78-89-90', N'Lyon',     N'Technicien Support',  34000.00, N'FR7630004000231234567890187', N'1-97-10-69-123-029', '2023-09-04'),
        (N'Lefebvre',  N'Sarah',    N'sarah.lefebvre@epsishop.fr',  N'06-78-89-90-12', N'Nantes',   N'Responsable Agence',  54000.00, N'FR7610278000251234567890173', N'2-86-04-44-109-015', '2018-05-14'),
        (N'Michel',    N'Tom',      N'tom.michel@epsishop.fr',      N'06-89-90-12-23', N'Bordeaux', N'Commercial',          37500.00, N'FR7620041000271234567890140', N'1-95-07-33-063-084', '2022-11-07'),
        (N'Garcia',    N'Clara',    N'clara.garcia@epsishop.fr',    N'06-90-12-23-34', N'Lille',    N'Chargée RH',          39000.00, N'FR7630003000291234567890105', N'2-93-02-59-350-037', '2021-08-30');
END
GO

-- 5. Table de journalisation pour les Triggers DDL (Séance 2)
IF OBJECT_ID(N'audit_secu.JournalDDL', N'U') IS NULL
BEGIN
    CREATE TABLE audit_secu.JournalDDL (
        IdLog          INT IDENTITY(1,1) PRIMARY KEY,
        DateEvenement  DATETIME2      NOT NULL DEFAULT SYSDATETIME(),
        TypeEvenement  NVARCHAR(100)  NOT NULL,
        LoginName      NVARCHAR(128)  NOT NULL,
        UserName       NVARCHAR(128)  NOT NULL,
        NomObjet       NVARCHAR(256)  NULL,
        CommandeTSQL   NVARCHAR(MAX)  NULL
    );
END
GO

-- 6. Vérification finale
SELECT N'metier.Clients' AS TableCible, COUNT(*) AS NbLignes FROM metier.Clients
UNION ALL
SELECT N'rh.Employes', COUNT(*) FROM rh.Employes
UNION ALL
SELECT N'audit_secu.JournalDDL', COUNT(*) FROM audit_secu.JournalDDL;
GO
