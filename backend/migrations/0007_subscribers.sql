-- Абонент ГТС
CREATE TABLE subscriber (
    id             BIGSERIAL    PRIMARY KEY,
    last_name      VARCHAR(100) NOT NULL,
    first_name     VARCHAR(100) NOT NULL,
    middle_name    VARCHAR(100),
    gender         gender,
    birth_date     DATE         NOT NULL CHECK (birth_date < CURRENT_DATE),
    passport       VARCHAR(32)  UNIQUE,
    is_privileged  BOOLEAN      NOT NULL DEFAULT FALSE,
    privilege_kind VARCHAR(64),
    address_id     BIGINT       REFERENCES address(id) ON DELETE SET NULL,
    tariff_id      BIGINT       REFERENCES tariff(id),
    registered_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CHECK (is_privileged = FALSE OR privilege_kind IS NOT NULL)
);

CREATE INDEX ix_subscriber_lastname   ON subscriber (last_name, first_name);
CREATE INDEX ix_subscriber_privileged ON subscriber (is_privileged);
CREATE INDEX ix_subscriber_birthdate  ON subscriber (birth_date);

-- Связь абонент↔номер с типом телефона
CREATE TABLE subscriber_phone (
    id              BIGSERIAL   PRIMARY KEY,
    subscriber_id   BIGINT      NOT NULL REFERENCES subscriber(id) ON DELETE CASCADE,
    phone_number_id BIGINT      NOT NULL REFERENCES phone_number(id) ON DELETE CASCADE,
    phone_type      phone_type  NOT NULL,
    is_active       BOOLEAN     NOT NULL DEFAULT TRUE,
    attached_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    detached_at     TIMESTAMPTZ,
    UNIQUE (subscriber_id, phone_number_id),
    CHECK (detached_at IS NULL OR detached_at > attached_at),
    CHECK (is_active = FALSE OR detached_at IS NULL)
);

CREATE INDEX ix_subscriber_phone_number ON subscriber_phone (phone_number_id);
CREATE INDEX ix_subscriber_phone_type   ON subscriber_phone (phone_type);
CREATE INDEX ix_subscriber_phone_active ON subscriber_phone (is_active) WHERE is_active = TRUE;
