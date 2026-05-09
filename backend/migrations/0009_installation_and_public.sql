-- Заявка на установку. Льготная очередь приоритетнее обычной.
CREATE TABLE installation_request (
    id                       BIGSERIAL           PRIMARY KEY,
    subscriber_id            BIGINT              NOT NULL REFERENCES subscriber(id) ON DELETE CASCADE,
    desired_address_id       BIGINT              NOT NULL REFERENCES address(id),
    desired_pbx_id           BIGINT              REFERENCES pbx(id) ON DELETE SET NULL,
    is_privileged            BOOLEAN             NOT NULL DEFAULT FALSE,
    status                   installation_status NOT NULL DEFAULT 'queued',
    submitted_at             TIMESTAMPTZ         NOT NULL DEFAULT NOW(),
    reviewed_at              TIMESTAMPTZ,
    installed_at             TIMESTAMPTZ,
    rejection_reason         VARCHAR(255),
    assigned_phone_number_id BIGINT              REFERENCES phone_number(id) ON DELETE SET NULL,
    CHECK (status != 'rejected' OR rejection_reason IS NOT NULL),
    CHECK (status != 'installed' OR (installed_at IS NOT NULL AND assigned_phone_number_id IS NOT NULL))
);

-- Индекс под выборку из очереди по приоритету: сначала льготники, далее FIFO.
CREATE INDEX ix_install_queue_priority
    ON installation_request (is_privileged DESC, submitted_at)
    WHERE status = 'queued';

CREATE INDEX ix_install_status ON installation_request (status);

-- Общественные телефоны и таксофоны
CREATE TABLE public_phone (
    id              BIGSERIAL         PRIMARY KEY,
    kind            public_phone_kind NOT NULL,
    pbx_id          BIGINT            NOT NULL REFERENCES pbx(id) ON DELETE RESTRICT,
    phone_number_id BIGINT            UNIQUE REFERENCES phone_number(id) ON DELETE SET NULL,
    address_id      BIGINT            NOT NULL REFERENCES address(id),
    installed_at    DATE              NOT NULL,
    is_operational  BOOLEAN           NOT NULL DEFAULT TRUE
);

CREATE INDEX ix_public_phone_pbx     ON public_phone (pbx_id);
CREATE INDEX ix_public_phone_address ON public_phone (address_id);
CREATE INDEX ix_public_phone_kind    ON public_phone (kind);
