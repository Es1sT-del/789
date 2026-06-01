USE BsAll;
DROP PROCEDURE IF EXISTS encrypt_and_show_passwords;
DELIMITER //
CREATE PROCEDURE encrypt_and_show_passwords()
BEGIN
    DECLARE column_type VARCHAR(20);
    DECLARE encryption_key VARCHAR(32) DEFAULT 'MyStrongSecretKey123!';
    SELECT DATA_TYPE INTO column_type
    FROM information_schema.COLUMNS
    WHERE TABLE_SCHEMA = 'BsAll'
      AND TABLE_NAME = 'Users'
      AND COLUMN_NAME = 'password';
    IF column_type IN ('varchar', 'char') THEN
        ALTER TABLE Users ADD COLUMN encrypted_password VARBINARY(100);
        UPDATE Users SET encrypted_password = AES_ENCRYPT(password, encryption_key);
        ALTER TABLE Users DROP COLUMN password;
        ALTER TABLE Users CHANGE encrypted_password password VARBINARY(100);
        SELECT 'Пароли успешно зашифрованы' AS Status;
    ELSE
        SELECT 'Пароли уже зашифрованы (столбец имеет бинарный тип)' AS Status;
    END IF;    
    -- Выводим расшифрованные пароли
    SELECT 
        id, 
        username, 
        CAST(AES_DECRYPT(password, encryption_key) AS CHAR(5)) AS decrypted_password
    FROM Users;    
END //
DELIMITER ;
CALL encrypt_and_show_passwords();
DROP PROCEDURE IF EXISTS encrypt_and_show_passwords;