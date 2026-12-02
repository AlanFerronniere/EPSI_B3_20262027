# Comparaison S8 : Hardening et Réduction de la Surface d'Attaque

## SQL Server vs Oracle

### 1. Comptes de service
- **SQL Server** : Utilisation recommandée des **gMSA** (Group Managed Service Accounts). Le mot de passe est géré par l'AD et n'est jamais connu du DBA.
- **Oracle** : Sous Linux, SQL Server tourne avec un compte utilisateur dédié (souvent `oracle`). Le hardening passe par la restriction des droits au niveau de l'OS via les groupes `oinstall` et `dba`.

### 2. Services réseau (Listener vs Browser)
- **SQL Server** : Le service **SQL Browser** (UDP 1434) aide à localiser les instances nommées. On le désactive souvent pour "cacher" l'instance.
- **Oracle** : Le **TNS Listener** (TCP 1521) est le point d'entrée unique. Sécuriser le Listener est vital : interdiction de l'enregistrement dynamique des instances (`dynamic_registration = off`) et mise en place d'une liste blanche d'IP (`TCP.INVITED_NODES`).

### 3. Fonctionnalités "Out-of-the-box"
- **SQL Server** : Beaucoup de fonctions dangereuses sont désactivées par défaut (Surface Area Configuration). On utilise `sp_configure` pour les activer (`xp_cmdshell`, `Ole Automation`).
- **Oracle** : Historiquement, Oracle installait beaucoup de composants par défaut (JVM, Multimedia, XML DB). Le hardening Oracle consiste à désinstaller ces options si elles sont inutiles et à révoquer les droits `EXECUTE` sur les packages sensibles accordés à `PUBLIC`.

### 4. Outils d'évaluation
- **SQL Server** : **Vulnerability Assessment** intégré à SSMS.
- **Oracle** : **DBSAT** (Database Security Assessment Tool). Un outil en ligne de commande qui génère un rapport HTML ultra-complet sur les failles de configuration, les utilisateurs aux privilèges excessifs et les correctifs manquants.

> [!TIP] **Principe de moindre privilège**
> Dans les deux systèmes, la règle d'or est de ne jamais faire tourner le service avec des droits d'administrateur local ou de domaine.
