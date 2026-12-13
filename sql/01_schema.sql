DROP TABLE IF EXISTS monthly, rates_long, wages, flat_prices, price_index CASCADE;

CREATE TABLE monthly (
    month         date PRIMARY KEY,
    repo_rate     numeric(5, 2) NOT NULL,
    mortgage_rate numeric(5, 2) NOT NULL,
    volume_mln    numeric(12, 1) NOT NULL
);

CREATE TABLE rates_long (
    month             date PRIMARY KEY,
    repo_rate         numeric(5, 2) NOT NULL,
    mortgage_rate_all numeric(5, 2) NOT NULL,
    pribor_1y         numeric(5, 2) NOT NULL,
    bond_5y           numeric(5, 2) NOT NULL
);

CREATE TABLE wages (
    quarter  date PRIMARY KEY,
    avg_wage numeric(10, 0) NOT NULL
);

CREATE TABLE flat_prices (
    year     integer,
    region   text,
    price_m2 numeric(10, 0) NOT NULL,
    PRIMARY KEY (year, region)
);

CREATE TABLE price_index (
    quarter     date,
    region      text,
    price_index numeric(6, 1) NOT NULL,
    PRIMARY KEY (quarter, region)
);