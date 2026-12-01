# Projet IMS — Cœur IMS sur Kamailio (installation native)

**Auteur :** Mahamat Bokhit Moussa — M1 Télécommunications Multimédia, ESMT Dakar
**Encadrant :** Pr Boudal Niang — TP Réseaux Télécoms Multiservices (2026-2027)

Ce dépôt contient les fichiers de configuration et les scripts utilisés pour déployer un cœur IMS complet **sans Docker**, sur une seule machine Ubuntu 24.04 :
trois instances Kamailio (P-CSCF, I-CSCF, S-CSCF), un HSS (PyHSS), un DNS bind9, MariaDB et RTPEngine.
Il permet de reproduire le déploiement décrit dans le rapport, en suivant la fiche *HOWTO IMS Kamailio* du 11 novembre 2026.

---

## 1. Architecture

```
                 SIP 5060              SIP 4060               SIP 6060
  UE (SIPp) ───────────► P-CSCF ───────────► I-CSCF ───────────► S-CSCF
                           │                    │  Cx (UAR/LIR)     │  Cx (MAR/SAR)
                           │ ng 2223            └──────► HSS ◄──────┘
                           ▼                        (PyHSS, Diameter 3868)
                       RTPEngine
       DNS bind9 (A + SRV)  ·  MariaDB (bases pcscf, icscf, scscf)  ·  Redis (PyHSS)
```

| Élément | Rôle |
|---|---|
| P-CSCF | Premier point de contact SIP du terminal, relaie vers l'I-CSCF, pilote RTPEngine |
| I-CSCF | Point d'entrée du domaine, interroge le HSS (UAR) pour choisir le S-CSCF |
| S-CSCF | Enregistrement et authentification IMS-AKA (MAR, SAR), applique les iFC |
| HSS (PyHSS) | Base des abonnés et de leurs clés, répond en Diameter sur Cx |
| bind9 | Résout les noms des CSCF et publie les SRV qui mènent à l'I-CSCF |
| MariaDB | Contacts, dialogues et liste des S-CSCF |
| RTPEngine | Relais des flux RTP |

## 2. Environnement et plan d'adressage

| Élément | Valeur |
|---|---|
| Virtualisation | Oracle VirtualBox, carte en **accès par pont** |
| Système | Ubuntu Server 24.04 LTS — 4 vCPU / 8 Go / 40 Go |
| Adresse du serveur | **192.168.1.31/24** (fixe, passerelle 192.168.1.1, interface enp0s3) |
| Domaine IMS | `ims.mnc001.mcc001.3gppnetwork.org` (MCC 001, MNC 01) |
| Logiciels | Kamailio 6.1.6, PyHSS (API 2.0.2), bind9, MariaDB 10.11, Redis 7.0.15, RTPEngine 11.5.1.18 |
| Outils de test | SIPp, tshark, sngrep |

| Fonction | Logiciel | Port(s) | Nom DNS |
|---|---|---|---|
| P-CSCF | Kamailio (instance 1) | SIP 5060 UDP/TCP, Diameter 3871 | pcscf.ims.mnc001.mcc001.3gppnetwork.org |
| I-CSCF | Kamailio (instance 2) | SIP 4060 UDP/TCP, Diameter 3869 | icscf.ims… + SRV `_sip._udp.ims…` |
| S-CSCF | Kamailio (instance 3) | SIP 6060 UDP/TCP, Diameter 3870 | scscf.ims… |
| HSS | PyHSS | 3868 TCP (Diameter), 8080 (API) | hss.ims… |
| DNS | bind9 | 53 | — |
| Bases | MariaDB | 3306 | — |
| Relais média | RTPEngine | 2223 UDP (contrôle), 30000-40000 (RTP) | — |

## 3. Contenu du dépôt

```
Projet-IMS/
├── README.md
├── config/
│   ├── netplan/99-ims.yaml                    adresse fixe de la VM
│   ├── bind/                                  zone IMS, named.conf.local, named.conf.options
│   ├── systemd-resolved/ims.conf              la machine utilise bind9 pour le domaine IMS
│   ├── mariadb/                               déclaration du S-CSCF + comptes d'accès
│   ├── pyhss/                                 modifications de config.yaml
│   ├── kamailio/                              configurations P-CSCF, I-CSCF, S-CSCF
│   ├── rtpengine/                             modification de rtpengine.conf
│   └── systemd/                               kamailio-ims@.service, pyhss_*.service
├── scripts/
│   ├── ims.env                                variables (IP, domaine, chemins)
│   ├── 01_paquets.sh                          étape 1.1
│   ├── 02_kamailio_compilation.sh             étapes 1.2 à 1.4
│   ├── 03_dns_bind9.sh                        étape 2
│   ├── 04_mariadb.sh                          étape 3
│   ├── 05_pyhss.sh                            étape 4
│   ├── 06_cscf_config.sh                      étape 5
│   ├── 07_rtpengine.sh                        étape 6.1
│   ├── 08_services_kamailio.sh                étape 6.3
│   ├── 09_abonnes.sh                          étape 7.1 (Alice et Bob)
│   ├── 10_test_enregistrement.sh              étape 7.2 (SIPp + tshark)
│   └── deployer_tout.sh                       enchaîne les étapes 01 à 10
├── tests/reg401.xml                           scénario SIPp REGISTER → 401
└── outils/collecter_configs.sh                copie les configs réelles de la VM dans le dépôt
```

## 4. Reproduire le déploiement

### 4.1 Prérequis

- VM Ubuntu Server 24.04 LTS, 4 vCPU / 8 Go / 40 Go, accès `sudo` et Internet.
- Carte réseau en **accès par pont** et **adresse IP fixe** : l'adresse est écrite dans le DNS, les `.cfg`/`.xml`, PyHSS et RTPEngine ; si elle change, tout échoue.

```bash
sudo cp config/netplan/99-ims.yaml /etc/netplan/      # adapter l'interface et l'adresse
sudo chmod 600 /etc/netplan/*.yaml
sudo netplan apply
ip -br a
```

### 4.2 Récupérer le dépôt et adapter l'adresse

```bash
sudo apt install -y git
git clone https://github.com/Mahamat-Bokhit/Projet-IMS.git
cd Projet-IMS
nano scripts/ims.env         # IP=adresse de votre serveur
```

### 4.3 Déploiement automatique

```bash
sudo bash scripts/deployer_tout.sh
```

Durée : 4 à 6 heures, compilation comprise. Les scripts peuvent aussi être lancés un par un, dans l'ordre :

| Script | Ce qu'il fait | Contrôle attendu |
|---|---|---|
| `01_paquets.sh` | Nomme la machine `ims`, installe les paquets (compilation, MariaDB, bind9, Redis, SIPp, tshark, curl) | aucune erreur apt |
| `02_kamailio_compilation.sh` | Clone la branche 6.1, compile avec les modules IMS, crée l'utilisateur `kamailio` | `kamailio -v` → 6.1.x ; **11** modules `ims_*` |
| `03_dns_bind9.sh` | Zone IMS (A + SRV), forwarders 8.8.8.8, DNSSEC désactivé, résolveur local | `dig +short SRV _sip._udp.ims…` → `0 0 4060 icscf…` |
| `04_mariadb.sh` | Bases `pcscf`, `scscf`, `icscf` ; S-CSCF déclaré ; comptes `heslo` | `SELECT * FROM s_cscf` → 1 ligne |
| `05_pyhss.sh` | Redis, PyHSS dans `/opt/pyhss/.venv`, 4 modifications de `config.yaml`, services systemd | ports 192.168.1.31:3868 et 0.0.0.0:8080 |
| `06_cscf_config.sh` | Copie les exemples, remplace `11.22.33.44`, désactive Rx/IPsec, commente `dispatcher.list` | `config file ok` ×3 |
| `07_rtpengine.sh` | Installe RTPEngine, `interface = IP` | 127.0.0.1:2223 en UDP |
| `08_services_kamailio.sh` | Lance `kamailio-ims@icscf`, `@scscf`, `@pcscf` | ports 4060/5060/6060, `NRestarts=0`, 2 sessions Diameter ESTAB |
| `09_abonnes.sh` | Crée les APN, Alice et Bob dans PyHSS | chaque requête renvoie l'objet JSON créé |
| `10_test_enregistrement.sh` | REGISTER d'Alice avec SIPp + capture | `401 Unauthorized` avec `algorithm=AKAv1-MD5` |

### 4.4 Détail des étapes (commandes principales)

**Étape 1 — Compilation de Kamailio 6.1 avec les modules IMS**
```bash
cd /usr/local/src && git clone --depth 1 -b 6.1 https://github.com/kamailio/kamailio && cd kamailio
make cfg prefix=/usr/local include_modules="db_mysql cdp cdp_avp ims_auth ims_charging ims_dialog \
  ims_icscf ims_ipsec_pcscf ims_isc ims_qos ims_registrar_pcscf ims_registrar_scscf ims_usrloc_pcscf \
  ims_usrloc_scscf presence pua xmlrpc tls websocket sctp db_cluster dispatcher enum siptrace \
  rtpengine sqlops statistics outbound"
make -j$(nproc) all && make install
```

**Étape 2 — DNS** : `config/bind/ims.mnc001.mcc001.3gppnetwork.org` → `/etc/bind/`, bloc `zone` dans `named.conf.local`, `config/systemd-resolved/ims.conf` → `/etc/systemd/resolved.conf.d/`.

**Étape 3 — MariaDB** : scripts `utils/kamctl/mysql/*-create.sql` des sources (`standard-create.sql` **en premier**), puis `config/mariadb/01_icscf_donnees.sql` et `02_comptes.sql`.

**Étape 4 — PyHSS** : modifications de `/opt/pyhss/config.yaml` (voir `config/pyhss/config.yaml.modifications.diff`) :

| Section | Clé | Avant | Après |
|---|---|---|---|
| hss | bind_ip | `["127.0.0.1"]` | `["192.168.1.31"]` |
| hss | OriginHost | `"hss01"` | `"hss.ims.mnc001.mcc001.3gppnetwork.org"` |
| hss | OriginRealm | `"epc.mnc001.mcc001.3gppnetwork.org"` | `"ims.mnc001.mcc001.3gppnetwork.org"` |
| api | bind_ip | `"127.0.0.1"` | `"0.0.0.0"` |

API Swagger : `http://192.168.1.31:8080/docs/`

**Étape 5 — CSCF** : voir `config/kamailio/LISEZMOI.md` pour la liste des modifications. Options du P-CSCF :

| Option | État | Raison |
|---|---|---|
| WITH_RX, WITH_RX_REG, WITH_RX_CALL | désactivées (`##!define`) | pas de PCRF (pas de cœur EPC) |
| WITH_IPSEC | désactivée | pas de terminal VoLTE ; IPsec exigerait de lancer le P-CSCF en root |
| WITH_NAT, FORCE_RTPRELAY, WITH_TCP | actives | NAT, relais média par RTPEngine, transport TCP |

**Étape 6 — Services** : premier lancement au premier plan pour lire les erreurs :
```bash
kamailio -DD -E -u kamailio -g kamailio -f /etc/kamailio_icscf/kamailio.cfg -P /var/run/kamailio_icscf/kamailio_icscf.pid
```
puis services systemd avec `config/systemd/kamailio-ims@.service`, dans l'ordre I-CSCF, S-CSCF, P-CSCF.

**Étape 7 — Abonnés**

| Abonné | IMSI | MSISDN | IMPI |
|---|---|---|---|
| Alice | 001010000010001 | 10001 | 001010000010001@ims.mnc001.mcc001.3gppnetwork.org |
| Bob | 001010000010002 | 10002 | 001010000010002@ims.mnc001.mcc001.3gppnetwork.org |

Les clés Ki/OPc de `scripts/09_abonnes.sh` sont des **valeurs de test**.

## 5. Tests de validation

```bash
sudo bash scripts/10_test_enregistrement.sh
```

Séquence observée dans la capture :

| # | Échange | Sens | Rôle |
|---|---|---|---|
| 1 | REGISTER | UE → P-CSCF (5060) | arrivée dans le réseau IMS |
| 2 | REGISTER | P-CSCF → I-CSCF (4060) | I-CSCF trouvé par le SRV du domaine |
| 3 | Diameter 300 UAR/UAA | I-CSCF ↔ HSS | quel S-CSCF sert l'abonné ? |
| 4 | REGISTER | I-CSCF → S-CSCF (6060) | transmis au S-CSCF choisi |
| 5 | Diameter 303 MAR/MAA | S-CSCF ↔ HSS | vecteur d'authentification AKA |
| 6 | 401 Unauthorized | S-CSCF → I-CSCF → P-CSCF → UE | défi AKA (`algorithm=AKAv1-MD5`) |

Résultat SIPp : `Successful call = 1`, `Failed call = 0`.

### Grille de validation

- [x] `kamailio -v` affiche 6.1.6 ; 11 modules `ims_*` installés
- [x] `dig` résout pcscf, icscf, scscf, hss et le SRV `_sip._udp.ims…`
- [x] Bases pcscf, icscf, scscf créées ; S-CSCF déclaré dans `icscf.s_cscf`
- [x] PyHSS écoute sur 192.168.1.31:3868 ; API joignable sur le port 8080
- [x] `kamailio -c` affiche `config file ok` pour les trois configurations
- [x] Trois instances actives sur 4060, 5060, 6060 ; deux sessions Diameter vers le HSS
- [x] `reg401.xml` obtient un 401 AKA ; UAR/UAA et MAR/MAA visibles dans la capture
- [ ] Enregistrement 200 OK (SAR/SAA) et appel 10001 → 10002 : non réalisés (pas de client IMS-AKA ni de SIM VoLTE)

## 6. Difficultés rencontrées

| Incident | Cause | Résolution |
|---|---|---|
| Zone bind9 déclarée deux fois | commande `cat >> named.conf.local` exécutée deux fois | `named.conf.local` réécrit (le script vérifie maintenant avant d'ajouter) |
| Plus de réseau après changement de Wi-Fi | mode pont : l'IP fixe n'est valable que sur le réseau d'origine | retour sur le Wi-Fi d'origine |
| Dossiers `/var/run/kamailio_*` disparus après redémarrage | `/var/run` est en mémoire | recréés ; `RuntimeDirectory=` dans l'unité systemd |
| `curl` introuvable | absent de la liste de l'étape 1.1 | installé (ajouté à `01_paquets.sh`) |
| RTPEngine : `KERNEL FORWARDING DISABLED` | module noyau `xt_RTPENGINE` absent | mode userspace, suffisant pour le TP |
| Session graphique coupée, PyHSS et CSCF arrêtés | cause non établie | verrouillage d'écran désactivé ; PyHSS passé en services systemd |

## 7. Dépannage

| Symptôme | Vérification / correction |
|---|---|
| `478 Unresolvable destination` | `dig` sur le nom en cause ; zone, SRV et résolveur (étape 2) |
| Aucune session sur 3868 | `ss -ltnp \| grep 3868` ; `bind_ip` de PyHSS ; Peer des `.xml` |
| `bind: address already in use` | `grep -rn 11.22.33.44 /etc/kamailio_*` ; `ss -lntup` |
| MySQL `Access denied` | comptes créés pour `localhost` **et** `127.0.0.1` |
| 403 ou 404 au lieu du 401 | abonné ou IMPI inconnu de PyHSS (`ims_subscriber`) |
| `unknown command, missing loadmodule?` | module absent de la compilation : reprendre l'étape 1.3 |

Outils : `sngrep` (dialogues SIP), `journalctl -u kamailio-ims@<x> -f`, `tshark -d tcp.port==3868,diameter -Y diameter` (Cx).

## 8. Limites et améliorations possibles

- Enregistrement complet (REGISTER → 401 → REGISTER → 200 OK avec SAR/SAA) et appel 10001 → 10002 non testés : il faut un client logiciel IMS-AKA (IMPI, Ki, OPc, proxy sortant 192.168.1.31:5060) ou une SIM avec smartphone VoLTE, un cœur EPC et une station de base LTE (Rx et IPsec à réactiver).
- RTPEngine en mode userspace (sans accélération noyau).
- Mots de passe de test (`heslo`, clés Ki/OPc publiques) : à changer hors TP.
- Toutes les fonctions sur une seule VM : pas de redondance.
- Améliorations : client IMS-AKA pour l'appel complet, TLS sur SIP, supervision (Prometheus / Grafana), répartition des CSCF sur plusieurs machines.

## 9. Références

- Kamailio, branche 6.1 : <https://github.com/kamailio/kamailio> (`misc/examples/ims/`, `utils/kamctl/mysql/`)
- PyHSS : <https://github.com/nickvsnetworking/pyhss>
- 3GPP TS 23.228 (architecture IMS), TS 24.229 (SIP en IMS), TS 29.228 / 29.229 (Cx), TS 33.203 (IMS-AKA)
- Fiche *HOWTO IMS Kamailio*, ESMT Dakar, Pr Boudal Niang, 11 novembre 2026
