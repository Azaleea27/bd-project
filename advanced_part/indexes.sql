-- 1. Составной индекс по товару и цене (ускоряет поиск предложений и сортировку по цене)
CREATE INDEX idx_offers_product_price
    ON marketplace.offers (product_id, price);

-- 2. Индекс на внешний ключ category_id в товарах (ускоряет JOIN с категориями и фильтрацию)
CREATE INDEX idx_products_category_id
    ON marketplace.products (category_id);

-- 3. Составной индекс по покупателю и дате заказа (ускоряет выборку заказов покупателя и сортировку по дате)
CREATE INDEX idx_orders_user_dttm
    ON marketplace.orders (user_id, order_dttm);

-- 4. Частичный индекс только для активных заказов (включает заказы в работе без доставленных и отменённых)
CREATE INDEX idx_orders_active_user
    ON marketplace.orders (user_id)
    WHERE status IN ('created', 'paid', 'assembling', 'shipped');

-- 5. Индекс на внешний ключ offer_id в позициях заказов (по order_id индекс уже есть в PK, а по offer_id нужен для подсчёта продаж)
CREATE INDEX idx_order_items_offer_id
    ON marketplace.order_items (offer_id);

-- 6. Индекс на внешний ключ point_id в доставках (ускоряет подсчёт доставок по пунктам выдачи)
CREATE INDEX idx_deliveries_point_id
    ON marketplace.deliveries (point_id);

-- 7. Покрывающий индекс для отзывов (включаем rating, чтобы считать среднюю оценку предложения только по индексу)
CREATE INDEX idx_reviews_offer_rating
    ON marketplace.reviews (offer_id) INCLUDE (rating);
