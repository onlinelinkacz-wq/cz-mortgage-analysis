import pandas as pd
from sqlalchemy import create_engine, text

engine = create_engine("postgresql+psycopg2://localhost:5432/cz_mortgage")

tables = {
    "monthly": "month",
    "rates_long": "month",
    "wages": "quarter",
    "flat_prices": None,
    "price_index": "quarter",
}

with engine.begin() as connection:
    with open("sql/01_schema.sql", encoding="utf-8") as file:
        connection.execute(text(file.read()))

    for name, date_column in tables.items():
        dates = [date_column] if date_column else None
        table = pd.read_csv(f"data/clean/{name}.csv", parse_dates=dates)
        table.to_sql(name, connection, if_exists="append", index=False)
        rows = connection.execute(text(f"SELECT count(*) FROM {name}")).scalar()
        print(f"{name:12} {rows} строк")