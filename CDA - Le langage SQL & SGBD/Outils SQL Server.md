# Outils SQL Server

> [!TIP] Connexion sécurisée depuis les outils
> Lors de l'ajout de la connexion vers votre VM Debian 13 (`<IP_VM>,1433`), pensez à activer l'option **Trust Server Certificate** (`True`) si vous utilisez un certificat auto-signé sous Linux. En ligne de commande sur la VM, ajoutez le drapeau `-C` avec `sqlcmd` (`sqlcmd -S localhost -U sa -C`).

## VS Code (recommandé)

https://code.visualstudio.com/
- installation de base +
- installation de l'extension SQL Server (mssql) pour VS Code
	- dans VS Code, aller dans l'onglet des extensions (icône de carré avec un petit carré en haut à droite)
	- rechercher "SQL Ser ver" et installer l'extension "SQL Server (mssql)" de Microsoft
	- redémarrer VS Code si nécessaire

## SQL Server et SSMS

Un outil uniquement sous windows (mais qui peut se connecter à vos serveurs SQL Server linux)
L'outil s'adresse aux DBA
https://www.microsoft.com/fr-fr/sql-server/sql-server-downloads

## Azure Data Studio

Vous trouverez peut être dans vos recherche des mentions d'Azure Data Studio qui etait un outil de gestion de base de données multiplateforme développé par Microsoft. Il est abandonné au profit de VS Code avec l'extension SQL Server, mais il est toujours disponible.
https://learn.microsoft.com/en-us/sql/azure-data-studio/download-azure-data-studio

## Datagrip, DBeaver...

Il y a plusieurs autres outils qui peuvent sans problème se connecter à SQL Server pour y faire des requêtes.