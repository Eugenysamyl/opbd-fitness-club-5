-- Задание 2. Рабочая база фитнес-клуба.
-- SERIAL автоматически выдаёт номер новой строке.
BEGIN;
CREATE SCHEMA club;
SET LOCAL search_path = club;

-- Карточки клиентов
CREATE TABLE clients (
    id SERIAL PRIMARY KEY,
    full_name text NOT NULL,
    phone text NOT NULL UNIQUE
);

-- Противопоказания храним отдельно для ограничения доступа
CREATE TABLE medical (
    client_id int PRIMARY KEY REFERENCES clients(id),
    contraindications text NOT NULL
);

-- Тарифы клуба
CREATE TABLE plans (
    id SERIAL PRIMARY KEY,
    title text UNIQUE NOT NULL,
    days int NOT NULL CHECK (days > 0),
    price numeric(12, 2) NOT NULL CHECK (price >= 0)
);

-- Абонементы, которые купили клиенты
CREATE TABLE passes (
    id SERIAL PRIMARY KEY,
    client_id int NOT NULL REFERENCES clients(id),
    plan_id int NOT NULL REFERENCES plans(id),
    starts date NOT NULL,
    ends date NOT NULL CHECK (ends >= starts)
);

-- Периоды заморозки
CREATE TABLE freezes (
    pass_id int REFERENCES passes(id),
    starts date NOT NULL,
    ends date NOT NULL CHECK (ends >= starts),
    PRIMARY KEY (pass_id, starts)
);

-- Оплата целиком или частями
CREATE TABLE payments (
    id SERIAL PRIMARY KEY,
    pass_id int NOT NULL REFERENCES passes(id),
    paid_at timestamp NOT NULL DEFAULT localtimestamp,
    amount numeric(12, 2) NOT NULL CHECK (amount > 0)
);

-- Сотрудник может совмещать две должности
CREATE TABLE staff (
    id SERIAL PRIMARY KEY,
    full_name text NOT NULL,
    is_admin boolean NOT NULL DEFAULT false,
    is_coach boolean NOT NULL DEFAULT false,
    CHECK (is_admin OR is_coach)
);

-- Например, йога и бокс
CREATE TABLE directions (
    id SERIAL PRIMARY KEY,
    title text NOT NULL UNIQUE
);

-- Залы клуба
CREATE TABLE rooms (
    id SERIAL PRIMARY KEY,
    title text NOT NULL UNIQUE
);

-- Инвентарь по залам
CREATE TABLE equipment (
    id SERIAL PRIMARY KEY,
    room_id int NOT NULL REFERENCES rooms(id),
    title text NOT NULL,
    quantity int NOT NULL CHECK (quantity >= 0),
    UNIQUE (room_id, title)
);

-- Расписание с датой и временем
CREATE TABLE sessions (
    id SERIAL PRIMARY KEY,
    direction_id int NOT NULL REFERENCES directions(id),
    coach_id int NOT NULL REFERENCES staff(id),
    room_id int NOT NULL REFERENCES rooms(id),
    starts_at timestamp NOT NULL,
    UNIQUE (room_id, starts_at),
    UNIQUE (coach_id, starts_at)
);

-- Бронь места на занятии
CREATE TABLE bookings (
    id SERIAL PRIMARY KEY,
    pass_id int NOT NULL REFERENCES passes(id),
    session_id int NOT NULL REFERENCES sessions(id),
    UNIQUE (pass_id, session_id)
);

-- Факт прихода по записи
CREATE TABLE visits (
    booking_id int PRIMARY KEY REFERENCES bookings(id),
    checked_at timestamp NOT NULL DEFAULT localtimestamp
);

-- Индексы для поиска по клиенту, дате, занятию и абонементу.
CREATE INDEX passes_client ON passes(client_id);
CREATE INDEX sessions_date ON sessions(starts_at);
CREATE INDEX bookings_session ON bookings(session_id);
CREATE INDEX payments_pass ON payments(pass_id);

COMMIT;
