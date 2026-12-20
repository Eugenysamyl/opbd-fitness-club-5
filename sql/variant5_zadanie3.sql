-- Задание 3. Проверка абонемента, отчёт и права сотрудников.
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

-- 2. Одна строка в этом представлении означает один реальный визит.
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
        AND DATE_TRUNC('month', v.starts_at) = DATE_TRUNC('month', report_date::timestamp)
    GROUP BY d.title
    ORDER BY d.title;
$$ LANGUAGE sql;

-- 3. Общие права для тренера и администратора.
CREATE ROLE fitness_admin;
CREATE ROLE fitness_coach;
GRANT USAGE ON SCHEMA club TO fitness_admin, fitness_coach;
GRANT SELECT ON clients, passes, plans, freezes, sessions, bookings,
    visits, directions, rooms, staff, fact_visits TO fitness_admin, fitness_coach;

-- Администратор оформляет записи. Последовательность выдаёт номер брони.
GRANT INSERT, UPDATE ON bookings TO fitness_admin;
GRANT USAGE ON SEQUENCE bookings_id_seq TO fitness_admin;
GRANT SELECT ON payments, equipment TO fitness_admin;

-- Из двух ролей читать противопоказания может только тренер.
REVOKE ALL ON medical FROM PUBLIC, fitness_admin;
GRANT SELECT ON medical TO fitness_coach;
COMMIT;
