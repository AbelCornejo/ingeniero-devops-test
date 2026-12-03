
import csv
import sys
import time
import socket

from datetime import datetime
from urllib.request import urlopen
from urllib.error import HTTPError, URLError


TIMEOUT = 5
ROJO = "\033[91m"
RESET = "\033[0m"


def verificar_servicio(url):

    timestamp = datetime.now().isoformat(timespec="seconds")
    inicio = time.perf_counter()

    status_code = ""
    estado = "CAIDO"

    try:
        with urlopen(url, timeout=TIMEOUT) as respuesta:
            status_code = respuesta.status

            if 200 <= status_code < 300:
                estado = "ARRIBA"

    except HTTPError as error:
        status_code = error.code

    except (TimeoutError, socket.timeout):
        status_code = "TIMEOUT"

    except URLError as error:
        if isinstance(error.reason, (TimeoutError, socket.timeout)):
            status_code = "TIMEOUT"
        else:
            status_code = "ERROR_CONEXION"

    except ValueError:
        status_code = "URL_INVALIDA"

    tiempo_respuesta = round(
        (time.perf_counter() - inicio) * 1000, 2
    )

    mensaje = (
        f"{url} | HTTP: {status_code} | "
        f"{tiempo_respuesta} ms | {estado}"
    )

    if estado == "CAIDO":
        print(f"{ROJO}{mensaje}{RESET}")
    else:
        print(mensaje)

    return [
        timestamp,
        url,
        status_code,
        tiempo_respuesta,
        estado
    ]


def main():

    archivo_urls = sys.argv[1] if len(sys.argv) > 1 else "urls.txt"

    try:
        with open(archivo_urls, "r", encoding="utf-8") as archivo:
            urls = [
                linea.strip()
                for linea in archivo
                if linea.strip()
            ]

    except OSError as error:
        print(f"No se pudo leer el archivo de URLs: {error}")
        return

    if not urls:
        print("No se encontraron URLs para verificar.")
        return

    with open(
        "health_check.csv",
        "w",
        newline="",
        encoding="utf-8"
    ) as archivo_csv:

        escritor = csv.writer(archivo_csv)

        escritor.writerow([
            "timestamp",
            "url",
            "status_code",
            "response_time_ms",
            "estado"
        ])

        for url in urls:
            resultado = verificar_servicio(url)
            escritor.writerow(resultado)

    print("\nResultados guardados en health_check.csv")


if __name__ == "__main__":
    main()
