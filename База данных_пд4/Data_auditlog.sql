INSERT INTO audit_log (user_id, action, entity, entity_id, details) VALUES
(1, 'LOGIN',  'users',   3, '{"ip":"192.168.1.10","role":"Пассажир"}'),
(2, 'INSERT', 'flights', 1, '{"flight_number":"S7-1234","action":"create"}'),
(2, 'UPDATE', 'flights', 4, '{"status_old":"Планируется","status_new":"Отложенный"}'),
(1, 'UPDATE', 'users',   5, '{"field":"is_active","old":true,"new":false}');