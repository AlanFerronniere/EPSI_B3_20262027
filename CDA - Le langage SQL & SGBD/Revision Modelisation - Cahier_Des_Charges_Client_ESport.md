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

# CORRECTION

```mermaid
classDiagram
    class Jeu {
        +int IdJeu
        +string Nom
        +string Editeur
        +int FormatEquipe
    }

    class Joueur {
        +int IdJoueur
        +string Pseudo
        +string Email
        +string Pays
        +datetime DateInscription
        +bool EstBanni
    }

    class Equipe {
        +int IdEquipe
        +string Nom
        +string Tag
        +date DateCreation
        +int IdCapitaine
    }

    class MembreEquipe {
        +int IdMembre
        +string RoleInGame
        +date DateEntree
        +date DateSortie
    }

    class Tournoi {
        +int IdTournoi
        +string Nom
        +date DateDebut
        +date DateFin
        +decimal CashprizeTotal
        +string Statut
    }

    class InscriptionTournoi {
        +datetime DateInscription
        +string StatutValidation
        +int Seed
    }

    class Sponsor {
        +int IdSponsor
        +string Nom
        +string Secteur
        +string ContactEmail
    }

    class SponsoringTournoi {
        +decimal MontantContribution
        +date DateContrat
    }

    class Match {
        +int IdMatch
        +string Round
        +datetime DateHeurePrevue
        +int ScoreA
        +int ScoreB
        +string Statut
    }

    class StatJoueurMatch {
        +int Kills
        +int Deaths
        +int Assists
        +bool EstMVP
    }

    class Sanction {
        +int IdSanction
        +string Motif
        +date DateDebut
        +date DateFin
    }

    class Payout {
        +int IdPayout
        +int ClassementFinal
        +decimal MontantVerse
        +datetime DateVersement
    }

    Jeu "1" --> "0..*" Tournoi : concerne
    Joueur "1" --> "0..*" Equipe : est capitaine
    Joueur "1" --> "0..*" MembreEquipe : appartient
    Equipe "1" --> "1..*" MembreEquipe : regroupe
    Equipe "1" --> "0..*" InscriptionTournoi : s'inscrit
    Tournoi "1" --> "0..*" InscriptionTournoi : recoit
    Sponsor "1" --> "0..*" SponsoringTournoi : finance
    Tournoi "1" --> "0..*" SponsoringTournoi : est finance
    Tournoi "1" *-- "0..*" Match : contient
    Equipe "1" --> "0..*" Match : joue en A
    Equipe "1" --> "0..*" Match : joue en B
    Equipe "0..1" <-- "0..*" Match : remporte
    Match "1" *-- "0..*" StatJoueurMatch : detaille
    Joueur "1" --> "0..*" StatJoueurMatch : realise
    Joueur "1" --> "0..*" Sanction : subit
    Tournoi "0..1" <-- "0..*" Sanction : s'applique a
    Tournoi "1" *-- "0..*" Payout : distribue
    Equipe "1" --> "0..*" Payout : percoit
```

