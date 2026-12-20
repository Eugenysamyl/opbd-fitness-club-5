-- ОПБД. Вариант 5. Фитнес-клуб
-- Задание 4. Миграция для расчёта LTV и оценки риска ухода
-- PostgreSQL 15+

-- До запуска нужны задания 2 и 3. Старые строки сохраняются.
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
SELECT client_id, COUNT(*) AS total_visits,
       DATE(MAX(checked_at)) AS last_visit,
       COUNT(*) FILTER (WHERE checked_at >= LOCALTIMESTAMP - INTERVAL '30 days') AS visits_30
FROM fact_visits
WHERE checked_at <= LOCALTIMESTAMP
GROUP BY client_id;

-- В каждом из двух отчётов уже по одной строке на клиента.
-- COALESCE берёт первое непустое значение. Если визитов нет, берём дату регистрации.
CREATE VIEW client_metrics AS
SELECT c.id AS client_id, c.full_name,
       COALESCE(p.ltv, 0) AS ltv,
       COALESCE(v.total_visits, 0) AS total_visits,
       COALESCE(v.visits_30, 0) AS visits_30,
       v.last_visit,
       CURRENT_DATE - COALESCE(v.last_visit, c.registered_on) AS inactive_days
FROM clients c
LEFT JOIN client_payments p ON p.client_id = c.id
LEFT JOIN client_visits v ON v.client_id = c.id;

-- Кто не приходил хотя бы 30 дней? Исключаем действующие заморозки.
CREATE VIEW churn_risk AS
SELECT m.client_id, m.full_name, m.last_visit, m.inactive_days, m.ltv
FROM client_metrics m
WHERE m.inactive_days >= 30
  AND NOT EXISTS (
      SELECT 1 FROM passes p
      JOIN freezes f ON f.pass_id = p.id
      WHERE p.client_id = m.client_id
        AND CURRENT_DATE BETWEEN p.starts AND p.ends
        AND CURRENT_DATE BETWEEN f.starts AND f.ends
  );

GRANT SELECT ON client_metrics, churn_risk TO fitness_admin;
COMMIT;
