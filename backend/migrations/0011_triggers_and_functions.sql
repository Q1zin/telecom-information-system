-- =====================================================================
-- Вспомогательные функции и триггеры для бизнес-правил из ТЗ.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Авто-обновление updated_at
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_updated
    BEFORE UPDATE ON users
    FOR EACH ROW EXECUTE FUNCTION set_updated_at();

-- ---------------------------------------------------------------------
-- 2. Дискриминатор подтипов АТС (city_pbx / dept_pbx / inst_pbx).
--    При вставке/обновлении подтипа проверяем, что pbx.pbx_type соответствует.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION enforce_pbx_subtype()
RETURNS TRIGGER AS $$
DECLARE
    expected pbx_type;
    actual   pbx_type;
BEGIN
    expected := CASE TG_TABLE_NAME
        WHEN 'city_pbx' THEN 'city'::pbx_type
        WHEN 'dept_pbx' THEN 'dept'::pbx_type
        WHEN 'inst_pbx' THEN 'inst'::pbx_type
    END;
    SELECT pbx_type INTO actual FROM pbx WHERE id = NEW.pbx_id;
    IF actual IS NULL THEN
        RAISE EXCEPTION 'pbx_id % does not exist', NEW.pbx_id;
    END IF;
    IF actual <> expected THEN
        RAISE EXCEPTION
            'pbx_id % is type "%", but linked to %.pbx_id (expects "%")',
            NEW.pbx_id, actual, TG_TABLE_NAME, expected;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_city_pbx_subtype BEFORE INSERT OR UPDATE ON city_pbx
    FOR EACH ROW EXECUTE FUNCTION enforce_pbx_subtype();
CREATE TRIGGER trg_dept_pbx_subtype BEFORE INSERT OR UPDATE ON dept_pbx
    FOR EACH ROW EXECUTE FUNCTION enforce_pbx_subtype();
CREATE TRIGGER trg_inst_pbx_subtype BEFORE INSERT OR UPDATE ON inst_pbx
    FOR EACH ROW EXECUTE FUNCTION enforce_pbx_subtype();

-- ---------------------------------------------------------------------
-- 3. Запрет смены pbx_type, если уже есть запись в подтипе (рассинхрон).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION enforce_pbx_type_immutable_when_subtype_exists()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.pbx_type <> NEW.pbx_type THEN
        IF EXISTS (SELECT 1 FROM city_pbx WHERE pbx_id = OLD.id)
           OR EXISTS (SELECT 1 FROM dept_pbx WHERE pbx_id = OLD.id)
           OR EXISTS (SELECT 1 FROM inst_pbx WHERE pbx_id = OLD.id)
        THEN
            RAISE EXCEPTION
                'Cannot change pbx_type from % to % while subtype row exists for pbx %',
                OLD.pbx_type, NEW.pbx_type, OLD.id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_pbx_type_immutable
    BEFORE UPDATE ON pbx
    FOR EACH ROW EXECUTE FUNCTION enforce_pbx_type_immutable_when_subtype_exists();

-- ---------------------------------------------------------------------
-- 4. Номер телефона должен начинаться с number_prefix своей АТС.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION enforce_phone_number_prefix()
RETURNS TRIGGER AS $$
DECLARE
    prefix VARCHAR(8);
BEGIN
    SELECT number_prefix INTO prefix FROM pbx WHERE id = NEW.pbx_id;
    IF prefix IS NULL THEN
        RAISE EXCEPTION 'pbx_id % does not exist', NEW.pbx_id;
    END IF;
    IF position(prefix in NEW.number) <> 1 THEN
        RAISE EXCEPTION
            'phone number "%" does not start with PBX prefix "%"',
            NEW.number, prefix;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_phone_number_prefix
    BEFORE INSERT OR UPDATE ON phone_number
    FOR EACH ROW EXECUTE FUNCTION enforce_phone_number_prefix();

-- ---------------------------------------------------------------------
-- 5. Правила subscriber_phone:
--      a) phone_type='main' → не более одного активного main per phone_number;
--      b) phone_type IN ('parallel','twin') → все активные абоненты этого
--         номера должны быть в одном доме (district + street + house).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION enforce_subscriber_phone_rules()
RETURNS TRIGGER AS $$
DECLARE
    main_count INT;
    new_house  RECORD;
    cmp_house  RECORD;
BEGIN
    IF NEW.is_active = FALSE THEN
        RETURN NEW;
    END IF;

    -- (a) Один main на номер
    IF NEW.phone_type = 'main' THEN
        SELECT COUNT(*) INTO main_count
        FROM subscriber_phone sp
        WHERE sp.phone_number_id = NEW.phone_number_id
          AND sp.phone_type      = 'main'
          AND sp.is_active       = TRUE
          AND sp.id              IS DISTINCT FROM NEW.id;
        IF main_count > 0 THEN
            RAISE EXCEPTION
                'Phone number % already has an active "main" subscriber',
                NEW.phone_number_id;
        END IF;
    END IF;

    -- (b) parallel/twin — все в одном доме
    IF NEW.phone_type IN ('parallel', 'twin') THEN
        SELECT a.district, a.street, a.house INTO new_house
        FROM subscriber s
        LEFT JOIN address a ON a.id = s.address_id
        WHERE s.id = NEW.subscriber_id;

        IF new_house.house IS NULL THEN
            RAISE EXCEPTION
                'Subscriber % must have an address before being attached as parallel/twin',
                NEW.subscriber_id;
        END IF;

        SELECT a.district, a.street, a.house INTO cmp_house
        FROM subscriber_phone sp
        JOIN subscriber s2 ON s2.id = sp.subscriber_id
        JOIN address    a  ON a.id  = s2.address_id
        WHERE sp.phone_number_id = NEW.phone_number_id
          AND sp.is_active       = TRUE
          AND sp.id              IS DISTINCT FROM NEW.id
        LIMIT 1;

        IF FOUND AND (
               cmp_house.district <> new_house.district
            OR cmp_house.street   <> new_house.street
            OR cmp_house.house    <> new_house.house
        ) THEN
            RAISE EXCEPTION
                'Parallel/twin subscribers on number % must share the same house',
                NEW.phone_number_id;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_subscriber_phone_rules
    BEFORE INSERT OR UPDATE ON subscriber_phone
    FOR EACH ROW EXECUTE FUNCTION enforce_subscriber_phone_rules();

-- ---------------------------------------------------------------------
-- 6. Расчёт абонплаты: tariff × (тип телефона, межгород, льготник).
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION calculate_subscription_fee(
    p_subscriber_id   BIGINT,
    p_phone_number_id BIGINT,
    p_period_date     DATE
) RETURNS DECIMAL(10,2)
LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_phone_type     phone_type;
    v_intercity      BOOLEAN;
    v_privileged     BOOLEAN;
    v_base           DECIMAL(10,2);
    v_parallel       DECIMAL(10,2);
    v_twin_disc      DECIMAL(10,2);
    v_intercity_sur  DECIMAL(10,2);
    v_priv_pct       DECIMAL(5,2);
    v_fee            DECIMAL(10,2);
BEGIN
    SELECT sp.phone_type, pn.intercity_enabled, s.is_privileged
      INTO v_phone_type, v_intercity, v_privileged
    FROM subscriber_phone sp
    JOIN subscriber   s  ON s.id  = sp.subscriber_id
    JOIN phone_number pn ON pn.id = sp.phone_number_id
    WHERE sp.subscriber_id   = p_subscriber_id
      AND sp.phone_number_id = p_phone_number_id
      AND sp.is_active       = TRUE;

    IF v_phone_type IS NULL THEN
        RAISE EXCEPTION
            'No active subscriber_phone for subscriber=% phone=%',
            p_subscriber_id, p_phone_number_id;
    END IF;

    SELECT base_fee, parallel_surcharge, twin_discount, intercity_surcharge, privilege_discount_pct
      INTO v_base,   v_parallel,         v_twin_disc,   v_intercity_sur,    v_priv_pct
    FROM tariff
    WHERE effective_from <= p_period_date
      AND (effective_to IS NULL OR effective_to > p_period_date)
    ORDER BY effective_from DESC
    LIMIT 1;

    IF v_base IS NULL THEN
        RAISE EXCEPTION 'No active tariff for date %', p_period_date;
    END IF;

    v_fee := v_base
           + CASE v_phone_type
               WHEN 'parallel' THEN v_parallel
               WHEN 'twin'     THEN -v_twin_disc
               ELSE 0
             END
           + CASE WHEN v_intercity THEN v_intercity_sur ELSE 0 END;

    IF v_privileged THEN
        v_fee := v_fee * (1 - v_priv_pct / 100);
    END IF;

    RETURN GREATEST(v_fee, 0);
END;
$$;

-- ---------------------------------------------------------------------
-- 7. Синхронизация phone_number.line_state при добавлении disconnection.
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION sync_line_state_from_disconnection()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        IF NEW.kind = 'full' THEN
            UPDATE phone_number
               SET line_state      = 'fully_disconnected',
                   status          = 'disconnected',
                   disconnected_at = NEW.disconnected_at
             WHERE id = NEW.phone_number_id;
        ELSIF NEW.kind = 'intercity' THEN
            UPDATE phone_number
               SET line_state = 'intercity_blocked'
             WHERE id = NEW.phone_number_id
               AND line_state = 'active';
        END IF;
    ELSIF TG_OP = 'UPDATE'
          AND OLD.reconnected_at IS NULL
          AND NEW.reconnected_at IS NOT NULL THEN
        -- Восстанавливаем линию, если других открытых отключений на номере нет
        IF NOT EXISTS (
            SELECT 1 FROM disconnection
             WHERE phone_number_id = NEW.phone_number_id
               AND id <> NEW.id
               AND reconnected_at IS NULL
        ) THEN
            UPDATE phone_number
               SET line_state      = 'active',
                   status          = 'active',
                   disconnected_at = NULL
             WHERE id = NEW.phone_number_id;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_sync_line_state_disconnection
    AFTER INSERT OR UPDATE ON disconnection
    FOR EACH ROW EXECUTE FUNCTION sync_line_state_from_disconnection();
