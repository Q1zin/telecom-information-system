-- Ежемесячный счёт абоненту
CREATE TABLE invoice (
    id                  BIGSERIAL      PRIMARY KEY,
    subscriber_id       BIGINT         NOT NULL REFERENCES subscriber(id) ON DELETE RESTRICT,
    phone_number_id     BIGINT         NOT NULL REFERENCES phone_number(id) ON DELETE RESTRICT,
    period_start        DATE           NOT NULL,
    period_end          DATE           NOT NULL,
    subscription_amount DECIMAL(10,2)  NOT NULL DEFAULT 0 CHECK (subscription_amount >= 0),
    intercity_amount    DECIMAL(10,2)  NOT NULL DEFAULT 0 CHECK (intercity_amount >= 0),
    total_amount        DECIMAL(10,2)  NOT NULL CHECK (total_amount >= 0),
    due_date            DATE           NOT NULL,
    status              invoice_status NOT NULL DEFAULT 'unpaid',
    created_at          TIMESTAMPTZ    NOT NULL DEFAULT NOW(),
    CHECK (period_end >= period_start),
    CHECK (total_amount = subscription_amount + intercity_amount)
);

CREATE INDEX ix_invoice_subscriber_period ON invoice (subscriber_id, period_start);
CREATE INDEX ix_invoice_status            ON invoice (status);
CREATE INDEX ix_invoice_due               ON invoice (due_date);

-- Платёж от абонента
CREATE TABLE payment (
    id            BIGSERIAL     PRIMARY KEY,
    subscriber_id BIGINT        NOT NULL REFERENCES subscriber(id) ON DELETE RESTRICT,
    invoice_id    BIGINT        REFERENCES invoice(id) ON DELETE SET NULL,
    amount        DECIMAL(10,2) NOT NULL CHECK (amount > 0),
    payment_kind  payment_kind  NOT NULL,
    paid_at       TIMESTAMPTZ   NOT NULL DEFAULT NOW(),
    recorded_by   BIGINT        REFERENCES users(id) ON DELETE SET NULL
);

CREATE INDEX ix_payment_subscriber ON payment (subscriber_id);
CREATE INDEX ix_payment_paid_at    ON payment (paid_at);

-- Открытая задолженность
CREATE TABLE debt (
    id            BIGSERIAL     PRIMARY KEY,
    subscriber_id BIGINT        NOT NULL REFERENCES subscriber(id) ON DELETE CASCADE,
    invoice_id    BIGINT        REFERENCES invoice(id) ON DELETE SET NULL,
    debt_type     debt_type     NOT NULL,
    amount        DECIMAL(10,2) NOT NULL CHECK (amount >= 0),
    penalty       DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (penalty >= 0),
    occurred_at   DATE          NOT NULL,
    resolved_at   TIMESTAMPTZ
);

CREATE INDEX ix_debt_subscriber ON debt (subscriber_id);
CREATE INDEX ix_debt_type       ON debt (debt_type);
CREATE INDEX ix_debt_occurred   ON debt (occurred_at);
CREATE INDEX ix_debt_open       ON debt (resolved_at) WHERE resolved_at IS NULL;

-- Письменное уведомление
CREATE TABLE notification (
    id                BIGSERIAL         PRIMARY KEY,
    subscriber_id     BIGINT            NOT NULL REFERENCES subscriber(id) ON DELETE CASCADE,
    debt_id           BIGINT            REFERENCES debt(id) ON DELETE SET NULL,
    kind              notification_kind NOT NULL,
    sent_at           TIMESTAMPTZ       NOT NULL DEFAULT NOW(),
    due_disconnect_at TIMESTAMPTZ       NOT NULL,
    acknowledged_at   TIMESTAMPTZ,
    CHECK (due_disconnect_at >= sent_at)
);

CREATE INDEX ix_notification_subscriber ON notification (subscriber_id);
CREATE INDEX ix_notification_sent_at    ON notification (sent_at);

-- Отключение
CREATE TABLE disconnection (
    id              BIGSERIAL          PRIMARY KEY,
    phone_number_id BIGINT             NOT NULL REFERENCES phone_number(id) ON DELETE CASCADE,
    kind            disconnection_kind NOT NULL,
    reason          VARCHAR(255),
    disconnected_at TIMESTAMPTZ        NOT NULL DEFAULT NOW(),
    reconnected_at  TIMESTAMPTZ,
    notification_id BIGINT             REFERENCES notification(id) ON DELETE SET NULL,
    CHECK (reconnected_at IS NULL OR reconnected_at >= disconnected_at)
);

CREATE INDEX ix_disconnection_phone ON disconnection (phone_number_id);
CREATE INDEX ix_disconnection_at    ON disconnection (disconnected_at);
CREATE INDEX ix_disconnection_open  ON disconnection (reconnected_at) WHERE reconnected_at IS NULL;
