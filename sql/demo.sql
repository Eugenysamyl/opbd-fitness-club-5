-- Данные для примера. Запускаем один раз в пустой схеме club после задания 4.
BEGIN;
SET LOCAL search_path = club;

INSERT INTO clients (full_name, phone, registered_on) VALUES
    ('Анна Волкова', '+70000000001', CURRENT_DATE - 29),
    ('Олег Соколов', '+70000000002', CURRENT_DATE - 45),
    ('Ирина Смирнова', '+70000000003', CURRENT_DATE - 5);

INSERT INTO medical (client_id, contraindications) VALUES (1, 'Учебный пример');
INSERT INTO plans (title, days, price) VALUES ('Месяц', 30, 2500);

-- У Анны последний день, у Олега срок прошёл, у Ирины заморозка.
INSERT INTO passes (client_id, plan_id, starts, ends) VALUES
    (1, 1, CURRENT_DATE - 29, CURRENT_DATE),
    (2, 1, CURRENT_DATE - 45, CURRENT_DATE - 16),
    (3, 1, CURRENT_DATE - 5, CURRENT_DATE + 24);

INSERT INTO freezes (pass_id, starts, ends)
VALUES (3, CURRENT_DATE, CURRENT_DATE + 2);

INSERT INTO payments (pass_id, amount) VALUES (1, 1000), (1, 1500);
INSERT INTO staff (full_name, is_coach, is_admin) VALUES
    ('Иван Петров', true, false),
    ('Ольга Орлова', true, true),
    ('Алексей Иванов', false, true);
INSERT INTO rooms (title) VALUES ('А'), ('Б');
INSERT INTO equipment (room_id, title, quantity) VALUES (1, 'Коврик', 10);
INSERT INTO directions (title) VALUES ('Йога'), ('Бокс');

-- Занятия 1 и 2 сегодня. Занятие 3 завтра.
INSERT INTO sessions (direction_id, coach_id, room_id, starts_at) VALUES
    (1, 1, 1, LOCALTIMESTAMP),
    (2, 2, 2, CURRENT_DATE + TIME '18:00'),
    (1, 1, 1, CURRENT_DATE + 1 + TIME '10:00');

-- Анна записалась два раза, а пришла один раз.
SET LOCAL ROLE fitness_admin;
INSERT INTO bookings (pass_id, session_id) VALUES (1, 1), (1, 2);
RESET ROLE;
INSERT INTO visits (booking_id) VALUES (1);
COMMIT;
