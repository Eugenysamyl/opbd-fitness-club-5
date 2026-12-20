-- Задание 4. Сколько клиент заплатил и как давно приходил?
BEGIN;
SET LOCAL search_path = club;

-- Раньше дату регистрации не записывали. Старые даты оставляем пустыми.
ALTER TABLE clients ADD COLUMN registered_on date;
ALTER TABLE clients ALTER COLUMN registered_on SET DEFAULT CURRENT_DATE;

-- Индексы для запросов по датам.
CREATE INDEX visits_time ON visits(checked_at);
CREATE INDEX payments_time ON payments(paid_at);

-- Сначала складываем деньги по всем абонементам каждого клиента.
CREATE VIEW client_payments AS
SELECT p.client_id, SUM(t.amount) AS ltv
FROM payments t
JOIN passes p ON p.id = t.pass_id
WHERE t.paid_at <= LOCALTIMESTAMP
GROUP BY p.client_id;

-- Берём посещения из задания 3. MAX находит последнюю дату.
CREATE VIEW client_visits AS
SELECT client_id, COUNT(*) AS total_visits, DATE(MAX(checked_at)) AS last_visit
FROM fact_visits
WHERE checked_at <= LOCALTIMESTAMP
GROUP BY client_id;

-- В каждом из двух отчётов уже по одной строке на клиента.
-- COALESCE берёт первое непустое значение. Если визитов нет, берём дату регистрации.
CREATE VIEW client_metrics AS
SELECT c.id AS client_id, c.full_name,
       COALESCE(p.ltv, 0) AS ltv,
       COALESCE(v.total_visits, 0) AS total_visits,
       v.last_visit,
       CURRENT_DATE - COALESCE(v.last_visit, c.registered_on) AS inactive_days
FROM clients c
LEFT JOIN client_payments p ON p.client_id = c.id
LEFT JOIN client_visits v ON v.client_id = c.id;

GRANT SELECT ON client_metrics TO fitness_admin;
COMMIT;
