-- Адреса в городе. Один и тот же адрес может использоваться абонентом, номером и общ. телефоном.
CREATE TABLE address (
    id          BIGSERIAL    PRIMARY KEY,
    postal_code VARCHAR(20),
    district    VARCHAR(100) NOT NULL,
    street      VARCHAR(200) NOT NULL,
    house       VARCHAR(50)  NOT NULL,
    apartment   VARCHAR(50)
);

-- Уникальность с учётом NULL apartment (PG 15+)
CREATE UNIQUE INDEX uq_address_full
    ON address (district, street, house, apartment)
    NULLS NOT DISTINCT;

CREATE INDEX ix_address_house    ON address (district, street, house);
CREATE INDEX ix_address_district ON address (district);

-- Города-направления для журнала межгорода
CREATE TABLE city (
    id        BIGSERIAL    PRIMARY KEY,
    name      VARCHAR(128) NOT NULL UNIQUE,
    area_code VARCHAR(8)   NOT NULL UNIQUE
);
