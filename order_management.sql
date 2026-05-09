-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Хост: 127.0.0.1
-- Время создания: Май 09 2026 г., 16:22
-- Версия сервера: 10.4.32-MariaDB
-- Версия PHP: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- База данных: `order_management`
--

DELIMITER $$
--
-- Процедуры
--
CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_create_order` (IN `p_client_id` INT, IN `p_user_id` INT, IN `p_status` VARCHAR(50), IN `p_total` DECIMAL(10,2))   BEGIN
    INSERT INTO orders (client_id, user_id, status, total)
    VALUES (p_client_id, p_user_id, p_status, p_total);
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_get_orders_by_client` (IN `p_client_id` INT)   BEGIN
    SELECT 
        order_id,
        order_date,
        status,
        total
    FROM orders
    WHERE client_id = p_client_id
    ORDER BY order_date DESC;
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_register_user` (IN `p_login` VARCHAR(80), IN `p_salt` VARCHAR(32), IN `p_hash` VARCHAR(64), IN `p_fullname` VARCHAR(150), IN `p_email` VARCHAR(150), IN `p_role_id` INT, IN `p_dept_id` INT)   BEGIN
    -- Проверка на уникальность логина
    IF EXISTS (SELECT 1 FROM users WHERE login = p_login) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Логин уже занят';
    END IF;

    -- Проверка на уникальность email
    IF EXISTS (SELECT 1 FROM users WHERE email = p_email) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Email уже зарегистрирован';
    END IF;

    -- Вставка нового пользователя
    INSERT INTO users (
        login,
        password_salt,
        password_hash,
        full_name,
        email,
        role_id,
        created_at
    ) VALUES (
        p_login,
        p_salt,
        p_hash,
        p_fullname,
        p_email,
        p_role_id,
        NOW()
    );
END$$

CREATE DEFINER=`root`@`localhost` PROCEDURE `sp_update_order_status` (IN `p_order_id` INT, IN `p_status` VARCHAR(50))   BEGIN
    UPDATE orders
    SET status = p_status
    WHERE order_id = p_order_id;
END$$

DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `clients`
--

CREATE TABLE `clients` (
  `client_id` int(11) NOT NULL,
  `full_name` varchar(100) NOT NULL,
  `phone` varchar(20) NOT NULL,
  `email` varchar(100) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `clients`
--

INSERT INTO `clients` (`client_id`, `full_name`, `phone`, `email`, `created_at`) VALUES
(1, 'ООО Ромашка', '+79990000001', 'romashka@mail.com', '2026-05-05 18:33:02'),
(2, 'ИП Иванов', '+79990000002', 'ipivanov@mail.com', '2026-05-05 18:33:02'),
(3, 'ООО Вектор', '+79990000003', 'vector@mail.com', '2026-05-05 18:33:02');

-- --------------------------------------------------------

--
-- Структура таблицы `orders`
--

CREATE TABLE `orders` (
  `order_id` int(11) NOT NULL,
  `client_id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `order_date` datetime NOT NULL DEFAULT current_timestamp(),
  `status` varchar(50) NOT NULL,
  `total` decimal(10,2) NOT NULL CHECK (`total` >= 0),
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `orders`
--

INSERT INTO `orders` (`order_id`, `client_id`, `user_id`, `order_date`, `status`, `total`, `created_at`, `updated_at`) VALUES
(1, 1, 2, '2026-05-05 18:33:02', 'Отменен', 71500.00, '2026-05-05 18:33:02', NULL),
(2, 2, 3, '2026-05-05 18:33:02', 'Завершен', 3000.00, '2026-05-05 18:33:02', '2026-05-06 14:41:25'),
(3, 3, 2, '2026-05-05 18:33:02', 'Завершен', 1500.00, '2026-05-05 18:33:02', NULL),
(4, 1, 2, '2026-05-06 14:29:11', 'Новый', 5000.00, '2026-05-06 14:29:11', NULL),
(5, 1, 2, '2026-05-06 14:32:00', 'Новый', 5000.00, '2026-05-06 14:32:00', NULL),
(6, 1, 2, '2026-05-06 19:18:16', 'Новый', 2000.00, '2026-05-06 19:18:16', NULL),
(7, 1, 1, '2026-05-08 19:42:39', 'Новый', 0.00, '2026-05-08 19:42:28', NULL);

--
-- Триггеры `orders`
--
DELIMITER $$
CREATE TRIGGER `trg_order_status_audit` AFTER UPDATE ON `orders` FOR EACH ROW BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO order_status_log (
            order_id,
            old_status,
            new_status
        )
        VALUES (
            OLD.order_id,
            OLD.status,
            NEW.status
        );
    END IF;
END
$$
DELIMITER ;
DELIMITER $$
CREATE TRIGGER `trg_orders_updated_at` BEFORE UPDATE ON `orders` FOR EACH ROW BEGIN
    SET NEW.updated_at = NOW();
END
$$
DELIMITER ;

-- --------------------------------------------------------

--
-- Структура таблицы `order_items`
--

CREATE TABLE `order_items` (
  `item_id` int(11) NOT NULL,
  `order_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `quantity` int(11) NOT NULL CHECK (`quantity` > 0),
  `price` decimal(10,2) NOT NULL CHECK (`price` >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `order_items`
--

INSERT INTO `order_items` (`item_id`, `order_id`, `product_id`, `quantity`, `price`) VALUES
(1, 1, 1, 1, 70000.00),
(2, 1, 2, 1, 1500.00),
(3, 2, 3, 1, 3000.00),
(4, 3, 2, 1, 1500.00);

-- --------------------------------------------------------

--
-- Структура таблицы `order_status_log`
--

CREATE TABLE `order_status_log` (
  `log_id` int(11) NOT NULL,
  `order_id` int(11) NOT NULL,
  `old_status` varchar(50) DEFAULT NULL,
  `new_status` varchar(50) DEFAULT NULL,
  `changed_at` datetime DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `order_status_log`
--

INSERT INTO `order_status_log` (`log_id`, `order_id`, `old_status`, `new_status`, `changed_at`) VALUES
(1, 1, 'Завершен', 'Отменен', '2026-05-06 14:39:38'),
(2, 2, 'В обработке', 'Завершен', '2026-05-06 14:41:25');

-- --------------------------------------------------------

--
-- Структура таблицы `products`
--

CREATE TABLE `products` (
  `product_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `price` decimal(10,2) NOT NULL CHECK (`price` >= 0),
  `stock` int(11) NOT NULL CHECK (`stock` >= 0),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `products`
--

INSERT INTO `products` (`product_id`, `name`, `price`, `stock`, `created_at`) VALUES
(1, 'Ноутбук', 70000.00, 10, '2026-05-05 18:33:02'),
(2, 'Мышь', 1500.00, 50, '2026-05-05 18:33:02'),
(3, 'Клавиатура', 3000.00, 30, '2026-05-05 18:33:02');

-- --------------------------------------------------------

--
-- Структура таблицы `roles`
--

CREATE TABLE `roles` (
  `role_id` int(11) NOT NULL,
  `name` varchar(50) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `roles`
--

INSERT INTO `roles` (`role_id`, `name`, `created_at`) VALUES
(1, 'Администратор', '2026-05-05 18:33:02'),
(2, 'Менеджер', '2026-05-05 18:33:02'),
(3, 'Клиент', '2026-05-05 18:33:02');

-- --------------------------------------------------------

--
-- Структура таблицы `users`
--

CREATE TABLE `users` (
  `user_id` int(11) NOT NULL,
  `login` varchar(80) NOT NULL,
  `full_name` varchar(100) NOT NULL,
  `email` varchar(100) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `password_salt` varchar(32) NOT NULL DEFAULT '',
  `role_id` int(11) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Дамп данных таблицы `users`
--

INSERT INTO `users` (`user_id`, `login`, `full_name`, `email`, `password_hash`, `password_salt`, `role_id`, `created_at`) VALUES
(1, 'user1', 'Иван Иванов', 'ivan@mail.com', 'hash1', '', 1, '2026-05-05 18:33:02'),
(2, 'user2', 'Петр Петров', 'petr@mail.com', 'hash2', '', 2, '2026-05-05 18:33:02'),
(3, 'user3', 'Анна Сидорова', 'anna@mail.com', 'hash3', '', 2, '2026-05-05 18:33:02'),
(5, 'asdfadf', 'SSD!dasaf', 'dfadff@sdfadfdfad', 'cce6d7f4c5ae5ae0db2eb1cd4420e34cefeeb13734d02d773b264f7ca663c490', '3298e5d64faeab15ae39b8263a81b698', 1, '2026-05-08 15:37:05');

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `v_orders_info`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `v_orders_info` (
`order_id` int(11)
,`client_name` varchar(100)
,`manager_name` varchar(100)
,`role_name` varchar(50)
,`order_date` datetime
,`status` varchar(50)
,`total` decimal(10,2)
);

-- --------------------------------------------------------

--
-- Дублирующая структура для представления `v_orders_stats`
-- (См. Ниже фактическое представление)
--
CREATE TABLE `v_orders_stats` (
`client_name` varchar(100)
,`order_count` bigint(21)
,`total_sum` decimal(32,2)
);

-- --------------------------------------------------------

--
-- Структура для представления `v_orders_info`
--
DROP TABLE IF EXISTS `v_orders_info`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `v_orders_info`  AS SELECT `o`.`order_id` AS `order_id`, `c`.`full_name` AS `client_name`, `u`.`full_name` AS `manager_name`, `r`.`name` AS `role_name`, `o`.`order_date` AS `order_date`, `o`.`status` AS `status`, `o`.`total` AS `total` FROM (((`orders` `o` join `clients` `c` on(`o`.`client_id` = `c`.`client_id`)) join `users` `u` on(`o`.`user_id` = `u`.`user_id`)) join `roles` `r` on(`u`.`role_id` = `r`.`role_id`)) ;

-- --------------------------------------------------------

--
-- Структура для представления `v_orders_stats`
--
DROP TABLE IF EXISTS `v_orders_stats`;

CREATE ALGORITHM=UNDEFINED DEFINER=`root`@`localhost` SQL SECURITY DEFINER VIEW `v_orders_stats`  AS SELECT `c`.`full_name` AS `client_name`, count(`o`.`order_id`) AS `order_count`, sum(`o`.`total`) AS `total_sum` FROM (`clients` `c` left join `orders` `o` on(`c`.`client_id` = `o`.`client_id`)) GROUP BY `c`.`full_name` ;

--
-- Индексы сохранённых таблиц
--

--
-- Индексы таблицы `clients`
--
ALTER TABLE `clients`
  ADD PRIMARY KEY (`client_id`);

--
-- Индексы таблицы `orders`
--
ALTER TABLE `orders`
  ADD PRIMARY KEY (`order_id`),
  ADD KEY `fk_orders_clients` (`client_id`),
  ADD KEY `fk_orders_users` (`user_id`);

--
-- Индексы таблицы `order_items`
--
ALTER TABLE `order_items`
  ADD PRIMARY KEY (`item_id`),
  ADD KEY `fk_items_orders` (`order_id`),
  ADD KEY `fk_items_products` (`product_id`);

--
-- Индексы таблицы `order_status_log`
--
ALTER TABLE `order_status_log`
  ADD PRIMARY KEY (`log_id`);

--
-- Индексы таблицы `products`
--
ALTER TABLE `products`
  ADD PRIMARY KEY (`product_id`);

--
-- Индексы таблицы `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`role_id`);

--
-- Индексы таблицы `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `email` (`email`),
  ADD UNIQUE KEY `uq_users_login` (`login`),
  ADD KEY `fk_users_roles` (`role_id`);

--
-- AUTO_INCREMENT для сохранённых таблиц
--

--
-- AUTO_INCREMENT для таблицы `clients`
--
ALTER TABLE `clients`
  MODIFY `client_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT для таблицы `orders`
--
ALTER TABLE `orders`
  MODIFY `order_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=8;

--
-- AUTO_INCREMENT для таблицы `order_items`
--
ALTER TABLE `order_items`
  MODIFY `item_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=5;

--
-- AUTO_INCREMENT для таблицы `order_status_log`
--
ALTER TABLE `order_status_log`
  MODIFY `log_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=3;

--
-- AUTO_INCREMENT для таблицы `products`
--
ALTER TABLE `products`
  MODIFY `product_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT для таблицы `roles`
--
ALTER TABLE `roles`
  MODIFY `role_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT для таблицы `users`
--
ALTER TABLE `users`
  MODIFY `user_id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=6;

--
-- Ограничения внешнего ключа сохраненных таблиц
--

--
-- Ограничения внешнего ключа таблицы `orders`
--
ALTER TABLE `orders`
  ADD CONSTRAINT `fk_orders_clients` FOREIGN KEY (`client_id`) REFERENCES `clients` (`client_id`) ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_orders_users` FOREIGN KEY (`user_id`) REFERENCES `users` (`user_id`) ON UPDATE CASCADE;

--
-- Ограничения внешнего ключа таблицы `order_items`
--
ALTER TABLE `order_items`
  ADD CONSTRAINT `fk_items_orders` FOREIGN KEY (`order_id`) REFERENCES `orders` (`order_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  ADD CONSTRAINT `fk_items_products` FOREIGN KEY (`product_id`) REFERENCES `products` (`product_id`) ON UPDATE CASCADE;

--
-- Ограничения внешнего ключа таблицы `users`
--
ALTER TABLE `users`
  ADD CONSTRAINT `fk_users_roles` FOREIGN KEY (`role_id`) REFERENCES `roles` (`role_id`) ON UPDATE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
