-- ---------- 1. РОЛИ И ПОЛЬЗОВАТЕЛИ ----------
CREATE TYPE user_role AS ENUM ('Пассажир', 'Менеджер', 'Админ');

CREATE TABLE users (
    user_id         BIGSERIAL PRIMARY KEY,
    email           VARCHAR(255) NOT NULL UNIQUE,
    phone           VARCHAR(20),
    password_hash   VARCHAR(255) NOT NULL,          -- bcrypt/argon2
    full_name       VARCHAR(150) NOT NULL,
    role            user_role NOT NULL DEFAULT 'Пассажир',
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    email_verified  BOOLEAN NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT chk_email CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

CREATE INDEX idx_users_role ON users(role);

-- ---------- 2. ПАССАЖИРЫ (сохраняемые данные) ----------
CREATE TYPE doc_type AS ENUM ('Паспорт РФ', 'Иностранный паспорт', 'Свидетельство о рождении');

CREATE TABLE passengers (
    passenger_id    BIGSERIAL PRIMARY KEY,
    user_id         BIGINT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    first_name      VARCHAR(100) NOT NULL,
    last_name       VARCHAR(100) NOT NULL,
    middle_name     VARCHAR(100),
    birth_date      DATE NOT NULL,
    document_type   doc_type NOT NULL DEFAULT 'Паспорт РФ',
    document_number VARCHAR(30) NOT NULL,
    citizenship     VARCHAR(60) NOT NULL DEFAULT 'РФ',
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (user_id, document_type, document_number)
);

CREATE INDEX idx_passengers_user ON passengers(user_id);

-- ---------- 3. АВИАКОМПАНИИ, АЭРОПОРТЫ, СУДА ----------
CREATE TABLE airlines (
    airline_id      SERIAL PRIMARY KEY,
    iata_code       CHAR(2) NOT NULL UNIQUE,
    name            VARCHAR(150) NOT NULL,
    country         VARCHAR(80) NOT NULL
);

CREATE TABLE airports (
    airport_id      SERIAL PRIMARY KEY,
    iata_code       CHAR(3) NOT NULL UNIQUE,
    name            VARCHAR(200) NOT NULL,
    city            VARCHAR(100) NOT NULL,
    country         VARCHAR(80) NOT NULL,
    timezone        VARCHAR(60) NOT NULL DEFAULT 'Europe/Moscow'
);

CREATE INDEX idx_airports_city ON airports(city);

CREATE TABLE aircraft (
    aircraft_id     SERIAL PRIMARY KEY,
    model           VARCHAR(100) NOT NULL,
    manufacturer    VARCHAR(100),
    seats_total     SMALLINT NOT NULL CHECK (seats_total > 0)
);

-- ---------- 4. РЕЙСЫ ----------
CREATE TABLE flights (
    flight_id       BIGSERIAL PRIMARY KEY,
    flight_number   VARCHAR(10) NOT NULL,
    airline_id      INT NOT NULL REFERENCES airlines(airline_id),
    aircraft_id     INT NOT NULL REFERENCES aircraft(aircraft_id),
    origin_id       INT NOT NULL REFERENCES airports(airport_id),
    destination_id  INT NOT NULL REFERENCES airports(airport_id),
    departure_at    TIMESTAMPTZ NOT NULL,
    arrival_at      TIMESTAMPTZ NOT NULL,
    status          VARCHAR(20) NOT NULL DEFAULT 'Планируется'
                    CHECK (status IN ('Планируется','Отложенный','Убыл','Прибыл','Отменен')),
    created_by      BIGINT REFERENCES users(user_id),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT chk_flight_times CHECK (arrival_at > departure_at),
    CONSTRAINT chk_diff_airports CHECK (origin_id <> destination_id)
);

CREATE INDEX idx_flights_route_date
    ON flights(origin_id, destination_id, departure_at);
CREATE INDEX idx_flights_number ON flights(flight_number);

-- ---------- 5. КЛАССЫ И ТАРИФЫ ----------
CREATE TABLE fare_classes (
    class_id        SERIAL PRIMARY KEY,
    code            VARCHAR(5) NOT NULL UNIQUE, 
    name            VARCHAR(60) NOT NULL,
    baggage_kg      SMALLINT NOT NULL DEFAULT 0, 
    carry_on_kg     SMALLINT NOT NULL DEFAULT 0,
    is_refundable   BOOLEAN NOT NULL DEFAULT FALSE,
    change_fee      NUMERIC(10,2) NOT NULL DEFAULT 0 
);

CREATE TABLE flight_fares (
    fare_id         BIGSERIAL PRIMARY KEY,
    flight_id       BIGINT NOT NULL REFERENCES flights(flight_id) ON DELETE CASCADE,
    class_id        INT NOT NULL REFERENCES fare_classes(class_id),
    price           NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    seats_available SMALLINT NOT NULL CHECK (seats_available >= 0),
    UNIQUE (flight_id, class_id)
);

CREATE INDEX idx_fares_flight ON flight_fares(flight_id);

-- ---------- 6. СХЕМА МЕСТ ----------
CREATE TABLE seats (
    seat_id         BIGSERIAL PRIMARY KEY,
    aircraft_id     INT NOT NULL REFERENCES aircraft(aircraft_id) ON DELETE CASCADE,
    seat_number     VARCHAR(5) NOT NULL,
    row_num         SMALLINT NOT NULL,
    col_letter      CHAR(1) NOT NULL,
    seat_type       VARCHAR(100) NOT NULL DEFAULT 'Стандартное'
                    CHECK (seat_type IN ('Стандартное','У окна','У прохода','У аварийного выхода','С увеличенным пространством для ног')),
    UNIQUE (aircraft_id, seat_number)
);

-- ---------- 7. БРОНИРОВАНИЯ И БИЛЕТЫ ----------
CREATE TYPE booking_status AS ENUM
    ('В ожидании','Оплачено','Подтверждено','Отменено','Возврат','Билет обменян');

CREATE TABLE bookings (
    booking_id      BIGSERIAL PRIMARY KEY,
    booking_code    VARCHAR(10) NOT NULL UNIQUE,
    user_id         BIGINT NOT NULL REFERENCES users(user_id),
    status          booking_status NOT NULL DEFAULT 'В ожидании',
    total_amount    NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (total_amount >= 0),
    contact_email   VARCHAR(255) NOT NULL,
    contact_phone   VARCHAR(20),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_bookings_user ON bookings(user_id);
CREATE INDEX idx_bookings_status ON bookings(status);

CREATE TABLE booking_items (
    item_id         BIGSERIAL PRIMARY KEY,
    booking_id      BIGINT NOT NULL REFERENCES bookings(booking_id) ON DELETE CASCADE,
    flight_id       BIGINT NOT NULL REFERENCES flights(flight_id),
    fare_id         BIGINT NOT NULL REFERENCES flight_fares(fare_id),
    passenger_id    BIGINT NOT NULL REFERENCES passengers(passenger_id),
    seat_id         BIGINT REFERENCES seats(seat_id),
    price           NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    ticket_number   VARCHAR(20) UNIQUE,
    status          VARCHAR(20) NOT NULL DEFAULT 'Забронировано'
                    CHECK (status IN ('Забронировано','Оплачено','Зарегистрирован','Отменен','Возврат')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX uq_flight_seat_active
    ON booking_items(flight_id, seat_id)
    WHERE status NOT IN ('Отменен','Возврат');
	
CREATE INDEX idx_items_booking ON booking_items(booking_id);
CREATE INDEX idx_items_flight ON booking_items(flight_id);

-- ---------- 8. ПЛАТЕЖИ ----------
CREATE TYPE payment_method AS ENUM ('Карта','СБП');
CREATE TYPE payment_status AS ENUM ('В ожидании','Успешно выполнен','Ошибка/отказ','Возврат');


CREATE TABLE payments (
    payment_id      BIGSERIAL PRIMARY KEY,
    booking_id      BIGINT NOT NULL REFERENCES bookings(booking_id) ON DELETE CASCADE,
    method          payment_method NOT NULL,
    amount          NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    status          payment_status NOT NULL DEFAULT 'В ожидании',
    external_id     VARCHAR(100),
    paid_at         TIMESTAMPTZ,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_payments_booking ON payments(booking_id);

CREATE UNIQUE INDEX uq_payment_success
    ON payments(booking_id)
    WHERE status = 'Успешно выполнен';

-- ---------- 9. ВОЗВРАТЫ / ОБМЕН ----------
CREATE TABLE refunds (
    refund_id       BIGSERIAL PRIMARY KEY,
    booking_item_id BIGINT NOT NULL REFERENCES booking_items(item_id) ON DELETE CASCADE,
    requested_by    BIGINT NOT NULL REFERENCES users(user_id),
    amount          NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
    reason          TEXT,
    status          VARCHAR(20) NOT NULL DEFAULT 'Запрошено'
                    CHECK (status IN ('Запрошено','Одобрено','Отклонено','Завершено')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    processed_at    TIMESTAMPTZ
);

CREATE INDEX idx_refunds_item ON refunds(booking_item_id);

-- ---------- 10. УВЕДОМЛЕНИЯ ----------
CREATE TABLE notifications (
    notification_id BIGSERIAL PRIMARY KEY,
    user_id         BIGINT NOT NULL REFERENCES users(user_id) ON DELETE CASCADE,
    booking_id      BIGINT REFERENCES bookings(booking_id) ON DELETE SET NULL,
    type            VARCHAR(60) NOT NULL
                    CHECK (type IN ('Изменение времени рейса','Оплата','Возврат','Промо/Скидка','Системное')),
    message         TEXT NOT NULL,
    is_read         BOOLEAN NOT NULL DEFAULT FALSE,
    sent_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_notifications_user ON notifications(user_id, is_read);

-- ---------- 11. КАЛЕНДАРЬ ЦЕН (соседние даты) ----------
CREATE TABLE price_calendar (
    id              BIGSERIAL PRIMARY KEY,
    origin_id       INT NOT NULL REFERENCES airports(airport_id),
    destination_id  INT NOT NULL REFERENCES airports(airport_id),
    flight_date     DATE NOT NULL,
    min_price       NUMERIC(10,2) NOT NULL CHECK (min_price >= 0),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (origin_id, destination_id, flight_date)
);

CREATE INDEX idx_calendar_route ON price_calendar(origin_id, destination_id, flight_date);

-- ---------- 12. ЖУРНАЛ ДЕЙСТВИЙ ----------
CREATE TABLE audit_log (
    log_id          BIGSERIAL PRIMARY KEY,
    user_id         BIGINT REFERENCES users(user_id),
    action          VARCHAR(60) NOT NULL,
    entity          VARCHAR(60) NOT NULL,
    entity_id       BIGINT,
    details         JSONB,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_audit_user ON audit_log(user_id, created_at);