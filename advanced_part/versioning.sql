-- реализация версионности типа SCD 4

-- 1.таблица для хранения старых версий записей пользователей
CREATE TABLE IF NOT EXISTS marketplace.users_history (
    history_id SERIAL PRIMARY KEY,
    user_id INT NOT NULL,
    full_name VARCHAR(255) NOT NULL,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(16) NOT NULL,
    registration_dttm TIMESTAMP NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    operation_type VARCHAR(10) NOT NULL,
    CONSTRAINT chk_users_history_operation CHECK (operation_type IN ('UPDATE', 'DELETE'))
);


-- 2. Триггер-функция, которая переносит старую версию строки в историю перед изменением или удалением
CREATE OR REPLACE FUNCTION marketplace.trg_save_user_history()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO marketplace.users_history (
        user_id,
        full_name,
        email,
        phone,
        registration_dttm,
        operation_type
    )
    VALUES (
        OLD.user_id,
        OLD.full_name,
        OLD.email,
        OLD.phone,
        OLD.registration_dttm,
        TG_OP
    );

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

    RETURN NEW;
END;
$$;

-- 3. триггер для таблицы marketplace.users
CREATE TRIGGER users_history_before_update_delete
BEFORE UPDATE OR DELETE ON marketplace.users
FOR EACH ROW
EXECUTE FUNCTION marketplace.trg_save_user_history();

-- Пример проверки работы версионности
UPDATE marketplace.users
SET phone = '+79991112233'
WHERE user_id = 1;

SELECT * FROM marketplace.users_history WHERE user_id = 1;
