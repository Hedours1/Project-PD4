-- Поиск рейсов с фильтрацией (основа для страницы поиска)
CREATE VIEW v_flight_search AS
SELECT
    f.flight_id,
    f.flight_number,
    al.name              AS airline,
    ac.model             AS aircraft,
    o.city               AS origin_city,
    d.city               AS destination_city,
    o.iata_code          AS origin_iata,
    d.iata_code          AS destination_iata,
    f.departure_at,
    f.arrival_at,
    EXTRACT(EPOCH FROM (f.arrival_at - f.departure_at))/3600 AS duration_hours,
    ff.class_id,
    fc.name              AS class_name,
    ff.price,
    ff.seats_available
FROM flights f
JOIN airlines al ON al.airline_id = f.airline_id
JOIN aircraft ac ON ac.aircraft_id = f.aircraft_id
JOIN airports o  ON o.airport_id = f.origin_id
JOIN airports d  ON d.airport_id = f.destination_id
JOIN flight_fares ff ON ff.flight_id = f.flight_id
JOIN fare_classes fc ON fc.class_id = ff.class_id
WHERE f.status IN ('scheduled','delayed');

-- История заказов пользователя
CREATE VIEW v_user_orders AS
SELECT
    b.booking_id,
    b.booking_code,
    b.status,
    b.total_amount,
    b.created_at,
    COUNT(bi.item_id) AS tickets_count
FROM bookings b
LEFT JOIN booking_items bi ON bi.booking_id = b.booking_id
GROUP BY b.booking_id;