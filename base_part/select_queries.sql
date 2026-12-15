-- 1. Вывод каталога товаров в наличии с указанием категории, продавца, цены и остатка (сортировка по цене)
SELECT 
    p.title AS product_title,
    c.category_name,
    s.company_name AS seller_name,
    o.price,
    o.stock_quantity
FROM marketplace.offers o
JOIN marketplace.products p ON o.product_id = p.product_id
JOIN marketplace.categories c ON p.category_id = c.category_id
JOIN marketplace.sellers s ON o.seller_id = s.seller_id
WHERE o.stock_quantity > 0
ORDER BY o.price ASC;

-- 2. Получение иерархии категорий: вывод каждой подкатегории вместе с её родительской категорией
SELECT 
    child.category_name AS subcategory,
    parent.category_name AS parent_category
FROM marketplace.categories child
JOIN marketplace.categories parent ON child.parent_category_id = parent.category_id;

-- 3. Подсчёт количества доставок по каждому пункту выдачи (отображаются ПВЗ с более чем 1 доставкой)
SELECT 
    pp.point_id,
    pp.address,
    COUNT(d.delivery_id) AS deliveries_count
FROM marketplace.pickup_points pp
LEFT JOIN marketplace.deliveries d ON pp.point_id = d.point_id
GROUP BY pp.point_id, pp.address
HAVING COUNT(d.delivery_id) > 1;

-- 4. Детализация оплаченных и доставленных заказов: покупатель, сумма, способ и статус оплаты, статус доставки
SELECT 
    o.order_id,
    u.full_name,
    o.total_cost,
    p.payment_method,
    p.status AS payment_status,
    d.delivery_status
FROM marketplace.orders o
JOIN marketplace.users u ON o.user_id = u.user_id
JOIN marketplace.payments p ON o.order_id = p.order_id
JOIN marketplace.deliveries d ON o.order_id = d.order_id
WHERE o.status IN ('paid', 'delivered');

-- 5. Поиск покупателей с доставленными заказами, которые ещё не оставили ни одного отзыва
SELECT DISTINCT 
    u.full_name,
    u.email
FROM marketplace.users u
JOIN marketplace.orders o ON u.user_id = o.user_id
LEFT JOIN marketplace.reviews r ON u.user_id = r.user_id
WHERE o.status = 'delivered' 
  AND r.review_id IS NULL;

-- 6. Поиск товарных предложений, цена которых превышает среднюю цену в их категории
SELECT 
    p.title AS product_title,
    c.category_name,
    o.price
FROM marketplace.offers o
JOIN marketplace.products p ON o.product_id = p.product_id
JOIN marketplace.categories c ON p.category_id = c.category_id
WHERE o.price > (
    SELECT AVG(o2.price)
    FROM marketplace.offers o2
    JOIN marketplace.products p2 ON o2.product_id = p2.product_id
    WHERE p2.category_id = p.category_id
);

-- 7. Вывод продавцов с рейтингом выше среднего, у которых есть товары в наличии свыше 100 единиц
SELECT 
    s.company_name,
    s.rating
FROM marketplace.sellers s
WHERE s.rating > (SELECT AVG(rating) FROM marketplace.sellers)
  AND EXISTS (
      SELECT 1 
      FROM marketplace.offers o 
      WHERE o.seller_id = s.seller_id 
        AND o.stock_quantity > 100
  );

-- 8. Топ-5 самых прибыльных товаров по суммарной выручке из оплаченных и доставленных заказов
WITH product_revenue AS (
    SELECT 
        p.product_id, 
        p.title, 
        p.category_id, 
        SUM(oi.quantity * oi.price_at_purchase) AS revenue
    FROM marketplace.order_items oi
    JOIN marketplace.orders ord ON oi.order_id = ord.order_id
    JOIN marketplace.offers o ON oi.offer_id = o.offer_id
    JOIN marketplace.products p ON o.product_id = p.product_id
    WHERE ord.status IN ('paid', 'delivered')
    GROUP BY p.product_id, p.title, p.category_id
)
SELECT 
    pr.title, 
    c.category_name, 
    pr.revenue
FROM product_revenue pr
JOIN marketplace.categories c ON pr.category_id = c.category_id
ORDER BY pr.revenue DESC
LIMIT 5;

-- 9. Поиск товаров в корзинах пользователей, которые эти же пользователи уже заказывали ранее
SELECT 
    u.full_name,
    p.title AS product_title
FROM marketplace.cart_items ci
JOIN marketplace.users u ON ci.user_id = u.user_id
JOIN marketplace.offers o ON ci.offer_id = o.offer_id
JOIN marketplace.products p ON o.product_id = p.product_id
WHERE ci.offer_id IN (
    SELECT oi.offer_id
    FROM marketplace.order_items oi
    JOIN marketplace.orders ord ON oi.order_id = ord.order_id
    WHERE ord.user_id = ci.user_id
);

-- 10. Сверка итоговой стоимости заказа (total_cost) с фактической суммой позиций в order_items
WITH order_calc AS (
    SELECT 
        order_id,
        SUM(quantity * price_at_purchase) AS actual_cost
    FROM marketplace.order_items
    GROUP BY order_id
)
SELECT 
    o.order_id,
    o.total_cost AS recorded_cost,
    COALESCE(calc.actual_cost, 0) AS actual_cost
FROM marketplace.orders o
LEFT JOIN order_calc calc ON o.order_id = calc.order_id
WHERE o.total_cost <> COALESCE(calc.actual_cost, 0);

-- 11. Поиск самого дешёвого предложения от продавцов для каждого товара
WITH ranked_offers AS (
    SELECT 
        p.title AS product_title,
        s.company_name AS seller_name,
        o.price,
        ROW_NUMBER() OVER (PARTITION BY o.product_id ORDER BY o.price ASC) AS rn
    FROM marketplace.offers o
    JOIN marketplace.products p ON o.product_id = p.product_id
    JOIN marketplace.sellers s ON o.seller_id = s.seller_id
)
SELECT 
    product_title,
    seller_name,
    price
FROM ranked_offers
WHERE rn = 1;

-- 12. Ранжирование продавцов по общей сумме выручки от оплаченных и доставленных заказов
WITH seller_sales AS (
    SELECT 
        s.seller_id,
        s.company_name,
        SUM(oi.quantity * oi.price_at_purchase) AS total_revenue
    FROM marketplace.sellers s
    JOIN marketplace.offers o ON s.seller_id = o.seller_id
    JOIN marketplace.order_items oi ON o.offer_id = oi.offer_id
    JOIN marketplace.orders ord ON oi.order_id = ord.order_id
    WHERE ord.status IN ('paid', 'delivered')
    GROUP BY s.seller_id, s.company_name
)
SELECT 
    company_name,
    total_revenue,
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS seller_rank
FROM seller_sales;

-- 13. Расчёт накопительной суммы трат каждого покупателя по хронологии его заказов
SELECT 
    u.full_name,
    o.order_id,
    o.order_dttm,
    o.total_cost,
    SUM(o.total_cost) OVER (PARTITION BY o.user_id ORDER BY o.order_dttm ASC) AS cumulative_spent
FROM marketplace.orders o
JOIN marketplace.users u ON o.user_id = u.user_id;

-- 14. Сравнение оценки пользователя в отзыве со средней оценкой данного товарного предложения
SELECT 
    p.title AS product_title,
    u.full_name,
    r.rating,
    ROUND(AVG(r.rating) OVER (PARTITION BY r.offer_id), 2) AS avg_offer_rating,
    r.rating - ROUND(AVG(r.rating) OVER (PARTITION BY r.offer_id), 2) AS rating_diff
FROM marketplace.reviews r
JOIN marketplace.users u ON r.user_id = u.user_id
JOIN marketplace.offers o ON r.offer_id = o.offer_id
JOIN marketplace.products p ON o.product_id = p.product_id;

-- 15. Определение даты первого и самого последнего заказа для каждого покупателя
SELECT DISTINCT 
    u.user_id,
    u.full_name,
    FIRST_VALUE(o.order_dttm) OVER (
        PARTITION BY o.user_id 
        ORDER BY o.order_dttm ASC
    ) AS first_order_dt,
    LAST_VALUE(o.order_dttm) OVER (
        PARTITION BY o.user_id 
        ORDER BY o.order_dttm ASC 
        ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
    ) AS last_order_dt
FROM marketplace.users u
JOIN marketplace.orders o ON u.user_id = o.user_id;
