-- ОПБД. Вариант 5. Фитнес-клуб
-- Задание 1. Нормализация исходной таблицы до 3НФ и BCNF
-- PostgreSQL 15+

-- Схема norm независима от рабочей схемы club.
BEGIN;
CREATE SCHEMA norm;
SET LOCAL search_path = norm;

-- 1. Клиенты
CREATE TABLE clients (
    id int PRIMARY KEY,
    full_name text NOT NULL,
    phone text UNIQUE NOT NULL
);
COMMENT ON TABLE clients IS 'Телефон указываем один раз для каждого клиента';

-- 2. Тарифы
CREATE TABLE plans (
    id int PRIMARY KEY,
    title text UNIQUE NOT NULL,
    price numeric(12, 2) NOT NULL CHECK (price >= 0)
);
COMMENT ON TABLE plans IS 'Цена относится к тарифу';

-- 3. Тренеры
CREATE TABLE coaches (
    id int PRIMARY KEY,
    full_name text NOT NULL
);
COMMENT ON TABLE coaches IS 'Однофамильцев различаем по номеру';

-- 4. Направления
CREATE TABLE activities (
    id int PRIMARY KEY,
    title text UNIQUE NOT NULL
);
COMMENT ON TABLE activities IS 'Название направления, например йога';

-- 5. Абонементы
CREATE TABLE passes (
    id int PRIMARY KEY,
    client_id int NOT NULL REFERENCES clients(id),
    plan_id int NOT NULL REFERENCES plans(id),
    starts date NOT NULL,
    ends date NOT NULL CHECK (ends >= starts)
);
COMMENT ON TABLE passes IS 'У каждого купленного абонемента свой срок';

-- 6. Расписание на неделю
CREATE TABLE slots (
    id int PRIMARY KEY,
    activity_id int NOT NULL REFERENCES activities(id),
    coach_id int NOT NULL REFERENCES coaches(id),
    weekday int NOT NULL CHECK (weekday BETWEEN 1 AND 7),
    at_time time NOT NULL,
    UNIQUE (coach_id, weekday, at_time)
);
COMMENT ON TABLE slots IS 'Дни недели от 1 (понедельник) до 7 (воскресенье)';

-- 7. Запись на занятие
CREATE TABLE enrollments (
    pass_id int REFERENCES passes(id),
    slot_id int REFERENCES slots(id),
    PRIMARY KEY (pass_id, slot_id)
);
COMMENT ON TABLE enrollments IS 'Один абонемент подходит для нескольких занятий';

CREATE INDEX idx_slots_activity ON slots(activity_id);
CREATE INDEX idx_passes_client ON passes(client_id);
CREATE INDEX idx_enrollments_slot ON enrollments(slot_id);

-- Пример из таблицы в docs/normalization.md
INSERT INTO clients VALUES (1, 'Анна Волкова', '+70000000001');
INSERT INTO plans VALUES (1, 'Месяц', 2500);
INSERT INTO coaches VALUES (1, 'Петров'), (2, 'Орлова');
INSERT INTO activities VALUES (1, 'Йога'), (2, 'Бокс');
INSERT INTO passes VALUES (1, 1, 1, '2026-04-01', '2026-04-30');
INSERT INTO slots VALUES (1, 1, 1, 1, '10:00'), (2, 2, 2, 3, '18:00');
INSERT INTO enrollments VALUES (1, 1), (1, 2);

-- Собираем два занятия Анны из семи связанных таблиц.
SELECT c.full_name, c.phone, t.title AS plan, p.starts, p.ends,
       k.full_name AS coach, a.title AS activity, s.weekday, s.at_time, t.price
FROM enrollments e
JOIN passes p ON p.id = e.pass_id
JOIN clients c ON c.id = p.client_id
JOIN plans t ON t.id = p.plan_id
JOIN slots s ON s.id = e.slot_id
JOIN coaches k ON k.id = s.coach_id
JOIN activities a ON a.id = s.activity_id
ORDER BY s.weekday, s.at_time;

COMMIT;
