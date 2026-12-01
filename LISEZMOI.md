# Configurations Kamailio (P-CSCF, I-CSCF, S-CSCF)

Les dossiers `icscf/`, `pcscf/` et `scscf/` sont la copie de
`/etc/kamailio_icscf`, `/etc/kamailio_pcscf` et `/etc/kamailio_scscf`
de la VM (copiés par `outils/collecter_configs.sh`).

Ils viennent des exemples de Kamailio 6.1 (`misc/examples/ims/`), avec ces modifications :

| Fichier | Modification | Raison |
|---|---|---|
| tous les `.cfg` / `.xml` | `11.22.33.44` → `192.168.1.31` (14 occurrences) | adresse fictive des exemples |
| `pcscf/pcscf.cfg` | `RX_AF_SIGNALING_IP` `10.4.128.21` → `192.168.1.31` | adresse fictive (ligne commentée) |
| `pcscf/pcscf.cfg` | `WITH_RX`, `WITH_RX_REG`, `WITH_RX_CALL`, `WITH_IPSEC` → `##!define` | pas de PCRF ni de terminal VoLTE |
| `pcscf/pcscf.cfg` | `WITH_NAT`, `FORCE_RTPRELAY`, `WITH_TCP` gardés actifs | NAT, relais média, TCP |
| `scscf/dispatcher.list` | passerelles `sbc-1` / `sbc-2` commentées | passerelles d'un opérateur réel injoignables |

| Instance | SIP | Diameter (Acceptor) | Pair Diameter | DB_URL |
|---|---|---|---|---|
| P-CSCF | 192.168.1.31:5060 | 3871 | PCRF (inutilisé) | pcscf:heslo@127.0.0.1 |
| I-CSCF | 192.168.1.31:4060 | 3869 | hss.ims…:3868 | icscf:heslo@localhost |
| S-CSCF | 192.168.1.31:6060 | 3870 | hss.ims…:3868 | scscf:heslo@127.0.0.1 |
