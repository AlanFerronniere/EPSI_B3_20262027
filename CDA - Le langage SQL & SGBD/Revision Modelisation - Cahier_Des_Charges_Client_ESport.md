# Cahier des Charges Client — Plateforme « EPSINK Arena »

> **Commanditaire :** Association EPSINK Arena  
> **Objet :** Conception, développement et hébergement sécurisé de la base de données centrale d'une plateforme de tournois E-Sport  
> **Document à destination des équipes projet (profils Développement & Infrastructure)**

---

## 1. Présentation du besoin

L'association **EPSINK Arena** organise tout au long de l'année des tournois E-Sport étudiants et amateurs sur plusieurs jeux compétitifs (*Rocket League*, *Valorant*, *League of Legends*, etc.).

Aujourd'hui, la gestion des équipes, des inscriptions, des scores et des récompenses se fait via des tableurs dispersés, ce qui entraîne des erreurs d'effectifs, des litiges sur les scores et des risques de fuite de données personnelles.

Nous souhaitons donc mettre en place une **base de données centralisée, fiable et sécurisée**, capable de supporter notre future application web, les outils de nos arbitres et nos suivis financiers.

---

## 2. Règles métier à respecter

### 2.1. Jeux, joueurs et équipes
- **Jeux :** Chaque jeu géré sur la plateforme possède un nom unique, un éditeur et un **format d'équipe** (le nombre exact de joueurs titulaires requis pour participer, par exemple 1 pour un jeu solo, 3 pour *Rocket League*, 5 pour *Valorant* ou *League of Legends*). On a donc un 
- **Joueurs :** Un joueur s'inscrit avec un pseudo unique, une adresse e-mail unique, son pays et sa date d'inscription. Un joueur peut être banni définitivement de la plateforme en cas de comportement grave.
- **Équipes :** Une équipe possède un nom unique, un tag court unique (6 caractères maximum), une date de création et un **capitaine** désigné parmi les joueurs.
- **Appartenance et transferts :**
  - Une équipe regroupe plusieurs joueurs, et un joueur peut changer d'équipe au cours de sa carrière.
  - On doit conserver l'historique des passages d'un joueur dans chaque équipe (rôle occupé en jeu (pendant un match donc) comme *IGL*, *Support*, *Entry*, date d'entrée et éventuelle date de sortie).
  - **Règle stricte :** Un joueur ne peut être actif que dans **une seule équipe à la fois**. Lorsqu'un joueur est transféré vers une nouvelle équipe, son passage précédent doit être clôturé automatiquement.

### 2.2. Tournois, inscriptions et sponsoring
- **Tournois :** Un tournoi porte sur un jeu précis, se déroule entre une date de début et une date de fin cohérentes, et dispose d'une dotation financière globale (*cashprize*). Il suit un cycle de vie précis : *Planifié*, *Inscriptions ouvertes*, *En cours*, *Terminé* ou *Annulé*.
- **Inscriptions :**
  - Une équipe ne peut s'inscrire qu'une seule fois à un même tournoi.
  - Son inscription comporte une date, un statut de validation (*En attente*, *Validée*, *Refusée*) et éventuellement un numéro de tête de série (*seed*).
  - **Règle stricte :** Une équipe ne peut être inscrite que si les inscriptions du tournoi sont ouvertes et si elle dispose d'au moins autant de joueurs actifs et éligibles que le format requis par le jeu.
- **Sponsors :** Des entreprises partenaires (nom unique, secteur d'activité, e-mail de contact) peuvent financer un ou plusieurs tournois. Un tournoi peut être soutenu par plusieurs sponsors, chacun contribuant pour un montant positif à une date de contrat donnée.

### 2.3. Matchs, statistiques et modération
- **Matchs :**
  - Un match appartient à un tournoi, correspond à un tour de compétition (ex. *Quart de finale*, *Demi-finale*, *Finale*) et a une date/heure prévue.
  - Il oppose obligatoirement **plusieurs équipes distinctes** avec leurs scores respectifs (positifs ou nuls) et un statut (*Planifié*, *En cours*, *Terminé*).
  - Pour clôturer un match, il ne peut pas y avoir d'égalité : le vainqueur est automatiquement déterminé à la clôture.
- **Statistiques individuelles :** Pour chaque match, on peut désigner le *MVP*.
- **Sanctions disciplinaires :** Un joueur peut recevoir une sanction (avec un motif, une date de début et une date de fin éventuelle si elle n'est pas permanente), à l'échelle de toute la plateforme. Tout joueur banni ou sous le coup d'une sanction active pendant les dates d'un tournoi est considéré comme **inéligible** pour ce tournoi.

### 2.4. Distribution des gains (*Cashprize*)
- À l'issue d'un tournoi, des gains sont versés aux équipes selon leur classement final, avec le montant et la date de versement.
- Une équipe ne peut recevoir qu'un seul versement par tournoi.
- **Règle stricte :** Le cumul des montants versés pour un tournoi ne doit jamais dépasser le cashprize total annoncé pour ce tournoi.

---

## 3. Besoins fonctionnels attendus

Pour garantir la cohérence des données, la logique métier doit être portée directement par le système de base de données :

1. **Consultations et indicateurs prêts à l'emploi :**
   - **Profil public d'un joueur :** pseudo, pays, équipe actuelle éventuelle, nombre de matchs joués et nombre de titres MVP — **sans jamais exposer son adresse e-mail ni son statut de bannissement**.
   - **Classement d'un tournoi :** pour chaque équipe validée, nombre de matchs joués, victoires, défaites, points marqués et points encaissés.
   - **Bilan financier d'un tournoi :** comparaison entre le cashprize annoncé, le total financé par les sponsors, le total déjà versé et le reste à verser.
   - **Historique récent d'une équipe :** pouvoir consulter rapidement les *N* derniers matchs terminés d'une équipe (adversaire, score, victoire/défaite).
   - **Vérification d'éligibilité :** pouvoir lister les joueurs actifs et non sanctionnés d'une équipe pour un tournoi donné.

2. **Opérations métier sécurisées (tout ou rien) :**
   - Inscrire une équipe à un tournoi (avec contrôle du statut du tournoi, de l'absence de doublon et de l'effectif éligible).
   - Transférer un joueur vers une nouvelle équipe (clôture de l'ancienne appartenance et création de la nouvelle en une seule opération indivisible).
   - Clôturer un match (validation des scores, désignation du vainqueur et passage au statut *Terminé*).
   - Verser un gain à une équipe (contrôle du plafond de cashprize).

---

## 4. Exigences d'hébergement, de continuité et de sécurité

La plateforme doit être hébergée sur notre infrastructure virtualisée (**Proxmox**) et répondre aux exigences suivantes :

- **Hébergement & Réseau :**
  - Déploiement d'un serveur dédié accessible uniquement depuis les postes et réseaux autorisés (pare-feu configuré, flux chiffrés).
- **Continuité d'activité & Sauvegardes :**
  - Aucune perte de données tolérée en cas de panne ou d'erreur humaine.
  - Mise en place d'une stratégie de sauvegarde régulière permettant de **restaurer l'état de la base à un instant précis** juste avant un incident.
  - Une démonstration de restauration après incident simulé devra prouver que le plan de reprise fonctionne.
- **Cloisonnement et sécurité des accès :**
  - Les comptes d'administration par défaut doivent être sécurisés/désactivés.
  - Trois profils d'accès distincts doivent être mis en place selon le **principe du moindre privilège** :
    1. **Application web publique :** ne doit jamais pouvoir lire ou modifier directement les données brutes (notamment les e-mails des joueurs) ; elle doit uniquement passer par les consultations publiques et les opérations métier autorisées.
    2. **Staff d'arbitrage :** peut consulter les classements et les traces d'audit, et exécuter l'opération de clôture des matchs.
    3. **Analyste / Reporting :** accès en lecture seule uniquement aux bilans et classements synthétiques, sans accès aux données personnelles.

---

## 5. Livrables attendus

- Un dossier de conception (modèle conceptuel et relationnel répondant à l'ensemble des règles métier).
- L'ensemble des scripts de création, de peuplement (jeu de données réaliste), d'opérations métier et de sécurisation.
- La documentation d'architecture système/réseau, la procédure de sauvegarde/restauration et le compte-rendu de test de reprise après incident.
- Une recette croisée démontrant que les accès de l'application web fonctionnent comme prévu tout en bloquant tout accès direct aux données sensibles.
