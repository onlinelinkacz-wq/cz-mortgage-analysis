import pandas as pd
from sqlalchemy import create_engine

engine = create_engine("postgresql+psycopg2://localhost:5432/cz_mortgage")

monthly = pd.read_sql("SELECT * FROM v_monthly ORDER BY month", engine, parse_dates=["month"])
rate_lag = pd.read_sql("SELECT * FROM v_rate_lag ORDER BY lag_months", engine)
affordability = pd.read_sql("SELECT * FROM v_affordability ORDER BY region, year", engine)
forecast = pd.read_csv("data/clean/forecast.csv", parse_dates=["month"])

actual = monthly[["month", "mortgage_rate", "volume_bln"]].rename(
    columns={"mortgage_rate": "rate", "volume_bln": "volume"}
)
actual["type"] = "Actual"
forecast["type"] = "Forecast"
timeline = pd.concat([actual, forecast], ignore_index=True)

rate_lag = rate_lag.melt(id_vars="lag_months", var_name="indicator", value_name="correlation")

with pd.ExcelWriter("dashboard/dashboard_data.xlsx", datetime_format="yyyy-mm-dd") as writer:
    monthly.to_excel(writer, sheet_name="monthly", index=False)
    timeline.to_excel(writer, sheet_name="timeline", index=False)
    rate_lag.to_excel(writer, sheet_name="rate_lag", index=False)
    affordability.to_excel(writer, sheet_name="affordability", index=False)

for name, table in [("monthly", monthly), ("timeline", timeline),
                    ("rate_lag", rate_lag), ("affordability", affordability)]:
    print(f"{name:14} {len(table)} rows")