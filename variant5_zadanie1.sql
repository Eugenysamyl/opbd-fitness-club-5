-- Задание 1. Сначала разберём только таблицу из условия.
BEGIN;
CREATE SCHEMA norm;
SET LOCAL search_path = norm;

-- Имя и телефон храним один раз на каждого клиента.
CREATE TABLE clients (
    id int PRIMARY KEY,
    full_name text NOT NULL,
    phone text UNIQUE NOT NULL
);

CREATE TABLE plans (
    id int PRIMARY KEY,
    title text UNIQUE NOT NULL,
    price numeric(12, 2) NOT NULL CHECK (price >= 0)
);

CREATE TABLE coaches (
    id int PRIMARY KEY,
    full_name text NOT NULL
);

CREATE TABLE activities (
    id int PRIMARY KEY,
    title text UNIQUE NOT NULL
);

-- Один клиент может купить несколько абонементов.
CREATE TABLE passes (
    id int PRIMARY KEY,
    client_id int NOT NULL REFERENCES clients(id),
    plan_id int NOT NULL REFERENCES plans(id),
    starts date NOT NULL,
    ends date NOT NULL CHECK (ends >= starts)
);

-- Недельное расписание. Понедельник = 1, воскресенье = 7.
CREATE TABLE slots (
    id int PRIMARY KEY,
    activity_id int NOT NULL REFERENCES activities(id),
    coach_id int NOT NULL REFERENCES coaches(id),
    weekday int NOT NULL CHECK (weekday BETWEEN 1 AND 7),
    at_time time NOT NULL,
    UNIQUE (coach_id, weekday, at_time)
);

-- Для записи достаточно двух номеров.
CREATE TABLE enrollments (
    pass_id int REFERENCES passes(id),
    slot_id int REFERENCES slots(id),
    PRIMARY KEY (pass_id, slot_id)
);

COMMIT;
