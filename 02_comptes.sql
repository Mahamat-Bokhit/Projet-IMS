-- Comptes d'accès des CSCF (mot de passe des fichiers d'exemple : heslo)
-- L'I-CSCF se connecte à localhost ; le P-CSCF et le S-CSCF à 127.0.0.1
CREATE USER IF NOT EXISTS 'pcscf'@'localhost' IDENTIFIED BY 'heslo';
CREATE USER IF NOT EXISTS 'pcscf'@'127.0.0.1' IDENTIFIED BY 'heslo';
CREATE USER IF NOT EXISTS 'scscf'@'localhost' IDENTIFIED BY 'heslo';
CREATE USER IF NOT EXISTS 'scscf'@'127.0.0.1' IDENTIFIED BY 'heslo';
CREATE USER IF NOT EXISTS 'icscf'@'localhost' IDENTIFIED BY 'heslo';
GRANT DELETE, INSERT, SELECT, UPDATE ON pcscf.* TO 'pcscf'@'localhost', 'pcscf'@'127.0.0.1';
GRANT DELETE, INSERT, SELECT, UPDATE ON scscf.* TO 'scscf'@'localhost', 'scscf'@'127.0.0.1';
GRANT DELETE, INSERT, SELECT, UPDATE ON icscf.* TO 'icscf'@'localhost';
FLUSH PRIVILEGES;
