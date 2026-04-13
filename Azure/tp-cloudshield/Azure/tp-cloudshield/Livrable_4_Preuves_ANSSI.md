# Livrable 4 — Preuves de Conformité ANSSI
## Projet Cloud Shield — FinTech Global

| | |
|---|---|
| **Projet** | Cloud Shield — Sécurisation Landing Zone Azure |
| **Auteur** | Yann EYHEREGARAY |
| **Date** | 13 avril 2026 |
| **Environnement** | Azure — RG-Yann.EYHEREGARAY (West Europe) |

---

## Preuve 1 — Micro-segmentation Zero Trust (R19)
### NSG Rules — Politique Deny All + Allow explicite



> ![alt text](image.png)



>![alt text](image-1.png)

**Explication :** Les NSG appliquent un modèle Zero Trust — tout est bloqué par défaut (Deny-All-Inbound priorité 4096), seuls les flux explicitement autorisés passent (Allow-WAF-Inbound, Allow-Web-to-App:8443, Allow-App-to-DB:3306).

---

## Preuve 2 — ASG Micro-segmentation (R19)
### Application Security Groups — Groupes identitaires



> ![alt text](image-2.png)
![alt text](image-3.png)
![alt text](image-4.png)

**Explication :** Les ASG permettent de définir les règles NSG par rôle (Web, App, DB) au lieu d'adresses IP statiques, garantissant l'élasticité sans modifier les règles (Exigence 3c).

---

## Preuve 3 — Forced Tunneling via Firewall (R22)
### Route Tables — UDR 0.0.0.0/0 → Azure Firewall


![alt text](image-5.png)

**Explication :** Tout le trafic sortant des Spokes est redirigé vers l'Azure Firewall (10.0.1.4) via une UDR (User Defined Route). Le Firewall applique ensuite ses règles de filtrage.

---

## Preuve 4 — Règles Azure Firewall (R22)
### Filtrage egress en liste blanche



> ![alt text](image-7.png)

>![alt text](image-6.png)

**Explication :** Seules les mises à jour OS (ubuntu.com, microsoft.com) sont autorisées en sortie. Tout le reste est bloqué par la règle Deny-All-Egress (priorité 1000).

---

## Preuve 5 — WAF OWASP 3.2 en mode Prevention (R23)
### Application Gateway WAF v2


> ![alt text](image-8.png)

**Explication :** Le WAF protège les flux entrants (Exigence 4a) contre les attaques web (SQLi, XSS, CSRF) en mode Prevention — les requêtes malveillantes sont bloquées activement, pas juste détectées.

---

## Preuve 6 — Private Endpoint + DNS Privé (R24)
### Sanctuarisation des services PaaS


> ![alt text](image-9.png)



> ![alt text](image-10.png)

**Explication :** Le Storage Account n'a aucun endpoint public. L'accès se fait uniquement via Private Endpoint (IP 10.3.4.4) dans le subnet Snet-PrivEnd. La résolution DNS interne redirige vers l'IP privée au lieu de l'IP publique.

---

## Preuve 7 — Azure Bastion — Administration sécurisée (R28)
### Réseau d'administration dédié



> ![alt text](image-11.png)

**Explication :** Azure Bastion est le seul point d'accès SSH aux VMs. Aucune VM n'a d'IP publique — l'administration se fait via le navigateur à travers le portail Azure, éliminant l'exposition de ports SSH sur Internet.

---

## Preuve 8 — VPN Gateway IPsec/IKEv2 (R21, R25)
### Chiffrement des flux en transit vers Lyon


>![alt text](image-12.png)


**Explication :** Le tunnel VPN Site-to-Site utilise IPsec/IKEv2 avec AES-256 et SHA-256, conforme aux recommandations ANSSI pour la sécurité en transit. Le PFS (Perfect Forward Secrecy) garantit qu'une compromission de clé ne compromet pas les sessions passées.

---

## Preuve 9 — Hub & Spoke avec Gateway Transit (Exigence 1)
### VNet Peering bidirectionnel


> ![alt text](image-13.png)

**Explication :** La topologie Hub & Spoke centralise tous les services réseau (Firewall, VPN, Bastion, WAF) dans le Hub. Les Spokes (Prod, Dev/QA, PreProd) sont isolés entre eux et communiquent uniquement via le Hub. Le Gateway Transit permet aux Spokes d'utiliser la VPN Gateway du Hub.

---

## Preuve 10 — Journalisation centralisée (R36)
### Log Analytics + Diagnostics Firewall


![alt text](image-14.png)



**Explication :** Tous les logs du Firewall (règles applicatives L7 et réseau L3-L4) sont envoyés au Log Analytics Workspace pour centraliser la traçabilité. En production, la rétention serait de 365 jours (PCI-DSS).

