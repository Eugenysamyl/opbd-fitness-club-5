-- ОПБД. Вариант 5. Фитнес-клуб
-- Задание 2. Рабочая схема клуба и журнал изменения цен
-- PostgreSQL 15+

BEGIN;
CREATE SCHEMA club;
SET LOCAL search_path = club;

-- 1. Клиенты
CREATE TABLE clients (
    id SERIAL PRIMARY KEY,
    full_name text NOT NULL,
    phone text NOT NULL UNIQUE
);
COMMENT ON TABLE clients IS 'Имя и телефон клиента';

-- 2. Медицинские сведения
CREATE TABLE medical (
    client_id int PRIMARY KEY REFERENCES clients(id),
    contraindications text NOT NULL
);
COMMENT ON TABLE medical IS 'Противопоказания доступны тренеру';

-- 3. Тарифы
CREATE TABLE plans (
    id SERIAL PRIMARY KEY,
    title text UNIQUE NOT NULL,
    days int NOT NULL CHECK (days > 0),
    price numeric(12, 2) NOT NULL CHECK (price >= 0)
);
COMMENT ON TABLE plans IS 'Срок в днях и текущая цена';

-- 4. Абонементы
CREATE TABLE passes (
    id SERIAL PRIMARY KEY,
    client_id int NOT NULL REFERENCES clients(id),
    plan_id int NOT NULL REFERENCES plans(id),
    starts date NOT NULL,
    ends date NOT NULL CHECK (ends >= starts)
);
COMMENT ON TABLE passes IS 'Даты действия включают последний день';

-- 5. Заморозки
CREATE TABLE freezes (
    pass_id int REFERENCES passes(id),
    starts date NOT NULL,
    ends date NOT NULL CHECK (ends >= starts),
    PRIMARY KEY (pass_id, starts)
);
COMMENT ON TABLE freezes IS 'Периоды, когда нельзя пользоваться абонементом';

-- 6. Оплаты
CREATE TABLE payments (
    id SERIAL PRIMARY KEY,
    pass_id int NOT NULL REFERENCES passes(id),
    paid_at timestamp NOT NULL DEFAULT localtimestamp,
    amount numeric(12, 2) NOT NULL CHECK (amount > 0)
);
COMMENT ON TABLE payments IS 'Одну покупку можно оплатить частями';

-- 7. Сотрудники
CREATE TABLE staff (
    id SERIAL PRIMARY KEY,
    full_name text NOT NULL,
    is_admin boolean NOT NULL DEFAULT false,
    is_coach boolean NOT NULL DEFAULT false,
    CHECK (is_admin OR is_coach)
);
COMMENT ON TABLE staff IS 'Тренер может совмещать работу с должностью администратора';

-- 8. Направления
CREATE TABLE directions (
    id SERIAL PRIMARY KEY,
    title text NOT NULL UNIQUE
);
COMMENT ON TABLE directions IS 'Виды тренировок';

-- 9. Залы
CREATE TABLE rooms (
    id SERIAL PRIMARY KEY,
    title text NOT NULL UNIQUE
);
COMMENT ON TABLE rooms IS 'Залы фитнес-клуба';

-- 10. Инвентарь
CREATE TABLE equipment (
    id SERIAL PRIMARY KEY,
    room_id int NOT NULL REFERENCES rooms(id),
    title text NOT NULL,
    quantity int NOT NULL CHECK (quantity >= 0),
    UNIQUE (room_id, title)
);
COMMENT ON TABLE equipment IS 'Количество предметов каждого вида в зале';

-- 11. Групповые занятия
CREATE TABLE sessions (
    id SERIAL PRIMARY KEY,
    direction_id int NOT NULL REFERENCES directions(id),
    coach_id int NOT NULL REFERENCES staff(id),
    room_id int NOT NULL REFERENCES rooms(id),
    starts_at timestamp NOT NULL,
    UNIQUE (room_id, starts_at),
    UNIQUE (coach_id, starts_at)
);
COMMENT ON TABLE sessions IS 'Занятие с тренером в конкретном зале';

-- 12. Бронирование
CREATE TABLE bookings (
    id SERIAL PRIMARY KEY,
    pass_id int NOT NULL REFERENCES passes(id),
    session_id int NOT NULL REFERENCES sessions(id),
    UNIQUE (pass_id, session_id)
);
COMMENT ON TABLE bookings IS 'Какой абонемент использовали для записи на занятие';

-- 13. Посещения
CREATE TABLE visits (
    booking_id int PRIMARY KEY REFERENCES bookings(id),
    checked_at timestamp NOT NULL DEFAULT localtimestamp
);
COMMENT ON TABLE visits IS 'Не более одной отметки о приходе на бронь';

-- Индексы для поиска по клиенту, дате, занятию и абонементу.
CREATE INDEX passes_client ON passes(client_id);
CREATE INDEX sessions_date ON sessions(starts_at);
CREATE INDEX bookings_session ON bookings(session_id);
CREATE INDEX payments_pass ON payments(pass_id);

CREATE INDEX idx_sessions_direction ON sessions(direction_id);
CREATE INDEX idx_passes_plan ON passes(plan_id);

-- В отдельной схеме храним историю цен. Её заполняет триггер из задания 3.
CREATE SCHEMA audit;
CREATE TABLE audit.plan_prices (
    id SERIAL PRIMARY KEY,
    plan_id int NOT NULL REFERENCES club.plans(id),
    old_price numeric(12, 2) NOT NULL,
    new_price numeric(12, 2) NOT NULL,
    changed_by text NOT NULL DEFAULT CURRENT_USER,
    changed_at timestamp NOT NULL DEFAULT LOCALTIMESTAMP
);
COMMENT ON TABLE audit.plan_prices IS 'Кто, когда и на сколько изменил цену тарифа';

COMMIT;
