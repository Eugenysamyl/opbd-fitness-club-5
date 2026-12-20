-- После demo.sql выделяйте запросы по одному и нажимайте F5 в pgAdmin.

-- 1. Две записи Анны. У бокса поле checked_at пустое.
SELECT c.full_name, d.title, s.starts_at, v.checked_at
FROM club.bookings b
JOIN club.passes p ON p.id = b.pass_id
JOIN club.clients c ON c.id = p.client_id
JOIN club.sessions s ON s.id = b.session_id
JOIN club.directions d ON d.id = s.direction_id
LEFT JOIN club.visits v ON v.booking_id = b.id;

-- 2. В этом месяце у йоги одно посещение, у бокса ноль.
SELECT * FROM club.attendance(CURRENT_DATE);

-- 3. У Анны два платежа на 2500 рублей и один визит.
SELECT * FROM club.client_metrics ORDER BY client_id;

-- 4. Олег зарегистрировался 45 дней назад и ни разу не пришёл.
SELECT full_name, inactive_days
FROM club.client_metrics
WHERE inactive_days >= 30;

-- 5. У тренера есть доступ к противопоказаниям.
SET ROLE fitness_coach;
SELECT * FROM club.medical;
RESET ROLE;

-- Ниже примеры, где ожидается ошибка.
-- Выделите только саму команду без двух дефисов и выполните отдельно.
-- Проверяйте в день запуска demo.sql, пока у Анны действует абонемент.

-- Истёкший абонемент Олега:
-- INSERT INTO club.bookings (pass_id, session_id) VALUES (2, 1);

-- Замороженный абонемент Ирины:
-- INSERT INTO club.bookings (pass_id, session_id) VALUES (3, 1);

-- Попытка перенести сегодняшнюю запись Анны на завтра:
-- UPDATE club.bookings SET session_id = 3 WHERE id = 2;

-- У администратора нет доступа. Выполните три команды по очереди.
-- SET ROLE fitness_admin;
-- SELECT * FROM club.medical;
-- RESET ROLE;
