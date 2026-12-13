"""Скачивает сырые данные ЧНБ и ЧСУ в data/raw. Ничего не чистит и не меняет.

Запуск: python download_data.py   (сначала: pip install -r requirements.txt)
Ряды ARAD скачиваются, только если в .env есть личный ключ API (образец: .env.example).
Без ключа используй файлы, выгруженные с сайта ARAD вручную: скрипт их не трогает.
"""
import os
import sys
from pathlib import Path

import requests
from dotenv import load_dotenv

ROOT = Path(__file__).parent
RAW = ROOT / "data" / "raw"

ARAD = "https://www.cnb.cz/aradb/api/v1/data"
CZSO = "https://data.csu.gov.cz/api/dotaz/v1/data/vybery/{}?format=CSV&kodZvlast=true"

# Ипотеки домохозяйствам, новые договоры, кроны, банки и стройсберкассы.
# MOBJ = объём, MIRS = ставка. Код перед 111: 011 все, 013 чистые новые,
# 012 рефинансирование, 014 прочие новые договорённости.
MORTGAGES = ",".join(
    f"SMIRNOOBUV{kind}406CZK{part}111"
    for kind in ("MOBJ", "MIRS")
    for part in ("011", "013", "012", "014")
)

# Имя файла -> (адрес, параметры). Параметры есть только у ARAD.
SOURCES = {
    "cnb_repo_rate.txt": (
        "https://www.cnb.cz/en/faq/.galleries/development_of_the_cnb_2w_repo_rate.txt", None),
    "arad_api_mortgages.csv": (ARAD, {"indicator_id_list": MORTGAGES}),
    # Набор 1170: PRIBOR и доходность чешских гособлигаций, средние за месяц
    "arad_api_market_rates.csv": (ARAD, {"set_id": "1170"}),
    "czso_wages.csv": (CZSO.format("MZDQ1T1"), None),
    "czso_flat_price_index.csv": (CZSO.format("CEN0401T02"), None),
    "czso_price_per_m2.csv": (CZSO.format("CEN0402T02"), None),
}


def fetch(url, params, key):
    if params is not None:
        params = {**params, "api_key": key}
    response = requests.get(url, params=params, timeout=60)
    if response.status_code != 200:
        raise RuntimeError(f"сервер ответил {response.status_code}: {response.text[:200]}")
    if response.content.count(b"\n") < 5:
        raise RuntimeError("подозрительно короткий ответ")
    return response.content


def main() -> int:
    load_dotenv(ROOT / ".env")
    key = os.getenv("ARAD_API_KEY", "").strip()
    RAW.mkdir(parents=True, exist_ok=True)
    failed = False
    for name, (url, params) in SOURCES.items():
        if params is not None and not key:
            print(f"ПРОПУСК {name:28} нет ключа ARAD в .env")
            continue
        try:
            body = fetch(url, params, key)
        except (RuntimeError, requests.RequestException) as error:
            failed = True  # старый файл остаётся на месте
            message = str(error).replace(key, "***") if key else str(error)
            print(f"ОШИБКА  {name:28} {' '.join(message.split())}")
            continue
        (RAW / name).write_bytes(body)
        print(f"OK      {name:28} {len(body.splitlines()):>5} строк")
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
