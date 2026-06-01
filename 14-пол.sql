CREATE DATABASE IF NOT EXISTS admindb;
USE admindb;
DROP PROCEDURE IF EXISTS setup_users_and_dbs;
DELIMITER //
CREATE PROCEDURE setup_users_and_dbs()
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE pass VARCHAR(5);
    DECLARE dbname VARCHAR(10);
    DECLARE username VARCHAR(10);
    DECLARE chars VARCHAR(62) DEFAULT 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    CREATE DATABASE IF NOT EXISTS BsAll;
    CREATE TABLE IF NOT EXISTS BsAll.Users (
        id INT AUTO_INCREMENT PRIMARY KEY,
        username VARCHAR(50) NOT NULL,
        password VARCHAR(5) NOT NULL
    );
    WHILE i <= 14 DO
        SET pass = CONCAT(
            SUBSTR(chars, FLOOR(RAND() * 62) + 1, 1),
            SUBSTR(chars, FLOOR(RAND() * 62) + 1, 1),
            SUBSTR(chars, FLOOR(RAND() * 62) + 1, 1),
            SUBSTR(chars, FLOOR(RAND() * 62) + 1, 1),
            SUBSTR(chars, FLOOR(RAND() * 62) + 1, 1)
        );
        SET username = CONCAT('user', i);
        SET dbname   = CONCAT('Bs', i);
        SET @sql = CONCAT('CREATE DATABASE IF NOT EXISTS ', dbname);
        PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
        SET @sql = CONCAT('CREATE USER IF NOT EXISTS ', username, '@''%'' IDENTIFIED BY ''', pass, '''');
        PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
        SET @sql = CONCAT('GRANT ALL PRIVILEGES ON ', dbname, '.* TO ', username, '@''%''');
        PREPARE stmt FROM @sql; EXECUTE stmt; DEALLOCATE PREPARE stmt;
        INSERT INTO BsAll.Users (username, password) VALUES (username, pass);
        SET i = i + 1;
    END WHILE;
    FLUSH PRIVILEGES;
END //
DELIMITER ;
CALL setup_users_and_dbs();
SELECT * FROM BsAll.Users;

-- (Опционально) DROP PROCEDURE IF EXISTS setup_users_and_dbs;

-- Mysqldump -u ‘sa’ -p ‘D_08’ db > /srv/samba/share/db.sql
-- Mysqldump -u ‘sa’ -p ‘D_08’ db > /srv/samba/share/backup_db.sql
-- rm -r <имя_папки>
-- rm -f <имя_файла>
-- cat /dev/null > ~/.bash_history && history -c
-- history -c && history -w