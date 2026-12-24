-- Допуск, вариант 12. MySQL
-- Самылкин Евгений Константинович, РПО-25/5
-- Использую отдельную учебную базу. Выполняю блоки по номерам.
-- Для заданий 2 и 3 нужны два подключения к одной базе, А и Б.
-- Если выполнить в каждом окне запрос ниже, номера должны отличаться.
-- SELECT CONNECTION_ID();

-- 0. Подготовка (А). Запускаю один раз в пустой базе.
CREATE TABLE accounts12 (
    id INTEGER PRIMARY KEY,
    balance DECIMAL(10, 2) NOT NULL CHECK (balance >= 0),
    version INTEGER NOT NULL DEFAULT 1
) ENGINE=InnoDB;

INSERT INTO accounts12 (id, balance) VALUES (1, 1000), (2, 500);

-- Задание 1. Пополняю первый счёт на 200 рублей.

-- 1.1 (А). Строка останется заблокированной до конца транзакции.
START TRANSACTION;
SELECT balance FROM accounts12 WHERE id = 1 FOR UPDATE;

-- 1.2 (А). Меняю баланс и сохраняю результат.
UPDATE accounts12
SET balance = balance + 200, version = version + 1
WHERE id = 1;
COMMIT;

-- 1.3 (А). При первом запуске получаю 1200.00.
SELECT balance FROM accounts12 WHERE id = 1;

-- Задание 2. Взаимоблокировка.
-- Два окна оставляю открытыми. Между шагами 2.1 и 2.4 не делаю COMMIT.

-- 2.1 (А). Занимаю первую строку.
START TRANSACTION;
SELECT balance FROM accounts12 WHERE id = 1 FOR UPDATE;

-- 2.2 (Б). Занимаю вторую строку.
START TRANSACTION;
SELECT balance FROM accounts12 WHERE id = 2 FOR UPDATE;

-- 2.3 (А). Запрос начнёт ждать. Сразу переключаюсь в Б.
SELECT balance FROM accounts12 WHERE id = 2 FOR UPDATE;

-- 2.4 (Б). Теперь Б тоже ждёт А. В одном из окон появится ошибка.
SELECT balance FROM accounts12 WHERE id = 1 FOR UPDATE;

-- 1213 (Deadlock found when trying to get lock).
-- InnoDB сам отменит одну транзакцию. Во второй делаю откат для чистоты примера.
-- 2.5 (А и Б). Выполняю в обоих окнах после завершения запросов.
ROLLBACK;

-- Задание 3. Два обычных чтения при REPEATABLE READ.

-- 3.0 (А). Сначала возвращаю баланс к 1000, чтобы пример работал отдельно.
START TRANSACTION;
UPDATE accounts12 SET balance = 1000, version = version + 1 WHERE id = 1;
COMMIT;

-- 3.1 (А). Уровень задаю до START TRANSACTION. Он действует на следующую транзакцию.
SET TRANSACTION ISOLATION LEVEL REPEATABLE READ;
START TRANSACTION;
SELECT balance FROM accounts12 WHERE id = 1;

-- 3.2 (Б). Меняю баланс на 1300 и подтверждаю изменение.
START TRANSACTION;
UPDATE accounts12 SET balance = balance + 300, version = version + 1 WHERE id = 1;
COMMIT;
SELECT balance FROM accounts12 WHERE id = 1;

-- 3.3 (А). В той же транзакции снова получаю 1000.
SELECT balance FROM accounts12 WHERE id = 1;
COMMIT;

-- 3.4 (А). После COMMIT вижу 1300.
SELECT balance FROM accounts12 WHERE id = 1;
