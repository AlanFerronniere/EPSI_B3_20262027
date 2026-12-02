# Comparaison S7 : Row-Level Security (RLS)

## SQL Server vs Oracle

### 1. Terminologie
- **SQL Server** : **Row-Level Security (RLS)**. Introduit en 2016.
- **Oracle** : **Virtual Private Database (VPD)** ou **Fine-Grained Access Control**. Existe depuis la version 8i.

### 2. Mécanisme de mise en œuvre
- **SQL Server** : On crée une fonction de prédicat (Inline TVF) et on l'attache via une `SECURITY POLICY`. Le moteur injecte automatiquement le filtre dans le plan d'exécution.
- **Oracle** : On crée une fonction dans un package qui renvoie une chaîne de caractères (la clause `WHERE`). On l'attache via le package système `DBMS_RLS.ADD_POLICY`.

### 3. Contextes de session
- **SQL Server** : Utilise `USER_NAME()`, `SUSER_SNAME()` ou le `SESSION_CONTEXT` (clé-valeur).
- **Oracle** : Utilise les **Application Contexts** (`SYS_CONTEXT`). Ils sont extrêmement optimisés et permettent de stocker des attributs métier (ex: `ID_SERVICE`) dès la connexion de l'utilisateur.

### 4. Capacités avancées
- **SQL Server** : Filtrage simple (SELECT) ou blocage (INSERT/UPDATE).
- **Oracle VPD** : Permet le **Column-level VPD**. On peut choisir de masquer la ligne entière ou seulement de mettre à NULL les colonnes sensibles si la condition n'est pas remplie, tout en laissant voir le reste de la ligne.

> [!IMPORTANT] **Performance**
> Le VPD d'Oracle est réputé pour son impact quasi nul sur les performances grâce à la mise en cache des prédicats. Le RLS de SQL Server est performant mais nécessite une attention particulière sur l'indexation des colonnes utilisées dans la fonction de prédicat.
