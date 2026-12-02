# Comparaison S5 : Chiffrement des données

## SQL Server vs Oracle

### 1. Chiffrement au repos (TDE)
- **SQL Server** : Chiffre la base entière. Nécessite une hiérarchie de clés (SMK, DMK, Certificat).
- **Oracle** : **Transparent Data Encryption (TDE)**. Nécessite un **Oracle Wallet** (ou Keystore). On peut chiffrer soit un **Tablespace** entier, soit une **Colonne** spécifique.

### 2. Chiffrement de bout en bout
- **SQL Server** : **Always Encrypted**. La clé est côté client, le DBA ne voit jamais la donnée en clair.
- **Oracle** : **Data Redaction** ou **Oracle Database Vault**. Database Vault est une option payante très puissante qui empêche même l'utilisateur `SYS` (le super-admin) de voir les données métier sans autorisation explicite.

### 3. Masquage des données
- **SQL Server** : **Dynamic Data Masking (DDM)**. Simple fonction de masquage au moment du `SELECT`.
- **Oracle** : **Oracle Data Redaction**. Plus avancé, permet de masquer selon l'adresse IP, le nom de l'application cliente ou d'autres contextes de session sans changer les données stockées.

### 4. Communication réseau
- **SQL Server** : SSL/TLS via certificats Windows.
- **Oracle** : **Oracle Native Network Encryption** (historique) ou SSL/TLS via Oracle Wallet.

> [!DANGER] **Gestion des clés**
> Sous SQL Server, si vous perdez le certificat `master`, vous perdez la base. Sous Oracle, si vous perdez le fichier `ewallet.p12` (ou son mot de passe), vos données chiffrées sont irrécupérables.
