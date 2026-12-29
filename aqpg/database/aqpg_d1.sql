-- Cloudflare D1 (SQLite) Schema & Seed Data for Automatic Question Paper Generator System
-- Converted from aqpg_db.sql

PRAGMA foreign_keys = ON;

-- --------------------------------------------------------
-- Table: users (Admin / Staff)
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `users` (
  `id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `firstname` TEXT NOT NULL,
  `lastname` TEXT NOT NULL,
  `username` TEXT NOT NULL,
  `password` TEXT NOT NULL,
  `avatar` TEXT DEFAULT NULL,
  `last_login` TEXT DEFAULT NULL,
  `type` INTEGER NOT NULL DEFAULT 0,
  `date_added` TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_updated` TEXT DEFAULT NULL
);

INSERT OR IGNORE INTO `users` (`id`, `firstname`, `lastname`, `username`, `password`, `avatar`, `last_login`, `type`, `date_added`, `date_updated`) VALUES
(1, 'Adminstrator', 'Admin', 'admin', '0192023a7bbd73250516f069df18b500', 'uploads/avatars/1.png?v=1645064505', NULL, 1, '2021-01-20 14:02:37', '2022-02-17 10:21:45'),
(5, 'John', 'Smith', 'jsmith', '1254737c076cf867dc53d60a0364f38e', 'uploads/avatars/5.png?v=1645514943', NULL, 2, '2022-02-22 15:29:03', '2022-02-22 15:34:01');

-- --------------------------------------------------------
-- Table: registered_user_list (Faculty / Registered Users)
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `registered_user_list` (
  `id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `firstname` TEXT NOT NULL,
  `middlename` TEXT DEFAULT NULL,
  `lastname` TEXT NOT NULL,
  `gender` TEXT NOT NULL,
  `dob` TEXT NOT NULL,
  `contact` TEXT NOT NULL,
  `email` TEXT NOT NULL,
  `password` TEXT NOT NULL,
  `avatar` TEXT NOT NULL DEFAULT '',
  `status` INTEGER NOT NULL DEFAULT 1,
  `delete_flag` INTEGER NOT NULL DEFAULT 0,
  `date_created` TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_updated` TEXT DEFAULT NULL
);

INSERT OR IGNORE INTO `registered_user_list` (`id`, `firstname`, `middlename`, `lastname`, `gender`, `dob`, `contact`, `email`, `password`, `avatar`, `status`, `delete_flag`, `date_created`, `date_updated`) VALUES
(1, 'Claire', 'D', 'Blake', 'Female', '1997-10-14', '09456789123', 'cblake@sample.com', '4744ddea876b11dcb1d169fadf494418', 'uploads/rusers/1.jpg?v=1645586877', 1, 0, '2022-02-23 11:27:57', '2022-02-24 08:17:57'),
(2, 'Mark', 'C', 'Cooper', 'Male', '1997-07-15', '0912456789', 'mcooper@sample.com', 'c7162ff89c647f444fcaa5c635dac8c3', 'uploads/rusers/2.png?v=1645586987', 1, 0, '2022-02-23 11:29:47', '2022-02-23 11:29:47');

-- --------------------------------------------------------
-- Table: course_list
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `course_list` (
  `id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `user_id` INTEGER NOT NULL,
  `name` TEXT NOT NULL,
  `description` TEXT NOT NULL,
  `delete_flag` INTEGER NOT NULL DEFAULT 0,
  `status` INTEGER NOT NULL DEFAULT 1,
  `date_created` TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_updated` TEXT DEFAULT NULL,
  FOREIGN KEY (`user_id`) REFERENCES `registered_user_list` (`id`) ON DELETE CASCADE ON UPDATE NO ACTION
);

CREATE INDEX IF NOT EXISTS `idx_course_user_id` ON `course_list` (`user_id`);

INSERT OR IGNORE INTO `course_list` (`id`, `user_id`, `name`, `description`, `delete_flag`, `status`, `date_created`, `date_updated`) VALUES
(2, 1, 'BSIT', 'Bachelor of Science in Information Technology', 0, 1, '2022-02-23 12:07:00', NULL),
(3, 1, 'BSIS', 'Bachelor of Science in Information Systems', 0, 1, '2022-02-23 13:00:12', '2022-02-23 13:00:27'),
(4, 1, 'test', 'test', 1, 1, '2022-02-23 13:18:11', '2022-02-23 13:18:57');

-- --------------------------------------------------------
-- Table: class_list
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `class_list` (
  `id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `user_id` INTEGER NOT NULL,
  `course_id` INTEGER NOT NULL,
  `name` TEXT NOT NULL,
  `description` TEXT NOT NULL,
  `delete_flag` INTEGER NOT NULL DEFAULT 0,
  `status` INTEGER NOT NULL DEFAULT 1,
  `date_created` TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_updated` TEXT DEFAULT NULL,
  FOREIGN KEY (`course_id`) REFERENCES `course_list` (`id`) ON DELETE CASCADE ON UPDATE NO ACTION,
  FOREIGN KEY (`user_id`) REFERENCES `registered_user_list` (`id`) ON DELETE CASCADE ON UPDATE NO ACTION
);

CREATE INDEX IF NOT EXISTS `idx_class_user_id` ON `class_list` (`user_id`);
CREATE INDEX IF NOT EXISTS `idx_class_course_id` ON `class_list` (`course_id`);

INSERT OR IGNORE INTO `class_list` (`id`, `user_id`, `course_id`, `name`, `description`, `delete_flag`, `status`, `date_created`, `date_updated`) VALUES
(1, 1, 3, 'BSIS 1A - Test101', 'Sample Class only', 0, 1, '2022-02-23 13:16:28', NULL),
(2, 1, 2, 'BSIT 1B - Test102', 'Sample Class for Test 102 Subject.', 0, 1, '2022-02-23 13:17:58', NULL),
(3, 1, 3, 'BSIS', 'Bachelor of Science in Information Systems', 1, 1, '2022-02-23 13:19:14', '2022-02-23 13:20:10');

-- --------------------------------------------------------
-- Table: question_paper_list
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `question_paper_list` (
  `id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `user_id` INTEGER NOT NULL,
  `class_id` INTEGER NOT NULL,
  `title` TEXT NOT NULL,
  `description` TEXT NOT NULL,
  `delete_flag` INTEGER NOT NULL DEFAULT 0,
  `status` INTEGER NOT NULL DEFAULT 1,
  `date_created` TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_updated` TEXT DEFAULT NULL,
  FOREIGN KEY (`class_id`) REFERENCES `class_list` (`id`) ON DELETE CASCADE ON UPDATE NO ACTION,
  FOREIGN KEY (`user_id`) REFERENCES `registered_user_list` (`id`) ON DELETE CASCADE ON UPDATE NO ACTION
);

CREATE INDEX IF NOT EXISTS `idx_qp_user_id` ON `question_paper_list` (`user_id`);
CREATE INDEX IF NOT EXISTS `idx_qp_class_id` ON `question_paper_list` (`class_id`);

INSERT OR IGNORE INTO `question_paper_list` (`id`, `user_id`, `class_id`, `title`, `description`, `delete_flag`, `status`, `date_created`, `date_updated`) VALUES
(1, 1, 1, 'Sample Exam 101', 'Nam in condimentum augue. Morbi efficitur facilisis dolor eu molestie. Suspendisse faucibus lorem et finibus ultricies. Maecenas feugiat ultrices metus, id pellentesque elit. Maecenas eros nunc, accumsan a augue ac, scelerisque ullamcorper dolor. Curabitur aliquet dapibus quam. Sed est ipsum, egestas vel odio vel, varius rutrum mauris. In tempor mi a eleifend imperdiet. Donec nec laoreet lectus, quis viverra neque. Donec a consectetur diam.', 0, 1, '2022-02-23 13:37:01', NULL),
(2, 1, 2, 'Sample Exam 2', 'Vestibulum non turpis dui. Aliquam rutrum semper neque id faucibus. Praesent et interdum tortor. Nulla tortor magna, tincidunt in elementum et, laoreet vitae mi. Curabitur ultrices sapien vitae fringilla scelerisque. Phasellus feugiat ac nisl quis aliquet. Nulla facilisi. Duis eget justo laoreet quam pretium varius.', 0, 1, '2022-02-23 13:42:57', NULL),
(3, 1, 1, 'test', 'test', 1, 0, '2022-02-23 13:55:24', '2022-02-23 13:55:27');

-- --------------------------------------------------------
-- Table: question_list
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `question_list` (
  `id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `question_paper_id` INTEGER NOT NULL,
  `question` TEXT NOT NULL,
  `mark` REAL NOT NULL DEFAULT 0,
  `type` INTEGER NOT NULL DEFAULT 1
);

CREATE INDEX IF NOT EXISTS `idx_question_paper_id` ON `question_list` (`question_paper_id`);

INSERT OR IGNORE INTO `question_list` (`id`, `question_paper_id`, `question`, `mark`, `type`) VALUES
(1, 2, '<p><span style="color: rgb(0, 0, 0); font-family: &quot;Open Sans&quot;, Arial, sans-serif; text-align: justify;">Vestibulum non turpis dui. Aliquam rutrum semper neque id faucibus. Praesent et interdum tortor. Nulla tortor magna, tincidunt in elementum et, laoreet vitae mi. Curabitur ultrices sapien vitae fringilla scelerisque. Phasellus feugiat ac nisl quis aliquet. Nulla facilisi. Duis eget justo laoreet quam pretium varius.</span><br></p>', 5, 1),
(2, 2, '<p>Question 101</p>', 5, 2),
(3, 2, '<p><span style="color: rgb(0, 0, 0); font-family: &quot;Open Sans&quot;, Arial, sans-serif; text-align: justify;">Nam in condimentum augue. Morbi efficitur facilisis dolor eu molestie. Suspendisse faucibus lorem et finibus ultricies. Maecenas feugiat ultrices metus, id pellentesque elit. Maecenas eros nunc, accumsan a augue ac, scelerisque ullamcorper dolor. Curabitur aliquet dapibus quam. Sed est ipsum, egestas vel odio vel, varius rutrum mauris. In tempor mi a eleifend imperdiet. Donec nec laoreet lectus, quis viverra neque. Donec a consectetur diam.</span><br></p>', 15, 3),
(5, 2, '<p>Question 102</p>', 1, 1),
(6, 2, '<p>Question 103</p>', 1, 1),
(7, 2, '<p>Multiple 102</p>', 5, 2),
(8, 2, '<p>Multiple 103</p>', 10, 2),
(9, 2, '<p>Multiple 103</p>', 10, 2),
(10, 2, '<p>Sample Question only</p>', 20, 3);

-- --------------------------------------------------------
-- Table: choice_list
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `choice_list` (
  `question_id` INTEGER NOT NULL,
  `choice` TEXT NOT NULL,
  FOREIGN KEY (`question_id`) REFERENCES `question_list` (`id`) ON DELETE CASCADE ON UPDATE NO ACTION
);

CREATE INDEX IF NOT EXISTS `idx_choice_question_id` ON `choice_list` (`question_id`);

INSERT INTO `choice_list` (`question_id`, `choice`) VALUES
(1, 'Nullam eu dui scelerisque'),
(1, 'viverra nisi sit amet'),
(1, 'volutpat ipsum'),
(1, 'Aenean odio nunc'),
(2, 'Choice 1'),
(2, 'Choice 2'),
(2, 'Choice 2'),
(2, 'Choice 4'),
(2, 'Choice 5'),
(5, 'Choice 1'),
(5, 'Choice 2'),
(5, 'Choice 3'),
(6, 'Option 1'),
(6, 'Option 2'),
(6, 'Option 3'),
(7, 'Choice 101'),
(7, 'Choice 102'),
(7, 'Choice 103'),
(9, 'Option 101'),
(9, 'Option 102'),
(9, 'Option 103'),
(9, 'Option 104'),
(9, 'Option 105'),
(8, 'option 101'),
(8, 'option 102'),
(8, 'option 103'),
(8, 'option 104'),
(8, 'option 105');

-- --------------------------------------------------------
-- Table: system_info
-- --------------------------------------------------------
CREATE TABLE IF NOT EXISTS `system_info` (
  `id` INTEGER PRIMARY KEY AUTOINCREMENT,
  `meta_field` TEXT NOT NULL,
  `meta_value` TEXT NOT NULL
);

INSERT OR IGNORE INTO `system_info` (`id`, `meta_field`, `meta_value`) VALUES
(1, 'name', 'Automatic Question Paper Generator'),
(6, 'short_name', 'AQPG - PHP'),
(11, 'logo', 'uploads/logo-1645579488.png?v=1645579488'),
(13, 'user_avatar', 'uploads/user_avatar.jpg'),
(14, 'cover', 'uploads/cover-1645577488.jpg?v=1645577488'),
(15, 'company_name', 'TechSoft Solutions'),
(16, 'company_tel_no', '+456 789 1234'),
(17, 'company_mobile', '+639 102 456 7896'),
(18, 'company_email', 'info@sample.com'),
(19, 'company_address', 'Block 23 Lot 6, 14th St., Here Subd., There City, Anywhere, 2306, Philippines'),
(20, 'company_description', 'Lorem ipsum dolor sit amet, consectetur adipiscing elit. Curabitur fermentum quam nulla, eu ultricies odio aliquet sit amet. Pellentesque ullamcorper magna vitae feugiat tempor. Phasellus efficitur, ligula non accumsan vulputate, felis lacus lobortis sem, commodo rutrum elit ligula vitae dolor. Cras tristique turpis nunc, vel porttitor ligula maximus ac. Quisque a vehicula felis. Aenean condimentum lectus et purus vulputate egestas. Duis quis scelerisque orci. Sed urna ligula, cursus quis turpis vitae, porta rhoncus arcu. Suspendisse gravida vulputate laoreet.');

-- --------------------------------------------------------
-- Update triggers to mimic MySQL ON UPDATE CURRENT_TIMESTAMP
-- --------------------------------------------------------
CREATE TRIGGER IF NOT EXISTS `trg_users_date_updated`
AFTER UPDATE ON `users`
FOR EACH ROW
WHEN NEW.date_updated IS OLD.date_updated
BEGIN
  UPDATE `users` SET `date_updated` = CURRENT_TIMESTAMP WHERE `id` = NEW.`id`;
END;

CREATE TRIGGER IF NOT EXISTS `trg_rusers_date_updated`
AFTER UPDATE ON `registered_user_list`
FOR EACH ROW
WHEN NEW.date_updated IS OLD.date_updated
BEGIN
  UPDATE `registered_user_list` SET `date_updated` = CURRENT_TIMESTAMP WHERE `id` = NEW.`id`;
END;

CREATE TRIGGER IF NOT EXISTS `trg_course_date_updated`
AFTER UPDATE ON `course_list`
FOR EACH ROW
WHEN NEW.date_updated IS OLD.date_updated
BEGIN
  UPDATE `course_list` SET `date_updated` = CURRENT_TIMESTAMP WHERE `id` = NEW.`id`;
END;

CREATE TRIGGER IF NOT EXISTS `trg_class_date_updated`
AFTER UPDATE ON `class_list`
FOR EACH ROW
WHEN NEW.date_updated IS OLD.date_updated
BEGIN
  UPDATE `class_list` SET `date_updated` = CURRENT_TIMESTAMP WHERE `id` = NEW.`id`;
END;

CREATE TRIGGER IF NOT EXISTS `trg_qp_date_updated`
AFTER UPDATE ON `question_paper_list`
FOR EACH ROW
WHEN NEW.date_updated IS OLD.date_updated
BEGIN
  UPDATE `question_paper_list` SET `date_updated` = CURRENT_TIMESTAMP WHERE `id` = NEW.`id`;
END;
