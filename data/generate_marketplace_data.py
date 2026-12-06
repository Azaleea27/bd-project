import csv
import random
from datetime import datetime, timedelta

random.seed(42)

OUT_DIR = "."
ROWS = 60

def stamp(value):
    return value.strftime("%Y-%m-%d %H:%M:%S")

def write_csv(filename, headers, rows):
    with open(f"{OUT_DIR}/{filename}", "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f, delimiter=",", quoting=csv.QUOTE_MINIMAL)
        writer.writerow(headers)
        writer.writerows(rows)

def random_dt(start, end):
    seconds = int((end - start).total_seconds())
    return start + timedelta(seconds=random.randint(0, seconds))

# 1. users
first_names = ["Александр", "Мария", "Дмитрий", "Анна", "Иван", "Екатерина",
               "Максим", "Алиса", "Михаил", "София", "Артём", "Дарья",
               "Никита", "Полина", "Егор", "Виктория", "Роман", "Арина"]
last_names = ["Иванов", "Петрова", "Смирнов", "Кузнецова", "Попов", "Соколова",
              "Лебедев", "Козлова", "Новиков", "Морозова", "Волков", "Зайцева"]
patronymics = ["Александрович", "Сергеевна", "Дмитриевич", "Андреевна",
               "Иванович", "Михайловна", "Олегович", "Владимировна"]
users = []
registrations = {}
for uid in range(1, ROWS + 1):
    full_name = f"{random.choice(last_names)} {random.choice(first_names)} {random.choice(patronymics)}"
    reg = random_dt(datetime(2025, 1, 1), datetime(2025, 12, 20, 23, 59, 59))
    registrations[uid] = reg
    users.append([uid, full_name, f"user{uid}@example.com",
                  f"+7{random.randint(9000000000, 9999999999)}", stamp(reg)])
write_csv("users.csv", ["user_id", "full_name", "email", "phone", "registration_dttm"], users)

# 2. pickup_points
cities = ["Москва", "Санкт-Петербург", "Казань", "Екатеринбург", "Новосибирск",
          "Нижний Новгород", "Самара", "Краснодар", "Пермь", "Тюмень",
          "Уфа", "Воронеж", "Омск", "Челябинск", "Ростов-на-Дону"]
streets = ["Ленина", "Мира", "Центральная", "Советская", "Пушкина", "Садовая",
           "Молодёжная", "Школьная", "Гагарина", "Комсомольская"]
points = []
for pid in range(1, ROWS + 1):
    address = f"г. {cities[(pid - 1) % len(cities)]}, ул. {streets[(pid * 3) % len(streets)]}, д. {100 + pid}"
    hours = random.choice(["09:00-21:00", "10:00-22:00"])
    points.append([pid, address, hours])
write_csv("pickup_points.csv", ["point_id", "address", "working_hours"], points)

# 3. sellers
sellers = []
for sid in range(1, ROWS + 1):
    inn_length = random.choice([10, 12])
    inn = str(random.randint(10 ** (inn_length - 1), 10 ** inn_length - 1))
    company = f"{random.choice(['ООО', 'ИП'])} «{random.choice(['Вектор', 'Горизонт', 'Профи', 'Комфорт', 'Техно', 'Альфа', 'Меридиан', 'Премьер'])}-{sid:02d}»"
    rating = "" if sid <= 5 else f"{random.uniform(3.00, 5.00):.2f}"
    sellers.append([sid, company, inn, rating])
write_csv("sellers.csv", ["seller_id", "company_name", "inn", "rating"], sellers)

# 4. categories: 10 roots and 50 children
root_names = ["Электроника", "Одежда", "Дом и сад", "Красота", "Спорт",
              "Книги", "Детские товары", "Автотовары", "Зоотовары", "Продукты"]
child_names = ["Аксессуары", "Для дома", "Повседневные", "Профессиональные",
               "Портативные", "Премиум", "Базовые", "Универсальные", "Новинки", "Классика"]
categories = []
for cid in range(1, 11):
    categories.append([cid, "", root_names[cid - 1]])
for cid in range(11, 61):
    parent = random.randint(1, 10)
    categories.append([cid, parent, f"{root_names[parent - 1]} — {child_names[(cid - 11) % 10]} {cid - 10}"])
write_csv("categories.csv", ["category_id", "parent_category_id", "category_name"], categories)

# 5. products
product_types = [
    ("Смартфон", "с ярким экраном и ёмким аккумулятором"),
    ("Рюкзак", "из прочного материала с несколькими отделениями"),
    ("Кофемашина", "для приготовления ароматного кофе дома"),
    ("Кроссовки", "с удобной амортизирующей подошвой"),
    ("Настольная лампа", "с регулируемым углом наклона"),
    ("Наушники", "с чистым звучанием и удобной посадкой"),
    ("Термос", "с надёжной теплоизоляцией"),
    ("Плед", "мягкий и приятный на ощупь"),
    ("Фитнес-браслет", "для отслеживания повседневной активности"),
    ("Беспроводная мышь", "с точным сенсором и эргономичной формой"),
    ("Куртка", "для комфортной носки в прохладную погоду"),
    ("Набор посуды", "из долговечных и безопасных материалов")
]
products = []
for pid in range(1, ROWS + 1):
    kind, detail = product_types[(pid - 1) % len(product_types)]
    products.append([pid, random.randint(11, 60), f"{kind} {['Urban', 'Classic', 'Pro', 'Lite', 'Plus'][pid % 5]} {pid}",
                     f"Практичный товар: {detail}. Подходит для ежедневного использования." if pid % 4 else ""])
write_csv("products.csv", ["product_id", "category_id", "title", "description"], products)

# 6. offers: every product has an offer; products 1-10 have multiple sellers.
offers = []
offer_pairs = []
for pid in range(1, 61):
    sid = pid
    offer_pairs.append((pid, sid))
for pid in range(1, 11):
    offer_pairs[pid - 1] = (pid, pid)
    offer_pairs.append((pid, pid + 10))
# Keep exactly 60 offers and ensure pair uniqueness:
offer_pairs = offer_pairs[:60]
for oid, (pid, sid) in enumerate(offer_pairs, 1):
    offers.append([oid, pid, sid, f"{random.uniform(100, 50000):.2f}", random.randint(0, 500)])
write_csv("offers.csv", ["offer_id", "product_id", "seller_id", "price", "stock_quantity"], offers)

# 7. cart_items: unique (user_id, offer_id)
cart_items = []
cart_pairs = set()
for i in range(ROWS):
    uid = i + 1
    oid = ((i * 7) % ROWS) + 1
    while (uid, oid) in cart_pairs:
        oid = (oid % ROWS) + 1
    cart_pairs.add((uid, oid))
    cart_items.append([uid, oid, random.randint(1, 5)])
write_csv("cart_items.csv", ["user_id", "offer_id", "quantity"], cart_items)

# 8. orders: users 1-20 receive exactly 3 orders each.
statuses = ["created", "paid", "assembling", "shipped", "delivered", "cancelled"]
orders = []
order_users = {}
order_dates = {}
for oid in range(1, ROWS + 1):
    uid = ((oid - 1) % 20) + 1
    earliest = registrations[uid] + timedelta(days=1)
    start = max(datetime(2026, 1, 1), earliest)
    order_dt = random_dt(start, datetime(2026, 11, 30, 23, 59, 59))
    status = statuses[(oid - 1) % len(statuses)]
    order_users[oid] = uid
    order_dates[oid] = order_dt
    orders.append([oid, uid, stamp(order_dt), "0.00", status])

# 9. order_items: exactly 60 rows. Orders 1-25 have 2 or 3 items;
# orders 26-35 have one item; orders 36-60 have no items.
order_items = []
order_offer_pairs = set()
purchase_map = {}  # (user_id, offer_id) -> order_id
offer_ids_by_user = {uid: set() for uid in range(1, 61)}
order_item_counts = {}
for oid in range(1, 26):
    count = 3 if oid <= 10 else 2
    uid = order_users[oid]
    order_item_counts[oid] = count
    for _ in range(count):
        candidates = [x for x in range(1, 61)
                      if (oid, x) not in order_offer_pairs and x not in offer_ids_by_user[uid]]
        offer_id = random.choice(candidates)
        order_offer_pairs.add((oid, offer_id))
        offer_ids_by_user[uid].add(offer_id)
        price = float(offers[offer_id - 1][3])
        qty = random.randint(1, 5)
        order_items.append([oid, offer_id, qty, f"{price:.2f}"])
        purchase_map[(uid, offer_id)] = oid
for oid in range(26, 36):
    uid = order_users[oid]
    candidates = [x for x in range(1, 61) if x not in offer_ids_by_user[uid]]
    offer_id = random.choice(candidates)
    offer_ids_by_user[uid].add(offer_id)
    price = float(offers[offer_id - 1][3])
    qty = random.randint(1, 5)
    order_items.append([oid, offer_id, qty, f"{price:.2f}"])
    purchase_map[(uid, offer_id)] = oid

# Calculate exact order totals from order_items.
totals = {oid: 0.0 for oid in range(1, 61)}
for oid, offer_id, qty, price in order_items:
    totals[oid] += qty * float(price)
for row in orders:
    row[3] = f"{totals[row[0]]:.2f}"
write_csv("orders.csv", ["order_id", "user_id", "order_dttm", "total_cost", "status"], orders)
write_csv("order_items.csv", ["order_id", "offer_id", "quantity", "price_at_purchase"], order_items)

# 10. payments: exactly one payment per order, payment time >= order time.
payment_methods = ["card", "sbp", "cash"]
payments = []
for oid in range(1, ROWS + 1):
    order_dt = order_dates[oid]
    payment_dt = order_dt + timedelta(minutes=random.randint(0, 1440))
    order_status = orders[oid - 1][4]
    if order_status == "delivered":
        pay_status = "completed"
    elif order_status == "cancelled":
        pay_status = random.choice(["refunded", "failed"])
    else:
        pay_status = random.choice(["pending", "completed", "failed"])
    payments.append([oid, oid, stamp(payment_dt), random.choice(payment_methods), pay_status])
write_csv("payments.csv", ["payment_id", "order_id", "payment_dttm", "payment_method", "status"], payments)

# 11. deliveries: one per order; popular points 1-15 occur more often.
delivery_statuses = ["preparing", "in_transit", "arrived", "received", "returned"]
deliveries = []
for oid in range(1, ROWS + 1):
    order_dt = order_dates[oid]
    point_id = random.choices(range(1, 61), weights=[8 if p <= 15 else 1 for p in range(1, 61)])[0]
    order_status = orders[oid - 1][4]
    if order_status == "delivered":
        delivery_status = "received"
    elif order_status == "cancelled":
        delivery_status = "returned"
    else:
        delivery_status = random.choice(["preparing", "in_transit", "arrived"])
    tracking = "" if delivery_status == "preparing" and sum(
        1 for r in deliveries if r[5] == "preparing" and r[3] == ""
    ) < 5 and oid <= 5 else f"TRK-2026-{oid:05d}"
    estimated = (order_dt.date() + timedelta(days=random.randint(2, 7))).isoformat()
    deliveries.append([oid, oid, point_id, tracking, estimated, delivery_status])
write_csv("deliveries.csv", ["delivery_id", "order_id", "point_id", "tracking_number", "estimated_dt", "delivery_status"], deliveries)

# 12. reviews: 60 unique buyer/offer pairs, all after the purchase date.
reviews = []
review_pairs = list(purchase_map.items())
# There are 60 purchased (user, offer) pairs because order_items contains 60 rows.
for rid, ((uid, offer_id), oid) in enumerate(review_pairs, 1):
    created = order_dates[oid] + timedelta(days=random.randint(1, 30))
    comment = random.choice([
        "Хорошее качество, товар соответствует описанию.",
        "Покупкой доволен, всё работает отлично.",
        "Удобный товар, рекомендую.",
        "Доставка прошла без проблем.",
        ""
    ])
    reviews.append([rid, uid, offer_id, random.randint(1, 5), comment, stamp(created)])
write_csv("reviews.csv", ["review_id", "user_id", "offer_id", "rating", "comment_text", "created_dttm"], reviews)

print("Готово: создано 12 CSV-файлов по 60 строк данных в каждом.")
