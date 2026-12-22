# network-labs-in-docker

[![ci](https://github.com/zAzot/network-labs-in-docker/actions/workflows/ci.yml/badge.svg)](https://github.com/zAzot/network-labs-in-docker/actions/workflows/ci.yml)

Чотири лабораторні роботи з мережних технологій, відтворені як **самоперевірні стенди в Docker Compose**.
Кожна ЛР запускається однією командою, а скрипт `t.sh` сам підіймає стенд, перевіряє результат і завершується `PASS` або `FAIL`.
Той самий скрипт запускається в GitHub Actions.

| ЛР | Тема | Що перевіряє `t.sh` |
|---|---|---|
| 1 | Фільтр `tcpdump` (`inbound`/`outbound`), перевірка стандартними утилітами та scapy | Що фільтр ловить потрібні ARP, UDP, ICMP і **нічого зайвого** |
| 2 | Два DHCP-сервери (ISC), різні діапазони й DNS, резервація за MAC | Offer від обох серверів, адреса за резервацією, повний DORA, поведінка при вимкненому сервері |
| 3 | Маршрутизація в кільці з 4 маршрутизаторів: static, RIP, OSPF (FRR) | Зв'язність 12 пар хостів і 32 адрес лінків у кожному з трьох режимів, наявність RIP/OSPF-маршрутів, traceroute |
| 4 | Файрвол і NAT (iptables): політика за замовчуванням DROP, DNAT 2222→22, журнал через NFLOG/ulogd2 | Дозволений і заборонений трафік, NAT, запис у журнал, SSH-банер за прокинутим портом |

Умови завдань наведено стисло в коментарях `compose.yaml` і в описі вище; методичні матеріали курсу в репозиторій не входять.

## Запуск

Потрібні Docker (Compose v2) і bash (на Windows: Git Bash).

```bash
docker build -t mt img

cd mt_lab1 && ./t.sh      # tcpdump-фільтр
cd ../mt_lab2 && ./t.sh   # DHCP
cd ../mt_lab3 && ./t.sh   # static -> RIP -> OSPF (близько 5 хвилин)
cd ../mt_lab4 && ./t.sh   # файрвол і NAT
```

Прибрати стенд: `docker compose down -v` у каталозі ЛР, образ: `docker rmi mt`.

Корисне вручну:

```bash
cd mt_lab3 && M=rip docker compose up -d --force-recreate   # M=static|rip|ospf
docker compose exec r1 ip route                              # таблиця маршрутів
cd ../mt_lab4 && docker compose exec r1 cat /var/log/ulog.log   # журнал файрвола
cd ../mt_lab1 && docker compose logs -f t                    # сніфер
```

## Структура

```
img/Dockerfile       спільний образ: iproute2, tcpdump, scapy, isc-dhcp, frr, ulogd2, iptables
mt_lab1/             compose.yaml, s.py (scapy), t.sh, commands.md (докладний опис команд)
mt_lab2/             compose.yaml, s1.conf, s2.conf, d.py (DHCPDISCOVER на scapy), t.sh
mt_lab3/             compose.yaml, r.sh (static/RIP/OSPF), t.sh
mt_lab4/             compose.yaml, fw.sh (iptables, NAT, ulogd), t.sh
```

## Рішення, які варто знати

- **Мережі ЛР2–4 не `internal`.** Docker на internal-мережах відкидає пакети з адресою джерела чи призначення поза підмережею: це ламає `DHCPDISCOVER` (з адреси 0.0.0.0) і транзитну маршрутизацію.
- **ЛР3: лінки між маршрутизаторами нарізані на /29**, а не /30, бо Docker займає адресу під шлюз моста і в /30 не лишається місця. Замість застарілої quagga використано FRR. Зайвий default-маршрут, який додає Docker, видаляється в `r.sh`.
- **ЛР4:** Docker підміняє чужу адресу джерела на мості `in`, тому R1 додатково робить SNAT для перенаправленого `2222→H1:22`. Звичайний `LOG` у контейнері не видно, тому журнал іде через NFLOG → ulogd2 → `/var/log/ulog.log`.
- **ЛР1:** у `tcpdump` використано `inbound`/`outbound`, щоб відрізнити напрямки в одному фільтрі.
- Контейнерам видано лише потрібні можливості (`NET_ADMIN`, `NET_RAW`, у ЛР3 ще `SYS_ADMIN` для FRR), без `privileged`.

## Що перевірено

Усі чотири `t.sh` проходять локально (Docker Desktop, WSL2). Усі чотири лабораторні також проходять у GitHub Actions (матриця з 4 завдань). Тривалість ЛР3 близько 5 хвилин, бо кожному з трьох режимів маршрутизації даємо час на збіжність (до 80 секунд).

## Обмеження

- Тести перевіряють зв'язність і політику, але не навантаження й не відмови каналів (для цього в окремому проєкті є стенд з OSPF між брокерами).
- ЛР4 має перевірку виходу в інтернет (`8.8.8.8`), яка лише попереджає, якщо мережі немає.
- Образ `mt` збирається з `debian:12-slim` без закріплення версій пакетів, тож результат може змінитися з оновленням репозиторію Debian.
