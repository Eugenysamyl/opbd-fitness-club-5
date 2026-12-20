-- После demo.sql выделяйте запросы по одному и нажимайте F5 в pgAdmin.

-- 1. Две записи Анны. У бокса поле checked_at пустое.
SELECT * FROM club.booking_list ORDER BY booking_id;

-- 2. В этом месяце у йоги одно посещение, у бокса ноль.
SELECT * FROM club.attendance(CURRENT_DATE);

-- 3. У Анны два платежа на 2500 рублей и один визит.
SELECT * FROM club.client_metrics ORDER BY client_id;

-- 4. Олег зарегистрировался 45 дней назад и ни разу не пришёл.
SELECT * FROM club.churn_risk;

-- 5. Сравните карточки клиента под двумя ролями.
SET ROLE fitness_admin;
SELECT * FROM club.admin_clients ORDER BY id;
RESET ROLE;

SET ROLE fitness_coach;
SELECT * FROM club.coach_clients ORDER BY id;
SELECT * FROM club.medical;
RESET ROLE;

-- 6. Выделите весь блок от BEGIN до ROLLBACK.
-- Журнал покажет одну смену цены. Откат вернёт тариф и журнал в прежнее состояние.
BEGIN;
UPDATE club.plans SET price = 2700 WHERE id = 1;
SELECT * FROM audit.plan_prices ORDER BY id;
ROLLBACK;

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

-- Сотрудник № 3 работает только администратором.
-- UPDATE club.sessions SET coach_id = 3 WHERE id = 1;
