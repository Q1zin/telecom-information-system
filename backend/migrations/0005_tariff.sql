-- Тариф с временными версиями.
-- Активный тариф — тот, у которого CURRENT_DATE BETWEEN effective_from AND COALESCE(effective_to-1, '9999-12-31')
CREATE TABLE tariff (
    id                     BIGSERIAL     PRIMARY KEY,
    name                   VARCHAR(64)   NOT NULL,
    base_fee               DECIMAL(10,2) NOT NULL CHECK (base_fee >= 0),
    parallel_surcharge     DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (parallel_surcharge >= 0),
    twin_discount          DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (twin_discount >= 0),
    intercity_surcharge    DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (intercity_surcharge >= 0),
    privilege_discount_pct DECIMAL(5,2)  NOT NULL DEFAULT 50.00 CHECK (privilege_discount_pct BETWEEN 0 AND 100),
    connection_fee         DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (connection_fee >= 0),
    penalty_per_day        DECIMAL(10,2) NOT NULL DEFAULT 0 CHECK (penalty_per_day >= 0),
    effective_from         DATE          NOT NULL,
    effective_to           DATE,
    CHECK (effective_to IS NULL OR effective_to > effective_from)
);

CREATE INDEX ix_tariff_period ON tariff (effective_from, effective_to);

-- Не более одного активного тарифа в один и тот же момент (через EXCLUDE с диапазоном)
ALTER TABLE tariff ADD CONSTRAINT uq_tariff_no_overlap
    EXCLUDE USING gist (
        daterange(effective_from, COALESCE(effective_to, DATE 'infinity'), '[)') WITH &&
    );
