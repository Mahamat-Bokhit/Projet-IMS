-- Déclaration du S-CSCF auprès de l'I-CSCF (base icscf)
USE icscf;
INSERT INTO nds_trusted_domains VALUES (1, 'ims.mnc001.mcc001.3gppnetwork.org');
INSERT INTO s_cscf VALUES (1, 'S-CSCF du TP', 'sip:scscf.ims.mnc001.mcc001.3gppnetwork.org:6060');
INSERT INTO s_cscf_capabilities VALUES (1, 1, 0), (2, 1, 1);
