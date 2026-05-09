-- Базовая таблица АТС (Class Table Inheritance)
CREATE TABLE pbx (
    id             BIGSERIAL    PRIMARY KEY,
    code           VARCHAR(32)  NOT NULL UNIQUE,
    name           VARCHAR(255) NOT NULL,
    pbx_type       pbx_type     NOT NULL,
    number_prefix  VARCHAR(8)   NOT NULL UNIQUE,
    number_length  INT          NOT NULL DEFAULT 7 CHECK (number_length BETWEEN 4 AND 16),
    total_capacity INT          NOT NULL CHECK (total_capacity > 0),
    free_channels  INT          NOT NULL DEFAULT 0 CHECK (free_channels >= 0),
    has_cable      BOOLEAN      NOT NULL DEFAULT TRUE,
    district       VARCHAR(100),
    created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CHECK (free_channels <= total_capacity)
);

-- Подтипы. PRIMARY KEY = pbx_id обеспечивает 1:1 с базовой таблицей.
CREATE TABLE city_pbx (
    pbx_id            BIGINT      PRIMARY KEY REFERENCES pbx(id) ON DELETE CASCADE,
    service_districts TEXT,
    station_index     VARCHAR(16) UNIQUE
);

CREATE TABLE dept_pbx (
    pbx_id               BIGINT       PRIMARY KEY REFERENCES pbx(id) ON DELETE CASCADE,
    department_name      VARCHAR(255) NOT NULL,
    parent_organization  VARCHAR(255),
    has_external_gateway BOOLEAN      NOT NULL DEFAULT FALSE,
    internal_only        BOOLEAN      NOT NULL DEFAULT TRUE
);

CREATE TABLE inst_pbx (
    pbx_id               BIGINT       PRIMARY KEY REFERENCES pbx(id) ON DELETE CASCADE,
    institution_name     VARCHAR(255) NOT NULL,
    institution_type     VARCHAR(64),
    has_external_gateway BOOLEAN      NOT NULL DEFAULT FALSE,
    internal_only        BOOLEAN      NOT NULL DEFAULT TRUE
);
