-- 1. Функция расчёта цены предложения со скидкой (проверяет корректность процента и наличие предложения)
CREATE OR REPLACE FUNCTION marketplace.get_offer_discount_price(
    p_offer_id INTEGER,
    p_discount_percent NUMERIC
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_price NUMERIC;
BEGIN
    IF p_discount_percent < 0 OR p_discount_percent > 100 THEN
        RAISE EXCEPTION 'Процент скидки должен быть от 0 до 100';
    END IF;

    SELECT o.price
    INTO v_price
    FROM marketplace.offers o
    WHERE o.offer_id = p_offer_id;

    IF v_price IS NULL THEN
        RAISE EXCEPTION 'Предложение с id = % не найдено', p_offer_id;
    END IF;

    RETURN ROUND(v_price * (1 - p_discount_percent / 100.0), 2);
END;
$$;


-- 2. Табличная функция для получения списка заказов конкретного покупателя
CREATE OR REPLACE FUNCTION marketplace.get_user_orders(
    p_user_id INTEGER
)
RETURNS TABLE (
    order_id INTEGER,
    order_dttm TIMESTAMP,
    total_cost NUMERIC,
    status VARCHAR
)
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY
    SELECT
        o.order_id,
        o.order_dttm,
        o.total_cost,
        o.status
    FROM marketplace.orders o
    WHERE o.user_id = p_user_id
    ORDER BY o.order_dttm DESC;
END;
$$;

-- 3. Функция для подсчёта общей суммы заказа по его позициям (если строк нет, возвращает 0)
CREATE OR REPLACE FUNCTION marketplace.get_order_total(
    p_order_id INTEGER
)
RETURNS NUMERIC
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT SUM(oi.quantity * oi.price_at_purchase)
    INTO v_total
    FROM marketplace.order_items oi
    WHERE oi.order_id = p_order_id;

    IF v_total IS NULL THEN
        RETURN 0;
    END IF;

    RETURN v_total;
END;
$$;

-- 4. Процедура для обновления статуса заказа с проверкой его существования
CREATE OR REPLACE PROCEDURE marketplace.update_order_status(
    p_order_id INTEGER,
    p_new_status VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR;
BEGIN
    SELECT status
    INTO v_status
    FROM marketplace.orders
    WHERE order_id = p_order_id;

    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Заказ с id = % не найден', p_order_id;
    END IF;

    UPDATE marketplace.orders
    SET status = p_new_status
    WHERE order_id = p_order_id;
END;
$$;

-- Примеры вызова функций и процедуры
SELECT marketplace.get_offer_discount_price(1, 15);
SELECT * FROM marketplace.get_user_orders(10);
SELECT marketplace.get_order_total(1);
CALL marketplace.update_order_status(1, 'paid');
