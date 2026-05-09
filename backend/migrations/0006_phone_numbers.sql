-- Номера на АТС. Уникальны в пределах ГТС.
CREATE TABLE phone_number (
    id                BIGSERIAL     PRIMARY KEY,
    pbx_id            BIGINT        NOT NULL REFERENCES pbx(id) ON DELETE RESTRICT,
    number            VARCHAR(16)   NOT NULL UNIQUE,
    address_id        BIGINT        REFERENCES address(id) ON DELETE SET NULL,
    status            number_status NOT NULL DEFAULT 'free',
    line_state        line_state    NOT NULL DEFAULT 'active',
    intercity_enabled BOOLEAN       NOT NULL DEFAULT FALSE,
    installed_at      TIMESTAMPTZ,
    disconnected_at   TIMESTAMPTZ,
    -- Статус и состояние линии должны быть согласованы.
    CHECK (
        (status = 'free'         AND address_id IS NULL)
     OR (status = 'reserved'                                )
     OR (status = 'active'       AND address_id IS NOT NULL)
     OR (status = 'disconnected' AND disconnected_at IS NOT NULL)
    )
);

CREATE INDEX ix_phone_number_pbx_status ON phone_number (pbx_id, status);
CREATE INDEX ix_phone_number_address    ON phone_number (address_id);
CREATE INDEX ix_phone_number_line_state ON phone_number (line_state);
