-- 4.1 Автообновление updated_at
CREATE OR REPLACE FUNCTION trg_set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_upd BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER trg_flights_upd BEFORE UPDATE ON flights
    FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();
CREATE TRIGGER trg_bookings_upd BEFORE UPDATE ON bookings
    FOR EACH ROW EXECUTE FUNCTION trg_set_updated_at();

-- 4.2 Уведомление при изменении времени вылета
CREATE OR REPLACE FUNCTION trg_flight_time_change()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.departure_at <> OLD.departure_at THEN
        INSERT INTO notifications (user_id, booking_id, type, message)
        SELECT b.user_id,
               b.booking_id,
               'Изменение времени рейса',
               'Изменено время вылета рейса ' || NEW.flight_number
        FROM booking_items bi
        JOIN bookings b ON b.booking_id = bi.booking_id
        WHERE bi.flight_id = NEW.flight_id
          AND bi.status IN ('Забронировано','Оплачено');
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_flight_time_change
    AFTER UPDATE OF departure_at ON flights
    FOR EACH ROW EXECUTE FUNCTION trg_flight_time_change();

-- 4.3 Автоматический пересчёт суммы заказа при изменении билетов
CREATE OR REPLACE FUNCTION trg_recalc_booking_total()
RETURNS TRIGGER AS $$
DECLARE
    v_booking_id BIGINT;
BEGIN
    v_booking_id := COALESCE(NEW.booking_id, OLD.booking_id);
    UPDATE bookings
       SET total_amount = COALESCE((
            SELECT SUM(price) FROM booking_items
             WHERE booking_id = v_booking_id
               AND status NOT IN ('Отменен','Возврат')), 0)
     WHERE booking_id = v_booking_id;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_recalc_booking_total
    AFTER INSERT OR UPDATE OR DELETE ON booking_items
    FOR EACH ROW EXECUTE FUNCTION trg_recalc_booking_total();

-- 4.4 Уменьшение доступных мест при бронировании
CREATE OR REPLACE FUNCTION trg_decrease_seats()
RETURNS TRIGGER AS $$
BEGIN
    UPDATE flight_fares
       SET seats_available = seats_available - 1
     WHERE fare_id = NEW.fare_id
       AND seats_available > 0;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Нет свободных мест на выбранном тарифе';
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_decrease_seats
    BEFORE INSERT ON booking_items
    FOR EACH ROW EXECUTE FUNCTION trg_decrease_seats();