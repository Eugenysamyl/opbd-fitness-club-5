-- ОПБД. Вариант 5. Фитнес-клуб
-- Задание 3. Триггеры, отчёт за месяц и доступ к данным
-- PostgreSQL 15+

BEGIN;
SET LOCAL search_path = club;

-- 1. NEW содержит данные брони, которую мы хотим сохранить.
CREATE FUNCTION validate_booking() RETURNS trigger AS $$
DECLARE
    lesson_day date;
    first_day date;
    last_day date;
BEGIN
    SELECT DATE(starts_at) INTO lesson_day
    FROM club.sessions
    WHERE id = NEW.session_id;

    SELECT starts, ends INTO first_day, last_day
    FROM club.passes
    WHERE id = NEW.pass_id;

    IF CURRENT_DATE > last_day THEN
        RAISE EXCEPTION 'Срок абонемента истёк';
    END IF;

    -- В первый и последний день заниматься можно.
    IF lesson_day < first_day OR lesson_day > last_day THEN
        RAISE EXCEPTION 'Занятие не входит в срок абонемента';
    END IF;

    IF EXISTS (
        SELECT 1 FROM club.freezes
        WHERE pass_id = NEW.pass_id
          AND (CURRENT_DATE BETWEEN starts AND ends
               OR lesson_day BETWEEN starts AND ends)
    ) THEN
        RAISE EXCEPTION 'Абонемент заморожен';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_pass
BEFORE INSERT OR UPDATE ON bookings
FOR EACH ROW EXECUTE FUNCTION validate_booking();

-- 2. Занятие может вести только сотрудник с должностью тренера.
CREATE FUNCTION check_coach() RETURNS trigger AS $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM club.staff
        WHERE id = NEW.coach_id AND is_coach
    ) THEN
        RAISE EXCEPTION 'Этот сотрудник не тренер';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_session_coach
BEFORE INSERT OR UPDATE OF coach_id ON sessions
FOR EACH ROW EXECUTE FUNCTION check_coach();

-- 3. При изменении тарифа записываем старую и новую цену.
-- Имя пользователя и время задаются по умолчанию в таблице журнала.
CREATE FUNCTION log_plan_price() RETURNS trigger AS $$
BEGIN
    IF OLD.price <> NEW.price THEN
        INSERT INTO audit.plan_prices (plan_id, old_price, new_price)
        VALUES (NEW.id, OLD.price, NEW.price);
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER save_price_change
AFTER UPDATE OF price ON plans
FOR EACH ROW EXECUTE FUNCTION log_plan_price();

-- 4. Одна строка в этом представлении означает один реальный визит.
-- Начинаем с visits, поэтому пропуски сюда не попадут.
CREATE VIEW fact_visits AS
SELECT v.booking_id, p.client_id, s.direction_id, s.starts_at, v.checked_at
FROM visits v
JOIN bookings b ON b.id = v.booking_id
JOIN passes p ON p.id = b.pass_id
JOIN sessions s ON s.id = b.session_id;

-- Передаём любую дату нужного месяца. DATE_TRUNC оставляет начало месяца.
CREATE FUNCTION attendance(report_date date)
RETURNS TABLE (direction text, visits_count bigint, clients_count bigint) AS $$
    SELECT d.title, COUNT(v.booking_id), COUNT(DISTINCT v.client_id)
    FROM club.directions d
    LEFT JOIN club.fact_visits v ON v.direction_id = d.id
        AND v.starts_at >= DATE_TRUNC('month', report_date::timestamp)
        AND v.starts_at < DATE_TRUNC('month', report_date::timestamp) + INTERVAL '1 month'
    GROUP BY d.title
    ORDER BY d.title;
$$ LANGUAGE sql;

-- 5. Список по занятиям. Если клиент не пришёл, checked_at остаётся пустым.
CREATE VIEW booking_list AS
SELECT b.id AS booking_id, c.full_name, d.title AS direction,
       s.starts_at, v.checked_at
FROM bookings b
JOIN passes p ON p.id = b.pass_id
JOIN clients c ON c.id = p.client_id
JOIN sessions s ON s.id = b.session_id
JOIN directions d ON d.id = s.direction_id
LEFT JOIN visits v ON v.booking_id = b.id;

-- 6. Два варианта карточки клиента.
CREATE VIEW admin_clients AS
SELECT id, full_name, phone FROM clients;

CREATE VIEW coach_clients AS
SELECT c.id, c.full_name, c.phone, m.contraindications
FROM clients c
LEFT JOIN medical m ON m.client_id = c.id;

-- Учебные роли действуют на всём сервере PostgreSQL.
-- При повторной установке в другую базу используем уже созданные роли клуба.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'fitness_admin') THEN
        CREATE ROLE fitness_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'fitness_coach') THEN
        CREATE ROLE fitness_coach NOLOGIN;
    END IF;
END;
$$;
GRANT USAGE ON SCHEMA club TO fitness_admin, fitness_coach;
GRANT SELECT ON booking_list, passes, plans, freezes, sessions, bookings,
    visits, directions, rooms, staff, fact_visits TO fitness_admin, fitness_coach;

-- Администратор оформляет записи. Последовательность выдаёт номер брони.
GRANT INSERT, UPDATE ON bookings TO fitness_admin;
GRANT USAGE ON SEQUENCE bookings_id_seq TO fitness_admin;
GRANT SELECT ON admin_clients, payments, equipment TO fitness_admin;

-- Из двух ролей читать противопоказания может только тренер.
REVOKE ALL ON medical FROM PUBLIC, fitness_admin;
REVOKE ALL ON coach_clients FROM PUBLIC, fitness_admin;
GRANT SELECT ON medical, coach_clients TO fitness_coach;
COMMIT;
