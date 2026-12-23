-- 1. Триггер проверки резкого снижения цены предложения (не даём снижать цену больше чем на 50% за раз)
CREATE OR REPLACE FUNCTION marketplace.trg_check_offer_price_drop()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.price < OLD.price * 0.5 THEN
        RAISE EXCEPTION 'Нельзя снижать цену предложения % более чем на 50 процентов за раз', OLD.offer_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER offers_check_price_drop_before_update
BEFORE UPDATE ON marketplace.offers
FOR EACH ROW
EXECUTE FUNCTION marketplace.trg_check_offer_price_drop();


-- 2.Триггер проверки остатка товара на складе и его списания при добавлении позиции в заказ
CREATE OR REPLACE FUNCTION marketplace.trg_check_and_update_stock()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_stock INTEGER;
BEGIN
    SELECT stock_quantity
    INTO v_stock
    FROM marketplace.offers
    WHERE offer_id = NEW.offer_id;

    IF v_stock < NEW.quantity THEN
        RAISE EXCEPTION 'Недостаточно товара на складе для предложения %', NEW.offer_id;
    END IF;

    UPDATE marketplace.offers
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE offer_id = NEW.offer_id;

    RETURN NEW;
END;
$$;

CREATE TRIGGER order_items_check_stock_before_insert
BEFORE INSERT ON marketplace.order_items
FOR EACH ROW
EXECUTE FUNCTION marketplace.trg_check_and_update_stock();


-- 3. Триггер пересчёта итоговой стоимости заказа при добавлении,изменении или удалении позиций
CREATE OR REPLACE FUNCTION marketplace.trg_update_order_total()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_order_id INTEGER;
    v_total NUMERIC;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_order_id := OLD.order_id;
    ELSE
        v_order_id := NEW.order_id;
    END IF;

    SELECT SUM(quantity * price_at_purchase)
    INTO v_total
    FROM marketplace.order_items
    WHERE order_id = v_order_id;

    IF v_total IS NULL THEN
        v_total := 0;
    END IF;

    UPDATE marketplace.orders
    SET total_cost = v_total
    WHERE order_id = v_order_id;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER order_items_update_total_after_change
AFTER INSERT OR UPDATE OR DELETE ON marketplace.order_items
FOR EACH ROW
EXECUTE FUNCTION marketplace.trg_update_order_total();


-- примеры, демонстрирующие работу триггера
-- 1. снижение цены на 10% (выполнится), а снижение на 80% (вызовет ошибку)
UPDATE marketplace.offers SET price = ROUND(price * 0.9, 2) WHERE offer_id = 1;
-- UPDATE marketplace.offers SET price = ROUND(price * 0.2, 2) WHERE offer_id = 1;

-- 2. добавление товара уменьшает остаток в offers, а попытка заказать больше остатка выдаёт ошибку
INSERT INTO marketplace.order_items (order_id, offer_id, quantity, price_at_purchase)
VALUES (1, 1, 1, 1000);
-- INSERT INTO marketplace.order_items (order_id, offer_id, quantity, price_at_purchase)
-- VALUES (1, 1, 999999, 1000);

-- 3.изменение количества и удаление позиции автоматически обновляют total_cost в orders
UPDATE marketplace.order_items SET quantity = 2 WHERE order_id = 1 AND offer_id = 1;
DELETE FROM marketplace.order_items WHERE order_id = 1 AND offer_id = 1;
