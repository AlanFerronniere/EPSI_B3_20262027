# 05 — TP1 : Mise en place du RBAC et isolation des données sur `ERP_Epsi`

> [!INFO] Objectifs du TP (Séance 1 — ~1 h 30)
> - Mettre en œuvre le principe du **moindre privilège** sur la base `ERP_Epsi` (VMs Debian 13 / SQL Server 2025).
> - Structurer les accès en **Logins → Users → Rôles métiers → Permissions par schéma/objet**.
> - Valider l'isolation des données par des tests concrets (`EXECUTE AS USER` / `REVERT`).
> - Mettre en pratique la différence `DENY` vs `REVOKE` et le **chaînage de propriété** via une vue.
>
> **Outils :** rédigez tous vos scripts en **T-SQL** dans un fichier `.sql` sous **VS Code (extension MSSQL)** ou via `sqlcmd`. Appuyez-vous sur les exemples génériques des fiches [[02-Instance_Logins_et_Roles_Serveur|02]], [[03-Base_Utilisateurs_et_Roles_BDD|03]] et [[04-Schemas_et_Permissions|04]] pour adapter vos commandes à `ERP_Epsi`.

---

## Prérequis : extension de la base `ERP_Epsi`

1. Récupérez le script [init_Secu_ERP_Epsi.sql](init_Secu_ERP_Epsi.sql) et exécutez-le sur votre VM Debian 13 (en `sa` depuis VS Code ou avec `sqlcmd`) :
   ```bash
   sqlcmd -S localhost -U sa -P 'VotreMotDePasse' -C -i init_Secu_ERP_Epsi.sql
   ```
2. Vérifiez que la base `ERP_Epsi` contient bien :
   - Le schéma `metier` avec la table `metier.Clients` enrichie des colonnes `Telephone` et `Agence` ;
   - Le schéma `rh` avec la table `rh.Employes` (15 employés contenant des données sensibles : `SalaireBrut`, `IBAN`, `NumSecu`) ;
   - Le schéma `audit_secu` avec la table `audit_secu.JournalDDL`.

---

## Contexte métier : EpsiShop

L'entreprise **EpsiShop** exploite la base `ERP_Epsi`. Jusqu'ici, tout le monde se connectait avec un compte trop privilégié. Dans le cadre de sa mise en conformité **RGPD**, la DSI vous demande de cloisonner les accès selon **4 profils métiers** :

| Profil | Login & User | Rôle BDD | Périmètre autorisé |
| :--- | :--- | :--- | :--- |
| **Ressources Humaines** | `Login_RH` / `User_RH` | `Role_RH` | Lecture, insertion et mise à jour sur le schéma `rh` ; **aucune suppression** (`DELETE` interdit) ; aucun accès aux tables `metier`. |
| **Commercial** | `Login_Commercial` / `User_Commercial` | `Role_Commercial` | Lecture, insertion et mise à jour sur le schéma `metier` ; aucun accès aux schémas `rh` et `audit_secu`. |
| **Support Client** | `Login_Support` / `User_Support` | `Role_Support` | Lecture seule (`SELECT`) sur le schéma `metier` uniquement. |
| **Auditeur Interne** | `Login_Auditeur` / `User_Auditeur` | `Role_Auditeur` | Lecture seule sur toute la base (`metier`, `rh`, `audit_secu`) + droit `VIEW DATABASE STATE` pour consulter les DMVs de diagnostic ; aucune écriture autorisée. |

---

## Exercice 1 — Provisionnement des Logins et Users

1. Créez les **4 logins SQL** (`Login_RH`, `Login_Commercial`, `Login_Support`, `Login_Auditeur`) avec des mots de passe robustes, `CHECK_POLICY = ON`, et `ERP_Epsi` comme base par défaut.
2. Dans la base `ERP_Epsi`, mappez chaque login à son utilisateur dédié (`User_RH`, `User_Commercial`, `User_Support`, `User_Auditeur`).
3. Exécutez une requête sur les vues système (`sys.server_principals` / `sys.database_principals`) pour vérifier que les 4 logins et les 4 utilisateurs existent bien et sont actifs.

---

## Exercice 2 — Rôles métiers et Moindre Privilège

1. Créez les **4 rôles personnalisés** dans `ERP_Epsi` (`Role_RH`, `Role_Commercial`, `Role_Support`, `Role_Auditeur`) et ajoutez chaque utilisateur dans son rôle.
2. Attribuez les permissions exactes décrites dans le tableau ci-dessus en utilisant des permissions **au niveau schéma** (et au niveau base pour `VIEW DATABASE STATE`).
3. Vérifiez que l'utilisateur `guest` n'a **pas** le droit `CONNECT` sur `ERP_Epsi`.
4. Affichez un récapitulatif des permissions explicites de la base via `sys.database_permissions`.

---

## Exercice 3 — Campagne de tests (`EXECUTE AS USER`)

Sans ouvrir de nouvelle connexion, utilisez `EXECUTE AS USER` / `REVERT` pour **prouver** que votre matrice de droits fonctionne :

1. **En tant que `User_RH`** :
   - Un `SELECT TOP 5 * FROM rh.Employes;` doit **réussir**.
   - Un `DELETE FROM rh.Employes WHERE IdEmploye = 1;` doit **échouer**.
   - Un `SELECT TOP 5 * FROM metier.Clients;` doit **échouer**.
2. **En tant que `User_Commercial`** :
   - Un `SELECT TOP 5 * FROM metier.Clients;` doit **réussir**.
   - Un `SELECT TOP 5 * FROM rh.Employes;` doit **échouer**.
3. **En tant que `User_Support`** :
   - Un `SELECT TOP 5 * FROM metier.Clients;` doit **réussir**.
   - Un `UPDATE metier.Clients SET Ville = N'Test' WHERE IdClient = 1;` doit **échouer**.
4. **En tant que `User_Auditeur`** :
   - La lecture de `rh.Employes`, `metier.Clients` et d'une DMV de base (ex. `sys.dm_db_file_space_usage` ou `sys.dm_tran_locks`) doit **réussir**.
   - Un `UPDATE` sur `rh.Employes` doit **échouer**.

---

## Exercice 4 — Mise en pratique `DENY` vs `REVOKE`

Un collaborateur du Support (`User_Support`) a temporairement été ajouté au rôle `Role_Commercial` pour un dépannage, mais la direction interdit formellement à `User_Support` de modifier la table `metier.Clients`.

1. Ajoutez temporairement `User_Support` au rôle `Role_Commercial`.
2. Vérifiez qu'un simple `REVOKE UPDATE ON SCHEMA::metier FROM User_Support;` **ne suffit pas** à le bloquer (il hérite toujours du droit via `Role_Commercial`).
3. Appliquez un `DENY` ciblé sur `User_Support` pour bloquer `UPDATE` sur `metier.Clients`, et prouvez via `EXECUTE AS USER = 'User_Support'` qu'il est bloqué.
4. Nettoyez ensuite la situation (retirez le `DENY` et retirez `User_Support` du rôle `Role_Commercial`).

---

## Exercice 5 — Chaînage de propriété (*Ownership Chaining*)

Le Support et les Commerciaux ont besoin de consulter l'**annuaire interne** des employés (Nom, Prénom, Email, Téléphone, Agence, Poste), mais il est **strictement interdit** qu'ils accèdent aux salaires, IBAN ou numéros de sécurité sociale (`rh.Employes`).

1. Créez une vue `metier.v_AnnuaireEmployes` (appartenant à `dbo`, comme `rh.Employes`) qui n'expose que les 6 colonnes autorisées.
2. Vérifiez qu'en tant que `User_Support` et `User_Commercial` :
   - `SELECT * FROM metier.v_AnnuaireEmployes;` **fonctionne** (grâce au droit sur le schéma `metier` et au chaînage de propriété) ;
   - `SELECT * FROM rh.Employes;` reste **bloqué**.

---

> [!IMPORTANT] Pour la Séance 2 (15 décembre)
> Conservez précieusement votre script `.sql` du TP1 et laissez vos logins/rôles en place sur votre VM `ERP_Epsi` : la Séance 2 (DDM, RLS, TDE, Audit, Triggers DDL et Cas Pratique évalué) s'appuiera directement sur cette base et ces profils !
