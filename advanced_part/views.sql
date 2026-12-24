-- 1. Обновляемое представление доступных предложений в наличии (запрещаем обнулять остаток через это представление)
CREATE VIEW marketplace.v_available_offers AS
SELECT
    offer_id,
    product_id,
    seller_id,
    price,
    stock_quantity
FROM marketplace.offers
WHERE stock_quantity > 0
WITH CASCADED CHECK OPTION;

-- 2. Обновляемое представление пользователей без контактов (скрываем email и phone)
CREATE VIEW marketplace.v_public_users AS
SELECT
    user_id,
    full_name,
    registration_dttm
FROM marketplace.users;

-- 3. Обновляемое представление активных заказов в работе (не даём поставить статус delivered или cancelled через него)
CREATE VIEW marketplace.v_active_orders AS
SELECT
    order_id,
    user_id,
    order_dttm,
    total_cost,
    status
FROM marketplace.orders
WHERE status IN ('created', 'paid', 'assembling', 'shipped')
WITH LOCAL CHECK OPTION;

-- 4. Необновляемое представление каталога товаров в наличии (объединяет предложения, товары, категории и продавцов)
CREATE VIEW marketplace.v_product_catalog AS
SELECT
    o.offer_id,
    p.title AS product_title,
    c.category_name,
    s.company_name AS seller_name,
    s.rating AS seller_rating,
    o.price,
    o.stock_quantity
FROM marketplace.offers o
JOIN marketplace.products p ON o.product_id = p.product_id
JOIN marketplace.categories c ON p.category_id = c.category_id
JOIN marketplace.sellers s ON o.seller_id = s.seller_id
WHERE o.stock_quantity > 0;

-- 5. Необновляемое представление полной сводки по заказам для поддержки и логистики
CREATE VIEW marketplace.v_order_details AS
SELECT
    o.order_id,
    u.full_name AS customer_name,
    o.order_dttm,
    o.total_cost,
    o.status AS order_status,
    pay.payment_method,
    pay.status AS payment_status,
    d.tracking_number,
    d.delivery_status,
    pp.address AS pickup_address
FROM marketplace.orders o
JOIN marketplace.users u ON o.user_id = u.user_id
LEFT JOIN marketplace.payments pay ON o.order_id = pay.order_id
LEFT JOIN marketplace.deliveries d ON o.order_id = d.order_id
LEFT JOIN marketplace.pickup_points pp ON d.point_id = pp.point_id;

-- 6. Материализованное представление со статистикой продаж по продавцам
CREATE MATERIALIZED VIEW marketplace.mv_seller_stats AS
SELECT
    s.seller_id,
    s.company_name,
    s.rating,
    COUNT(DISTINCT o.offer_id) AS offers_count,
    SUM(oi.quantity) AS total_items_sold,
    SUM(oi.quantity * oi.price_at_purchase) AS total_revenue
FROM marketplace.sellers s
LEFT JOIN marketplace.offers o ON s.seller_id = o.seller_id
LEFT JOIN marketplace.order_items oi ON o.offer_id = oi.offer_id
LEFT JOIN marketplace.orders ord ON oi.order_id = ord.order_id
    AND ord.status IN ('paid', 'delivered')
GROUP BY s.seller_id, s.company_name, s.rating;

-- Обновление данных в материализованном представлении
REFRESH MATERIALIZED VIEW marketplace.mv_seller_stats;
