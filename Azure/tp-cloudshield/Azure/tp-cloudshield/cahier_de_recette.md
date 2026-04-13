# Cahier de Recette — Projet Cloud Shield
## FinTech Global — Landing Zone Azure Sécurisée

| | |
|---|---|
| **Projet** | Cloud Shield — Sécurisation de la Landing Zone Azure |
| **Client** | FinTech Global |
| **Auteur** | Yann EYHEREGARAY |
| **Date** | 13 avril 2026 |
| **Environnement** | Azure — RG-Yann.EYHEREGARAY (West Europe) |
| **IaC** | Terraform v1.14.0 — azurerm ~> 3.80 |

---

## 1. Périmètre de la recette

Ce cahier de recette valide le bon fonctionnement de l'infrastructure Cloud Shield déployée via Terraform, conformément au Document d'Architecture Technique (DAT) et aux exigences ANSSI.

### Infrastructure déployée

| Composant | Ressource Azure | IP / Nom | Statut |
|---|---|---|---|
| Hub VNet | cloudshield-vnet-hub | 10.0.0.0/16 | ✅ Déployé |
| Spoke Prod | cloudshield-vnet-spoke-prod | 10.3.0.0/16 | ✅ Déployé |
| Spoke Dev/QA | cloudshield-vnet-spoke-devqa | 10.1.0.0/16 | ✅ Déployé |
| Spoke PreProd | cloudshield-vnet-spoke-preprod | 10.2.0.0/16 | ✅ Déployé |
| Azure Firewall | cloudshield-fw | Priv: 10.0.1.4 / Pub: 20.160.147.121 | ✅ Succeeded |
| App Gateway WAF v2 | cloudshield-appgw | Pub: 20.23.245.77 | ✅ Déployé |
| VPN Gateway | cloudshield-vpngw | Pub: 20.76.49.101 (VpnGw1AZ) | ✅ Déployé |
| Azure Bastion | cloudshield-bastion | Basic SKU | ✅ Déployé |
| VM Web | cloudshield-vm-web | 10.3.1.4 (Snet-Web) | ✅ Running |
| VM App | cloudshield-vm-app | 10.3.2.4 (Snet-App) | ✅ Running |
| VM DB | cloudshield-vm-db | 10.3.3.4 (Snet-DB) | ✅ Running |
| Storage Account | fintechbackupsdfbd52 | Private EP: 10.3.4.4 | ✅ Déployé |
| Log Analytics | cloudshield-law | Rétention 30j | ✅ Déployé |
| NSG Web / App / DB | cloudshield-nsg-prod-* | Zero Trust | ✅ Déployé |
| ASG Web / App / DB | cloudshield-asg-* | Micro-segmentation | ✅ Déployé |
| Route Tables (×3) | cloudshield-rt-spoke-* | UDR → 10.0.1.4 | ✅ Déployé |
| VNet Peerings (×6) | peer-hub-to-* / peer-*-to-hub | Gateway Transit | ✅ Connected |

---

## 2. Validation Terraform (IaC)

| Test | Commande | Résultat |
|---|---|---|
| Validation syntaxique | `terraform validate` | ✅ `Success! The configuration is valid.` |
| Plan de conformité | `terraform plan` | ✅ `No changes. Infrastructure is up-to-date.` |
| Ressources dans le state | `terraform state list` | ✅ 74+ ressources trackées |

---

## 3. Tests de micro-segmentation — Depuis VM-Web (10.3.1.4)

> Accès via Azure Bastion → cloudshield-vm-web
> Utilisateur : admincloudshield

### T-WEB-01 : Ping VM-DB (10.3.3.4) → BLOQUÉ

| | |
|---|---|
| **Commande** | `ping 10.3.3.4 -c 4` |
| **Résultat attendu** | 100% packet loss |
| **Résultat obtenu** | `4 packets transmitted, 0 received, 100% packet loss, time 3085ms` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Segmentation réseau |
| **Composant validé** | NSG `Deny-Web-to-DB` (priorité 200, Outbound) |

### T-WEB-02 : SSH VM-DB (10.3.3.4) → BLOQUÉ

| | |
|---|---|
| **Commande** | `ssh admincloudshield@10.3.3.4 -o ConnectTimeout=5` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `ssh: connect to host 10.3.3.4 port 22: Connection timed out` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Mouvement latéral impossible |
| **Composant validé** | NSG `Deny-Web-to-DB` (tout protocole, tout port) |

### T-WEB-03 : Ping VM-App (10.3.2.4) → BLOQUÉ (ICMP non autorisé)

| | |
|---|---|
| **Commande** | `ping 10.3.2.4 -c 4` |
| **Résultat attendu** | 100% packet loss |
| **Résultat obtenu** | `4 packets transmitted, 0 received, 100% packet loss, time 3089ms` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Seul TCP 8443 autorisé |
| **Composant validé** | NSG `Allow-Web-to-App` autorise uniquement TCP 8443 |

### T-WEB-04 : TCP VM-App port 8443 → AUTORISÉ (flux légitime)

| | |
|---|---|
| **Commande** | `nc -zv -w 5 10.3.2.4 8443` |
| **Résultat attendu** | Connection refused (port ouvert au niveau NSG mais pas de service) |
| **Résultat obtenu** | `nc: connect to 10.3.2.4 port 8443 (tcp) failed: Connection refused` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Flux autorisé explicitement |
| **Explication** | « Connection refused » = le paquet TCP a traversé le NSG et atteint la VM-App. La VM refuse car aucun service n'écoute sur 8443. Preuve que le NSG autorise bien ce flux. |

### T-WEB-05 : TCP VM-App port 22 → BLOQUÉ (seul 8443 passe)

| | |
|---|---|
| **Commande** | `nc -zv -w 5 10.3.2.4 22` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `nc: connect to 10.3.2.4 port 22 (tcp) timed out: Operation now in progress` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Granularité par port |
| **Composant validé** | NSG n'autorise que TCP 8443 en outbound Web→App |

### T-WEB-06 : Accès Internet → BLOQUÉ (filtrage egress)

| | |
|---|---|
| **Commande** | `curl -m 5 https://google.com` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `curl: (28) Failed to connect to google.com port 443 after 2706 ms: Connection timed out` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R22 — Filtrage des flux sortants |
| **Composant validé** | UDR 0.0.0.0/0 → Azure Firewall (10.0.1.4) + Règle `Deny-All-Egress` |

### T-WEB-07 : Pas d'IP publique exposée

| | |
|---|---|
| **Commande** | `curl -m 5 http://ifconfig.me` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `curl: (28) Failed to connect to ifconfig.me port 80 after 2703 ms: Connection timed out` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R24, R28 — Aucune IP publique sur les VMs |
| **Composant validé** | NIC sans IP publique + Bastion comme seul point d'accès |

### T-WEB-08 : Résolution DNS privée du Storage Account

| | |
|---|---|
| **Commande** | `nslookup fintechbackupsdfbd52.blob.core.windows.net` |
| **Résultat attendu** | Résolution vers IP privée 10.3.4.4 |
| **Résultat obtenu** | `fintechbackupsdfbd52.privatelink.blob.core.windows.net → Address: 10.3.4.4` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R24 — Sanctuarisation des services PaaS |
| **Composant validé** | Private Endpoint + Private DNS Zone `privatelink.blob.core.windows.net` |

---

## 4. Tests de micro-segmentation — Depuis VM-DB (10.3.3.4)

> Accès via Azure Bastion → cloudshield-vm-db

### T-DB-01 : Ping VM-Web (10.3.1.4) → BLOQUÉ

| | |
|---|---|
| **Commande** | `ping 10.3.1.4 -c 4` |
| **Résultat attendu** | 100% packet loss |
| **Résultat obtenu** | `4 packets transmitted, 0 received, 100% packet loss, time 3065ms` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — DB totalement isolée |
| **Composant validé** | NSG `Deny-DB-to-Web` (priorité 100, Outbound) |

### T-DB-02 : Ping VM-App (10.3.2.4) → BLOQUÉ

| | |
|---|---|
| **Commande** | `ping 10.3.2.4 -c 4` |
| **Résultat attendu** | 100% packet loss |
| **Résultat obtenu** | `4 packets transmitted, 0 received, 100% packet loss, time 3103ms` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — DB ne contacte aucun tier |
| **Composant validé** | NSG `Deny-DB-to-App` (priorité 200, Outbound) |

### T-DB-03 : SSH VM-Web (10.3.1.4) → BLOQUÉ

| | |
|---|---|
| **Commande** | `ssh admincloudshield@10.3.1.4 -o ConnectTimeout=5` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `ssh: connect to host 10.3.1.4 port 22: Connection timed out` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Mouvement latéral DB→Web impossible |

### T-DB-04 : Accès Internet → BLOQUÉ

| | |
|---|---|
| **Commande** | `curl -m 5 https://google.com` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `curl: (28) Failed to connect to google.com port 443 after 2710 ms: Connection timed out` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R22 — Filtrage egress |

---

## 5. Tests de micro-segmentation — Depuis VM-App (10.3.2.4)

> Accès via Azure Bastion → cloudshield-vm-app

### T-APP-01 : TCP VM-DB port 3306 → AUTORISÉ (flux légitime App→DB)

| | |
|---|---|
| **Commande** | `nc -zv -w 5 10.3.3.4 3306` |
| **Résultat attendu** | Connection refused (NSG autorise mais pas de MySQL installé) |
| **Résultat obtenu** | `nc: connect to 10.3.3.4 port 3306 (tcp) failed: Connection refused` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Flux légitime App→DB |
| **Explication** | « Connection refused » = le paquet a traversé le NSG. Pas de MySQL car c'est un PoC réseau. |

### T-APP-02 : SSH VM-Web (10.3.1.4) → BLOQUÉ

| | |
|---|---|
| **Commande** | `ssh admincloudshield@10.3.1.4 -o ConnectTimeout=5` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `ssh: connect to host 10.3.1.4 port 22: Connection timed out` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R19 — Pas d'initiation de connexion inverse |
| **Composant validé** | NSG `Deny-App-to-Web` (priorité 200, Outbound) |

### T-APP-03 : Accès Internet → BLOQUÉ

| | |
|---|---|
| **Commande** | `curl -m 5 https://google.com` |
| **Résultat attendu** | Connection timed out |
| **Résultat obtenu** | `curl: (28) Failed to connect to google.com port 443 after 2705 ms: Connection timed out` |
| **Verdict** | ✅ **PASS** |
| **Règle ANSSI** | R22 — Filtrage egress |

---

## 6. Vérifications Azure CLI — Configuration des composants

### T-CLI-01 : État des VMs

```
az vm list -g RG-Yann.EYHEREGARAY -d --query "[].{name:name,powerState:powerState}" -o table

Name                PowerState
------------------  ------------
cloudshield-vm-app  VM running
cloudshield-vm-db   VM running
cloudshield-vm-web  VM running
```
**Verdict :** ✅ **PASS** — 3 VMs opérationnelles

### T-CLI-02 : NSG — Règles Zero Trust

```json
NSG cloudshield-nsg-prod-web :
  ├─ Allow-WAF-Inbound      (Inbound, prio 100)   → Flux WAF autorisé
  ├─ Allow-Bastion-SSH       (Inbound, prio 110)   → Administration sécurisée
  ├─ Deny-All-Inbound        (Inbound, prio 4096)  → Deny all par défaut
  ├─ Allow-Web-to-App        (Outbound, prio 100)  → Seul flux sortant autorisé
  ├─ Deny-Web-to-DB          (Outbound, prio 200)  → Isolation Web↛DB
  └─ Deny-Internet-Outbound  (Outbound, prio 4000) → Pas d'Internet direct

NSG cloudshield-nsg-prod-app :
  ├─ Allow-Web-to-App        (Inbound, prio 100)   → Flux Web→App autorisé
  ├─ Allow-Bastion-SSH       (Inbound, prio 110)   → Administration sécurisée
  ├─ Deny-All-Inbound        (Inbound, prio 4096)  → Deny all par défaut
  ├─ Allow-App-to-DB         (Outbound, prio 100)  → Seul flux sortant autorisé
  ├─ Deny-App-to-Web         (Outbound, prio 200)  → Pas de connexion inverse
  └─ Deny-Internet-Outbound  (Outbound, prio 4000) → Pas d'Internet direct

NSG cloudshield-nsg-prod-db :
  ├─ Allow-App-to-DB         (Inbound, prio 100)   → Seul flux entrant autorisé
  ├─ Allow-Bastion-SSH       (Inbound, prio 110)   → Administration sécurisée
  ├─ Deny-All-Inbound        (Inbound, prio 4096)  → Deny all par défaut
  ├─ Deny-DB-to-Web          (Outbound, prio 100)  → DB ne contacte pas Web
  ├─ Deny-DB-to-App          (Outbound, prio 200)  → DB ne contacte pas App
  └─ Deny-Internet-Outbound  (Outbound, prio 4000) → Pas d'Internet direct
```
**Verdict :** ✅ **PASS** — Modèle Zero Trust validé (R19)

### T-CLI-03 : Route Tables — Forced Tunneling

```
3 Route Tables avec UDR identique :
  cloudshield-rt-spoke-prod    → Route-to-Firewall : 0.0.0.0/0 → 10.0.1.4
  cloudshield-rt-spoke-devqa   → Route-to-Firewall : 0.0.0.0/0 → 10.0.1.4
  cloudshield-rt-spoke-preprod → Route-to-Firewall : 0.0.0.0/0 → 10.0.1.4
```
**Verdict :** ✅ **PASS** — Tout le trafic sortant passe par le Firewall (R22)

### T-CLI-04 : Azure Firewall

```
Name            ProvisioningState
--------------  -------------------
cloudshield-fw  Succeeded
```
**Verdict :** ✅ **PASS** — Firewall opérationnel

### T-CLI-05 : Application Gateway WAF v2

```
Name               Sku     WafEnabled    FirewallMode
-----------------  ------  ------------  --------------
cloudshield-appgw  WAF_v2  True          Prevention
```
**Verdict :** ✅ **PASS** — WAF activé en mode Prevention, OWASP 3.2 (R23)

### T-CLI-06 : VPN Gateway — Politique IPsec/IKEv2

```json
{
  "name": "cloudshield-vpn-lyon",
  "status": "NotConnected",
  "ipsecPolicies": {
    "ipsecEncryption": "AES256",
    "ipsecIntegrity": "SHA256",
    "ikeEncryption": "AES256",
    "ikeIntegrity": "SHA256",
    "dhGroup": "DHGroup14",
    "pfsGroup": "PFS2048",
    "saLifeTimeSeconds": 3600
  }
}
```
**Verdict :** ✅ **PASS** — Politique IPsec conforme ANSSI (R21, R25)
> **Note :** Status "NotConnected" est normal — l'IP du boîtier Lyon (1.2.3.4) est simulée pour le PoC.

### T-CLI-07 : Private Endpoint

```
Name                    Subnet
----------------------  .../cloudshield-vnet-spoke-prod/subnets/Snet-PrivEnd
```
**Verdict :** ✅ **PASS** — Private Endpoint dans le bon subnet (R24)

### T-CLI-08 : VNet Peerings — Gateway Transit

```
Name                 State      GatewayTransit
-------------------  ---------  ----------------
peer-hub-to-prod     Connected  True
peer-hub-to-devqa    Connected  True
peer-hub-to-preprod  Connected  True
```
**Verdict :** ✅ **PASS** — Hub & Spoke fonctionnel avec Gateway Transit (Exigence 1)

---

## 7. Synthèse de conformité ANSSI

| Règle ANSSI | Description | Test(s) | Verdict |
|---|---|---|---|
| **R8** | Comptes nominatifs (pas root) | admincloudshield | ✅ |
| **R19** | Segmentation réseau / Micro-segmentation | T-WEB-01 à 05, T-DB-01 à 03, T-APP-01 à 02 | ✅ |
| **R21** | Chiffrement des flux en transit | T-CLI-06 (IPsec AES-256) | ✅ |
| **R22** | Filtrage des flux sortants | T-WEB-06, T-DB-04, T-APP-03 | ✅ |
| **R23** | Filtrage applicatif (WAF) | T-CLI-05 (OWASP 3.2, Prevention) | ✅ |
| **R24** | Pas d'exposition publique des données | T-WEB-07, T-WEB-08, T-CLI-07 | ✅ |
| **R25** | IPsec fort (AES-256, SHA-256, DH14) | T-CLI-06 | ✅ |
| **R28** | Administration par réseau dédié (Bastion) | Accès unique via Bastion | ✅ |
| **R36** | Journalisation centralisée | Log Analytics + diagnostics Firewall | ✅ |

---

## 8. Résultat global

| Catégorie | Total | Passés | Échoués |
|---|---|---|---|
| Tests VM-Web | 8 | 8 | 0 |
| Tests VM-DB | 4 | 4 | 0 |
| Tests VM-App | 3 | 3 | 0 |
| Vérifications CLI | 8 | 8 | 0 |
| **TOTAL** | **23** | **23** | **0** |

### ✅ RECETTE VALIDÉE — 23/23 tests passés

L'infrastructure Cloud Shield est conforme au DAT et aux exigences ANSSI.
