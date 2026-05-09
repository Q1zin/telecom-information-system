-- Журнал звонков (CDR). Включает межгород.
-- Используется в запросах:
--   №9  — город с max числом межгорода
--   №12 — внутренние АТС с малым числом внешних звонков
CREATE TABLE call_log (
    id                  BIGSERIAL     PRIMARY KEY,
    source_phone_id     BIGINT        NOT NULL REFERENCES phone_number(id) ON DELETE CASCADE,
    destination_number  VARCHAR(32)   NOT NULL,
    destination_city_id BIGINT        REFERENCES city(id) ON DELETE SET NULL,
    is_external         BOOLEAN       NOT NULL DEFAULT FALSE,
    is_intercity        BOOLEAN       NOT NULL DEFAULT FALSE,
    started_at          TIMESTAMPTZ   NOT NULL,
    duration_sec        INT           NOT NULL CHECK (duration_sec >= 0),
    cost                DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (cost >= 0),
    CHECK (NOT is_intercity OR destination_city_id IS NOT NULL),
    CHECK (NOT is_intercity OR is_external)
);

CREATE INDEX ix_call_log_started      ON call_log (started_at);
CREATE INDEX ix_call_log_source       ON call_log (source_phone_id);
CREATE INDEX ix_call_log_dest_city    ON call_log (destination_city_id);
CREATE INDEX ix_call_log_intercity    ON call_log (is_intercity);
CREATE INDEX ix_call_log_external_src ON call_log (source_phone_id, started_at) WHERE is_external = TRUE;
