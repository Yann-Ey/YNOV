# TP Azure - Architecture Cloud & Zero Trust
## Réponses aux questions théoriques

---

## Phase 1 - Fondations Réseau

**Pourquoi le Spoke-Data ne peut-il pas communiquer directement avec le Spoke-Prod sans passer par le Hub ? Quel principe du Zero Trust cela applique-t-il ?**

Le VNet Peering n'est **pas transitif** : Spoke-Data est peered avec le Hub, et Hub est peered avec Spoke-Prod, mais il n'existe **aucun peering direct** entre Spoke-Data et Spoke-Prod. Le trafic doit obligatoirement transiter par le Hub, et donc traverser l'Azure Firewall central.

**Principe Zero Trust appliqué** : *"Never trust, always verify"* — chaque flux inter-segment est inspecté par le Firewall central avant d'être autorisé. Aucune communication latérale implicite n'est possible entre les Spokes (principe de **moindre privilège réseau** et **micro-segmentation**). Cela empêche tout mouvement latéral d'un attaquant qui aurait compromis un Spoke.

---

## Phase 2 - Hybridation IPsec (VPN BGP)

**Pourquoi BGP est préféré à une route statique dans un contexte d'hybridation Active/Active ?**

Dans une configuration Active/Active avec deux tunnels IPsec, une route statique présente des limitations critiques :

- **Pas de détection de panne** : si un tunnel tombe, la route statique reste en place et le trafic est blackholé jusqu'à intervention manuelle
- **Pas d'équilibrage de charge** : une route statique pointe vers un seul chemin

BGP apporte les avantages suivants :
- **Convergence automatique** : détecte la panne d'un tunnel via les keepalives BGP et retire immédiatement la route du tunnel défaillant
- **Basculement automatique** sur le tunnel disponible sans intervention humaine
- **Advertisement dynamique** des nouveaux sous-réseaux sans reconfiguration manuelle de chaque équipement
- **Métriques et politiques de routage** : possibilité de préférer un chemin via AS-PATH prepend ou MED

Vérification dans la table de routage du Hub : la route `10.10.0.0/16` (réseau OnPrem) doit apparaître avec le next-hop BGP de la passerelle OnPrem (AS 65002), preuve que BGP a bien annoncé ce réseau via le tunnel IPsec.

---

## Phase 3 - Zero Trust & Micro-segmentation

**Pourquoi la connexion vm-web → vm-db est refusée ? Quelle règle NSG la bloque ? Quelle règle ANSSI justifie cette isolation ?**

**Connexion refusée car** : vm-web appartient à `asg-web`. Or `nsg-db` (attaché à SubnetDB) n'autorise en entrée que le trafic provenant de `asg-app` sur le port 5432.

**Règle NSG qui bloque** : `Deny-All-Inbound` (priorité 4000) sur `nsg-db`. Même si vm-web tentait un ping (ICMP) ou une connexion sur n'importe quel port, cette règle bloque tout ce qui ne correspond pas aux règles d'autorisation précédentes.

**Règle ANSSI justifiant l'isolation** :
- **Règle R32** du Guide ANSSI sur la sécurité des réseaux : *"Cloisonner les réseaux par niveau de sensibilité"*
- Le SubnetDB est un CDE (Cardholder Data Environment) PCI-DSS — seule la couche applicative directe (App Tier) peut y accéder
- Cela empêche tout mouvement latéral depuis la zone Web vers la base de données

---

## Phase 4 - Accès Sécurisé (Azure Bastion)

**Vérification : aucune règle NSG n'autorise SSH (port 22) depuis Internet sur vm-web**

Dans `nsg-web`, les règles inbound définies sont :
- Priorité 100 : Allow HTTPS (443) depuis Internet → asg-web
- Priorité 200 : Allow TCP 8080 depuis asg-app → asg-web
- Priorité 300 : Allow GatewayManager 65200-65535 (App Gateway)
- Priorité 310 : Allow AzureLoadBalancer
- Priorité 4000 : **Deny All Inbound**

**Aucune règle n'autorise le port 22 depuis Internet.** La connexion SSH vers vm-web passe exclusivement par Azure Bastion via HTTPS (443) depuis le portail Azure — le port 22 ne traverse jamais Internet. C'est l'implémentation du principe Zero Trust pour l'accès d'administration (Out-Of-Band management).

---

## Phase 5 - Routage Forcé & Inspection L7

**Le next-hop 0.0.0.0/0 pointe-t-il vers l'IP du Firewall ? Expliquez l'écart entre le routage système Azure et les UDR.**

Oui. Dans les Effective Routes de vm-app, on observe :

| Préfixe | Type | Next Hop |
|---|---|---|
| 0.0.0.0/0 | User (UDR) | 10.0.0.4 (Azure Firewall) |
| 10.1.0.0/16 | VNet Local | — |
| 10.0.0.0/16 | VNet Peering | — |
| 10.2.0.0/16 | VNet Peering | — |

**Écart entre routage système Azure et UDR** :

- **Routage système par défaut** : Azure crée automatiquement des routes pour le VNet local, les VNets peerés et une route 0.0.0.0/0 vers Internet. Ce routage est optimisé pour la connectivité directe.
- **UDR (User-Defined Routes)** : ont la **priorité maximale** et écrasent les routes système. La route `0.0.0.0/0 → VirtualAppliance (10.0.0.4)` force tout le trafic sortant à transiter par l'Azure Firewall pour inspection L7, filtrage FQDN et logging — indépendamment de la destination.

Sans UDR, une VM Spoke sortirait directement sur Internet sans inspection. Avec l'UDR, elle passe obligatoirement par le Firewall qui applique les règles applicatives (whitelist FQDN).

---

## Phase 6 - Sanctuarisation du PaaS (Private Endpoints)

**Pourquoi l'IP retournée par nslookup doit être privée ? Pourquoi est-ce critique pour ANSSI et RGPD ?**

Sans Private Endpoint :
```
nslookup stzerotrust.blob.core.windows.net
→ 20.150.x.x  (IP publique Microsoft)
```
Le trafic vers le Storage Account traverserait **Internet public**.

Avec Private Endpoint :
```
nslookup stzerotrust.blob.core.windows.net
→ 10.2.1.x  (IP privée dans SubnetDB)
```
La zone DNS privée `privatelink.blob.core.windows.net` résout le FQDN vers l'IP privée du Private Endpoint. Le trafic reste sur le **backbone privé Microsoft**, sans jamais sortir sur Internet.

**Pourquoi c'est critique :**

- **ANSSI Règle R67** (*Cloisonnement des flux*) : les données sensibles ne doivent jamais transiter par un réseau public, même chiffré — risque d'interception, de logging par des tiers, d'exposition à des attaques on-path
- **RGPD Article 32** : obligation de mettre en œuvre des mesures techniques assurant la confidentialité et l'intégrité des données personnelles — le transit par Internet public constitue un risque non maîtrisé
- **PCI-DSS Exigence 1.3** : interdiction de tout flux direct entre le CDE (données de carte) et Internet

---

## Phase 8 - Architecture 3-Tiers HA et WAF

**Schéma de l'architecture complète avec flux annotés**

```
                        Internet
                            │
                     HTTPS 443 / HTTP 80
                            │
                    ┌───────▼────────┐
                    │ App Gateway v2  │  ← WAF OWASP 3.2 Prevention
                    │   (SubnetWeb)   │    (SQLi, XSS, RFI bloqués)
                    └───────┬────────┘
                            │ HTTP 80
                    ┌───────▼────────┐
                    │    vm-web       │  ← asg-web
                    │  (SubnetWeb)    │    NSG-web : Allow 443, Allow 8080/asg-app
                    └───────┬────────┘    Deny All inbound P4000
                            │ TCP 8080
                    ┌───────▼────────┐
                    │    vm-app       │  ← asg-app
                    │  (SubnetApp)    │    UDR → Firewall (tout trafic sortant)
                    └───────┬────────┘
                            │ TCP 5432
                    ┌───────▼────────┐
                    │ Azure Firewall  │  ← Inspection L4/L7
                    │ (AzureFWSubnet) │    Rule: Allow 10.1.2.0/24 → 10.2.1.0/24:5432
                    └───────┬────────┘    FQDN filter: *.ubuntu.com, *.windowsupdate.com
                            │ TCP 5432
                    ┌───────▼────────┐
                    │    vm-db        │  ← asg-db
                    │  (SubnetDB)     │    NSG-db : Allow 5432/asg-app only
                    └────────────────┘    Deny Internet outbound
                                          Deny All inbound P4000

Accès administration :
Admin → HTTPS 443 → Azure Bastion → SSH/RDP privé → VMs (aucun port ouvert sur Internet)
```

**Tableau des flux avec règles normatives :**

| Flux | Protocole/Port | Composant de sécurité | Règle normative |
|---|---|---|---|
| Internet → App Gateway | HTTPS 443 | WAF OWASP 3.2 (Prevention) | PCI-DSS Req. 6.6 — Protection des applications web |
| App Gateway → vm-web | HTTP 80 | NSG-web (asg-web) | ANSSI R32 — Cloisonnement par niveau |
| vm-web → vm-app | TCP 8080 | NSG-web (source asg-app) | ANSSI R32 — Moindre privilège |
| vm-app → Azure Firewall | Tout | UDR (route forcée) | ANSSI R67 — Inspection du trafic sortant |
| Firewall → vm-db | TCP 5432 | Azure Firewall L4 + NSG-db | PCI-DSS Req. 1.3 — Isolation du CDE |
| vm-db → Internet | Bloqué | NSG-db Outbound Deny | ANSSI R67 + PCI-DSS Req. 1.3 |
| Admin → VMs | HTTPS 443 | Azure Bastion (no SSH/Internet) | ANSSI R28 — Réseau d'admin OOB |
| Spoke → mises à jour | HTTPS 443 | Firewall FQDN whitelist | ANSSI R67 — Contrôle des flux sortants |
| Storage/SQL access | Privé (PE) | Private Endpoint + DNS privé | RGPD Art.32 + ANSSI R67 |
