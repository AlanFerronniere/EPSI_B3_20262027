# 01 — Cadre légal, Gouvernance et Triptyque DIC

## 1. La protection des données personnelles : Loi Informatique et Libertés & RGPD

En France, la protection des données repose sur la **Loi Informatique et Libertés** (1978, régulièrement mise à jour) et surtout sur le **RGPD** (Règlement Général sur la Protection des Données, applicable depuis mai 2018 dans toute l'Union européenne).

Pour le DBA, le RGPD fait passer le métier de simple « gestionnaire de données » à **garant technique de la vie privée**. Le principe de **Privacy by Design** (et *Security by Default*) impose d'intégrer la sécurité dès la conception du schéma, des rôles et des stockages — pas en rustine après un incident.

### Concepts clés pour le DBA
- **Donnée personnelle vs Donnée sensible** :
  - *Donnée personnelle* : toute information permettant d'identifier directement ou indirectement une personne physique (nom, prénom, email, téléphone, adresse IP, identifiant client).
  - *Donnée sensible* (Art. 9 RGPD) ou à fort impact : santé, biométrie, opinions politiques/religieuses, numéro de sécurité sociale (NIR), coordonnées bancaires (IBAN). Elles imposent des mesures renforcées (chiffrement, isolation stricte, audit).
- **Registre des traitements & Data Discovery** : le DBA doit savoir **où** se trouvent les données personnelles (quelles bases, quels schémas, quelles colonnes) et pour quelle durée de conservation elles sont stockées.
- **Anonymisation vs Pseudonymisation** :
  - *Pseudonymisation* (ex. masquage dynamique DDM, clés de substitution) : la donnée est transformée mais reste réversible avec une information complémentaire. **Le RGPD s'applique toujours.**
  - *Anonymisation* : transformation **irréversible** rendant toute ré-identification impossible. **Le RGPD ne s'applique plus** (idéal pour les jeux de données de test, préproduction ou statistiques).
- **Droit à l'effacement (Art. 17)** : techniquement délicat dans une base relationnelle où supprimer un client casserait l'intégrité référentielle (`FOREIGN KEY` sur les factures/commandes, qui doivent parfois être conservées 10 ans légalement). On privilégie généralement la **purge/anonymisation des colonnes nominatives** (`Nom = 'ANONYMISE'`, `Email = NULL`, `Telephone = NULL`) plutôt qu'un `DELETE` brutal.

---

## 2. La CNIL et la gestion des violations de données

La **CNIL** (Commission Nationale de l'Informatique et des Libertés) est l'autorité de contrôle française. Elle dispose de pouvoirs d'accompagnement, de contrôle (sur place ou sur pièces) et de **sanction** (jusqu'à **20 M€ ou 4 % du chiffre d'affaires mondial**, le montant le plus élevé étant retenu).

- **Analyse d'Impact relative à la Protection des Données (AIPD / DPIA)** : obligatoire pour tout traitement susceptible d'engendrer un risque élevé pour les droits et libertés (données de santé, surveillance à grande échelle, profilage). Le DBA y évalue les risques techniques : accès non autorisé, fuite de sauvegardes, altération de données.
- **Notification de violation de données (Art. 33 & 34)** :
  - Délai maximal de **72 heures** auprès de la CNIL à compter de la prise de connaissance de l'incident.
  - Information des personnes concernées **dans les meilleurs délais** si le risque est élevé (ex. fuite d'IBAN ou de mots de passe en clair).
  - **Rôle clé du DBA** : fournir le rapport technique factuel grâce aux journaux d'audit — périmètre exact, tables touchées, volume de lignes exposées, compte compromis et mesures de remédiation.

---

## 3. La protection des données dans le monde

Une base de données hébergée dans le cloud ou accédée par des filiales/sous-traitants internationaux ne dépend pas uniquement du droit européen :

| Zone / Cadre | Règlementation majeure | Impact concret pour le DBA / Architecte |
| :--- | :--- | :--- |
| **Union européenne** | **RGPD** | Standard le plus strict au monde ; s'applique à toute entreprise ciblant des résidents européens (extraterritorialité). |
| **États-Unis** | **CLOUD Act** (fédéral) & **CCPA/CPRA** (Californie) | Pas de loi fédérale unique équivalente au RGPD. Le **CLOUD Act** autorise la justice américaine à exiger l'accès aux données hébergées par des fournisseurs US, même si les serveurs sont physiquement en Europe. |
| **Chine** | **PIPL** (*Personal Information Protection Law*) | Forte exigence de **localisation des données** sur le territoire chinois et contrôles stricts sur les exports. |
| **Transferts hors UE** | **Décisions d'adéquation** (ex. *EU-US Data Privacy Framework*), **CCT** (Clauses Contractuelles Types) | Avant de répliquer une base ou d'externaliser des backups hors UE, vérifier le cadre juridique et chiffrer avec maîtrise des clés en Europe (*BYOK / HYOK*). |

---

## 4. Cadre réglementaire cybersécurité : LPM et NIS 2

Au-delà de la vie privée (RGPD), l'État et l'Europe imposent des exigences de **résilience** et de **souveraineté** aux infrastructures critiques.

### A. La LPM (Loi de Programmation Militaire)
Elle encadre les **OIV (Opérateurs d'Importance Vitale)** et leurs **SIIV (Systèmes d'Information d'Importance Vitale)** (énergie, transports, santé critique, finance, défense).
- **Obligations** : règles de sécurité contraignantes (arrêtés sectoriels), détection d'incidents obligatoire, cloisonnement réseau strict (pas d'exposition Internet), audits possibles par l'**ANSSI**.

### B. La Directive NIS 2 (*Network and Information Security 2*)
Souvent qualifiée de « RGPD de la cybersécurité », elle élargit massivement le périmètre à des milliers d'organisations :
- **Entités Essentielles (EE)** et **Entités Importantes (EI)** (santé, industrie, agroalimentaire, numérique, gestion des déchets, prestataires IT/infogérance).
- **Responsabilité des dirigeants** : la direction peut être tenue personnellement responsable en cas de négligence avérée.
- **Sécurité de la chaîne d'approvisionnement** : valider les outils tiers, drivers, connecteurs et scripts exécutés sur les SGBD.
- **Notification stricte en cas d'incident significatif** :
  - **Alerte précoce sous 24 heures** ;
  - **Notification d'incident sous 72 heures** ;
  - **Rapport final sous 1 mois**.

---

## 5. Le triptyque DIC et la Défense en Profondeur

Toute politique de sécurité repose sur trois piliers fondamentaux (**DIC**), parfois complétés par la **Traçabilité / Preuve (DICT)** :

### A. Disponibilité (*Availability*)
Le service et les données doivent rester accessibles aux utilisateurs légitimes selon les SLA définis.
- **Menaces** : saturation disque (fichiers de logs non tronqués), requêtes malveillantes ou non optimisées (DoS applicatif), ransomware, panne matérielle.
- **Défenses SQL Server** : sauvegardes/PRA testés (`BDOE633`), haute disponibilité (*Always On*), quotas disque, *Resource Governor*, supervision.

### B. Intégrité (*Integrity*)
Les données doivent rester exactes, cohérentes et non altérées sans autorisation.
- **Menaces** : injection SQL, `UPDATE`/`DELETE` sans clause `WHERE`, suppression accidentelle de table (`DROP TABLE`), élévation de privilèges.
- **Défenses SQL Server** : moindre privilège (RBAC), schémas dédiés, procédures stockées/vues, contraintes (`CHECK`, `FK`), **Triggers DDL** de protection.

### C. Confidentialité (*Confidentiality*)
Seules les personnes et applications explicitement autorisées peuvent lire les données.
- **Menaces** : force brute sur `sa`, interception réseau (Man-in-the-Middle), vol de fichiers `.mdf`/`.bak`, accès trop large d'un utilisateur ou d'un administrateur système.
- **Défenses SQL Server** : **TLS** (en transit), **TDE** (au repos), **Always Encrypted**, **DDM**, **RLS**, RBAC strict.

> [!IMPORTANT] La Défense en Profondeur (*Defense in Depth*)
> Ne reposez jamais la sécurité d'une base sur une seule barrière. Si le pare-feu réseau est contourné, l'authentification SQL doit tenir. Si un compte applicatif est compromis, le moindre privilège (RBAC/RLS) limite la fuite. Si un fichier de sauvegarde est volé sur le stockage, le chiffrement TDE le rend inexploitable.

---

## 6. De la PSSI aux règles techniques sur SQL Server

La **PSSI (Politique de Sécurité du Système d'Information)** d'une entreprise fixe le cadre organisationnel et technique. Sur SQL Server (sous Linux comme sous Windows), elle se traduit concrètement par :
1. **Identités & moindre privilège** : pas de comptes partagés, pas de `db_owner` par confort, désactivation ou protection stricte de `sa`, mots de passe robustes (`CHECK_POLICY = ON`).
2. **Cloisonnement** : séparation des données par schémas métiers (`metier`, `rh`, `audit_secu`), accès contrôlés via des rôles.
3. **Protection des données** : chiffrement en transit (**TLS**) et au repos (**TDE** + sauvegarde sécurisée des clés hors serveur), masquage (**DDM**) et filtrage par ligne (**RLS**) pour les données sensibles.
4. **Traçabilité & Durcissement** : **SQL Server Audit** actif sur les échecs de connexion et les tables sensibles, désactivation des fonctions dangereuses (`xp_cmdshell`, `CLR`), pare-feu OS (`ufw`) filtrant le port `1433`.
