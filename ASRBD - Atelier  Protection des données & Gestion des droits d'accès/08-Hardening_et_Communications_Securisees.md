> [!ABSTRACT] **Comparaison Oracle** : [[S8_Oracle_Vs_SQLServer]]

# 08 — Hardening SQL/Linux et Communications Sécurisées

Le **Hardening** (durcissement) consiste à réduire au strict minimum la **surface d'attaque** du moteur SQL Server et du système d'exploitation hôte (Debian 13), tout en sécurisant les flux réseau et l'authentification.

---

## 1. Compte de service et isolation OS (Linux vs Windows)

Un moteur de base de données ne doit **jamais** s'exécuter avec les privilèges `root` (Linux) ou `Administrator` (Windows) : en cas de faille applicative ou d'injection, l'attaquant prendrait le contrôle total de la machine.

- **Sous Linux (Debian 13)** : le service `mssql-server` s'exécute sous un compte système dédié non-privilégié : **`mssql`** (sans shell interactif).
  - Les répertoires sensibles (`/var/opt/mssql/data`, `/var/opt/mssql/keys`, `/var/opt/mssql/audit`, `/var/opt/mssql/tls`) doivent appartenir à `mssql:mssql` avec des permissions restrictives (`700` ou `750`, et `600` sur les clés privées).
- **Sous Windows / Active Directory** : bonne pratique équivalente via les **gMSA** (*Group Managed Service Accounts*), dont le mot de passe complexe est géré et renouvelé automatiquement par l'AD sans intervention humaine.

---

## 2. Réduction de la surface d'attaque SQL (*Surface Area Configuration*)

SQL Server intègre des fonctionnalités puissantes permettant d'interagir avec l'OS ou d'exécuter du code externe. Elles sont **désactivées par défaut** et doivent le rester sauf besoin métier strictement validé :

| Option (`sys.configurations`) | Risque principal | Valeur attendue |
| :--- | :--- | :---: |
| **`xp_cmdshell`** | Permet d'exécuter des commandes système directement depuis T-SQL. | `0` |
| **`clr enabled`** | Permet d'exécuter des assemblys .NET externes dans le moteur SQL. | `0` |
| **`Ole Automation Procedures`** | Manipulation d'objets COM (surface d'attaque Windows). | `0` |
| **`Ad Hoc Distributed Queries`** | Autorise `OPENROWSET` / `OPENDATASOURCE` vers des sources externes. | `0` |
| **`cross db ownership chaining`** | Chaînage de propriété entre bases différentes (risque d'élévation). | `0` |

### Audit de la surface d'attaque en T-SQL
```sql
SELECT
    name,
    value          AS ValeurConfiguree,
    value_in_use   AS ValeurActive,
    description
FROM sys.configurations
WHERE name IN (
    'xp_cmdshell',
    'clr enabled',
    'Ole Automation Procedures',
    'Ad Hoc Distributed Queries',
    'cross db ownership chaining',
    'remote admin connections'
)
ORDER BY name;
GO
```

Pour désactiver une option qui aurait été activée à tort :
```sql
EXEC sp_configure 'show advanced options', 1; RECONFIGURE;
EXEC sp_configure 'xp_cmdshell', 0;           RECONFIGURE;
EXEC sp_configure 'show advanced options', 0; RECONFIGURE;
GO
```

---

## 3. Sécurité réseau & pare-feu sous Debian 13

1. **Ne jamais exposer le port `1433` sur Internet** : seul le VLAN applicatif ou le bastion d'administration doit pouvoir joindre le serveur SQL.
2. **Pare-feu local (`ufw`)** sur Debian 13 :
   ```bash
   # Exemple : autoriser uniquement SSH et SQL Server depuis un sous-réseau précis
   sudo ufw default deny incoming
   sudo ufw allow from 192.168.10.0/24 to any port 22 proto tcp
   sudo ufw allow from 192.168.10.0/24 to any port 1433 proto tcp
   sudo ufw enable
   sudo ufw status verbose
   ```
3. **Changement du port par défaut (défense complémentaire)** :
   ```bash
   # Exemple : basculer SQL Server sur le port 14330 (nécessite redémarrage)
   sudo /opt/mssql/bin/mssql-conf set network.tcpport 14330
   sudo systemctl restart mssql-server
   ```
4. **Chiffrement TLS obligatoire** (`network.forceencryption = 1`, vu en [[06-Chiffrement_DDM_et_RLS|06]]).

---

## 4. Communications sécurisées & Authentification système (SSH, PAM, Kerberos)

> [!INFO] Lien avec le syllabus (Partie 2.4)
> Le syllabus de référence évoque *PAM, SASL et Oracle Solaris Secure Shell*. Sous **Debian 13 + SQL Server 2025**, les principes d'architecture sont strictement identiques :

### A. Administration sécurisée via SSH et Tunnel SSH
- **Durcissement SSH (`/etc/ssh/sshd_config`)** : désactiver la connexion `root` directe (`PermitRootLogin no`), privilégier l'authentification par clé SSH (`PubkeyAuthentication yes`), restreindre les utilisateurs autorisés (`AllowUsers`).
- **Tunnel SSH (*Port Forwarding*)** : permet à un DBA de se connecter à SQL Server depuis VS Code **sans jamais ouvrir le port `1433` sur le réseau** (SQL Server écoute uniquement sur `127.0.0.1` ou est filtré) :
  ```bash
  # Depuis le poste du DBA : redirige le port local 14330 vers le port 1433 de la VM via SSH
  ssh -L 14330:127.0.0.1:1433 utilisateur@<IP_VM_DEBIAN>
  ```
  Dans VS Code (extension MSSQL), il suffit alors de se connecter à `127.0.0.1,14330` : tout le trafic passe dans le tunnel SSH chiffré !

### B. Authentification centralisée : PAM, SSSD et Kerberos (AD)
- **PAM (*Pluggable Authentication Modules*)** : mécanisme Linux modulaire qui contrôle l'authentification des comptes OS (politiques de mots de passe, verrouillage après échecs avec `pam_faillock`, MFA).
- **SSSD & Kerberos (SASL/GSSAPI)** : permettent de joindre un serveur Debian 13 à un domaine **Active Directory**. SQL Server sous Linux utilise alors un fichier *keytab* Kerberos (`/var/opt/mssql/secrets/mssql.keytab`, configuré via `mssql-conf` / `adutil`) pour authentifier les utilisateurs en SSO Windows/AD sans stocker de mots de passe SQL locaux.
