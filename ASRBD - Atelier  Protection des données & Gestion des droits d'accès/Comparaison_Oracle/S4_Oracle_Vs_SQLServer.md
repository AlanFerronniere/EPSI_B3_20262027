# Comparaison S4 : Monitoring et Audit

## SQL Server vs Oracle

### 1. Vues de performance
- **SQL Server** : Vues de gestion dynamique (**DMV**) commençant par `sys.dm_`. 
- **Oracle** : Vues dynamiques de performance commençant par **`V$`** (ex: `V$SESSION`, `V$SQL`, `V$TRANSACTION`).

### 2. Audit de sécurité
- **SQL Server** : **SQL Server Audit**. Permet de cibler des actions précises et d'écrire dans des fichiers ou l'Event Log.
- **Oracle** : **Unified Auditing** (depuis la 12c). Centralise tous les types d'audit (standard, privilèges, Fine-Grained Auditing). Les logs sont stockés dans une table sécurisée (`AUDSYS`).

### 3. Traçage en temps réel
- **SQL Server** : **Extended Events (XEvents)**. Très léger, remplace l'ancien SQL Profiler.
- **Oracle** : **SQL Trace** et fichiers **Alert Log**. L'outil graphique équivalent est le *Cloud Control* (anciennement Enterprise Manager).

### 4. Fine-Grained Auditing (FGA)
- **SQL Server** : Nécessite une configuration d'audit de base de données spécifique.
- **Oracle** : Très puissant. Permet de déclencher un audit uniquement si une condition est remplie (ex: auditer `SELECT` sur `Salaires` uniquement si le montant est > 10 000€).

> [!INFO] **Alertes**
> SQL Server utilise l'**Agent SQL** pour les alertes. Oracle utilise **Oracle Scheduler** ou des mécanismes de notification basés sur des événements système (After Servererror Triggers).
