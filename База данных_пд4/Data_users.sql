INSERT INTO users (email, phone, password_hash, full_name, role, is_active, email_verified) VALUES
('admin@site.ru',   '+79000000001', '$argon2id$v=19$m=65536,t=3,p=4$adminhash',   'Админов Алексей Алексеевич', 'Админ',     TRUE, TRUE),
('manager@site.ru', '+79000000002', '$argon2id$v=19$m=65536,t=3,p=4$managerhash', 'Менеджеров Максим Максимович','Менеджер', TRUE, TRUE),
('ivanov@mail.ru',  '+79000000003', '$argon2id$v=19$m=65536,t=3,p=4$user1hash',   'Иванов Иван Иванович',       'Пассажир', TRUE, TRUE),
('petrova@mail.ru', '+79000000004', '$argon2id$v=19$m=65536,t=3,p=4$user2hash',   'Петрова Анна Сергеевна',     'Пассажир', TRUE, TRUE),
('sidorov@mail.ru', '+79000000005', '$argon2id$v=19$m=65536,t=3,p=4$user3hash',   'Сидоров Пётр Олегович',      'Пассажир', TRUE, FALSE);