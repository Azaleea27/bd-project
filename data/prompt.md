Метаданные генерации синтетических данных

- Модель LLM: ChatGPT (GPT-4o)
- Дата генерации: 05.12.2026
- Формат выходных данных: 12 CSV-файлов (кодировка UTF-8, разделитель `,`, с заголовками), по 60 строк в каждом (в `order_items` — 70 строк).

Текст промта:

Напиши Python-скрипт (используя только стандартные библиотеки csv, random, datetime), который сгенерирует 12 CSV-файлов (по 60 строк в каждом, с заголовками столбцов, разделитель — запятая, кодировка UTF-8) для заполнения реляционной базы данных маркетплейса в PostgreSQL.  
  
Ниже приведено полное описание структуры, доменов, связей и правил консистентности:  
  
1. Заголовки таблиц и 2. Домены атрибутов:  
- users.csv: user_id (INT, от 1 до 60), full_name (VARCHAR(255), ФИО на русском), email (VARCHAR(255), латиница вида user1@example.com), phone (VARCHAR(16), формат +79XXXXXXXXX), registration_dttm (TIMESTAMP в формате YYYY-MM-DD HH:MM:SS за 2025 год).  
- pickup_points.csv: point_id (INT, от 1 до 60), address (VARCHAR(255), уникальные адреса ПВЗ в городах России), working_hours (VARCHAR(100), например "09:00-21:00" или "10:00-22:00").  
- sellers.csv: seller_id (INT, от 1 до 60), company_name (VARCHAR(255), уникальные названия ООО/ИП), inn (VARCHAR(12), уникальные строки из 10 или 12 цифр), rating (NUMERIC(3,2), числа от 3.00 до 5.00, у 5 записей может быть пусто/NULL).  
- categories.csv: category_id (INT, от 1 до 60), parent_category_id (INT, у первых 10 записей пусто/NULL — корневые категории, у записей 11..60 — случайный ID от 1 до 10, рекурсивная связь с собой), category_name (VARCHAR(100), уникальные названия категорий товаров).  
- products.csv: product_id (INT, от 1 до 60), category_id (INT, ссылка на categories.category_id от 11 до 60), title (VARCHAR(255), реалистичные названия товаров), description (TEXT, краткое описание товара, у части строк может быть пустым).  
- offers.csv: offer_id (INT, от 1 до 60), product_id (INT, ссылка на products.product_id), seller_id (INT, ссылка на sellers.seller_id), price (NUMERIC(10,2), от 100.00 до 50000.00), stock_quantity (INT, от 0 до 500).  
- cart_items.csv: user_id (INT, ссылка на users.user_id), offer_id (INT, ссылка на offers.offer_id), quantity (INT, от 1 до 5).  
- orders.csv: order_id (INT, от 1 до 60), user_id (INT, ссылка на users.user_id), order_dttm (TIMESTAMP за 2026 год), total_cost (NUMERIC(10,2), >= 0), status (VARCHAR(20), строго из списка: 'created', 'paid', 'assembling', 'shipped', 'delivered', 'cancelled').  
- order_items.csv: order_id (INT, ссылка на orders.order_id), offer_id (INT, ссылка на offers.offer_id), quantity (INT, от 1 до 5), price_at_purchase (NUMERIC(10,2), >= 0).  
- payments.csv: payment_id (INT, от 1 до 60), order_id (INT, уникальная ссылка 1:1 на orders.order_id от 1 до 60), payment_dttm (TIMESTAMP), payment_method (VARCHAR(20), строго из списка: 'card', 'sbp', 'cash'), status (VARCHAR(20), строго из списка: 'pending', 'completed', 'failed', 'refunded').  
- deliveries.csv: delivery_id (INT, от 1 до 60), order_id (INT, уникальная ссылка 1:1 на orders.order_id от 1 до 60), point_id (INT, ссылка на pickup_points.point_id), tracking_number (VARCHAR(50), уникальные трек-номера вида TRK-2026-00001, у 5 записей со статусом 'preparing' может быть пусто/NULL), estimated_dt (DATE в формате YYYY-MM-DD), delivery_status (VARCHAR(20), строго из списка: 'preparing', 'in_transit', 'arrived', 'received', 'returned').  
- reviews.csv: review_id (INT, от 1 до 60), user_id (INT, ссылка на users.user_id), offer_id (INT, ссылка на offers.offer_id), rating (INT, целое число от 1 до 5), comment_text (TEXT, текст отзыва на русском, у части строк может быть пустым), created_dttm (TIMESTAMP).  
  
3. Взаимосвязи между атрибутами внутри таблиц:  
- В offers: комбинация (product_id, seller_id) должна быть строго уникальной (UNIQUE).  
- В cart_items: комбинация (user_id, offer_id) является составным первичным ключом (PK) и должна быть уникальной.  
- В order_items: комбинация (order_id, offer_id) является составным первичным ключом (PK) и должна быть уникальной.  
- В reviews: комбинация (user_id, offer_id) должна быть строго уникальной (UNIQUE).  
- В orders: значение total_cost должно точно равняться сумме (quantity * price_at_purchase) всех позиций этого заказа в order_items.  
  
4. Ограничения значений атрибутов:  
- users.email соответствует регулярному выражению ^[A-Za-z0-9._%+]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$ и уникален.  
- users.phone соответствует регулярному выражению ^\+[0-9]{11,15}$ (строго +7 и 10 цифр) и уникален.  
- sellers.inn состоит строго из 10 или 12 цифр и уникален; rating от 0.00 до 5.00.  
- price >= 0, price_at_purchase >= 0, stock_quantity >= 0, quantity > 0, total_cost >= 0.  
  
5. Частота встречаемости одинаковых значений:  
- Одни и те же пользователи (например, user_id от 1 до 20) должны встречаться в orders несколько раз (по 2–4 заказа на пользователя), чтобы продемонстрировать связь 1:N.  
- Одни и те же заказы (order_id от 1 до 25) должны содержать по 2–3 разных товара в order_items.  
- Одни и те же товары (product_id) должны продаваться несколькими разными продавцами в offers.  
- Популярные пункты выдачи (point_id от 1 до 15) должны встречаться в deliveries чаще остальных.  
  
6. Типы связей между сущностями:  
- Рекурсивная 1:N в categories (родительские категории -> подкатегории).  
- 1:N: categories -> products, users -> orders, pickup_points -> deliveries.  
- M:N через связующие таблицы: products <-> sellers (через offers), users <-> offers (через cart_items и reviews), orders <-> offers (через order_items).  
- 1:1: orders -> payments и orders -> deliveries (каждый из 60 заказов имеет ровно 1 платеж и 1 доставку).  
  
7. Ограничения из соображений консистентности данных:  
- Дата заказа orders.order_dttm всегда строго позже даты регистрации пользователя users.registration_dttm.  
- Дата оплаты payments.payment_dttm всегда больше или равна orders.order_dttm.  
- Ожидаемая дата доставки deliveries.estimated_dt всегда больше даты заказа DATE(orders.order_dttm) на 2–7 дней.  
- Дата отзыва reviews.created_dttm всегда позже даты заказа orders.order_dttm, в котором этот пользователь купил данный offer_id (отзывы оставляют только реальные покупатели товара).  
- Если orders.status = 'delivered', то payments.status = 'completed' и deliveries.delivery_status = 'received'.  
- Если orders.status = 'cancelled', то deliveries.delivery_status = 'returned', а payments.status = 'refunded' или 'failed'.  
