#!/bin/bash
# тест ЛР1: що tcpdump зловив після стандартних утиліт і після scapy
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")"
x() { docker compose exec -T "$@" >/dev/null 2>&1; }
L() { docker compose logs --no-log-prefix t 2>&1 | grep -vE 'tcpdump:|listening on'; }
ok=1
chk() { # $1 назва, $2 лог
  for p in 'ARP, Request who-has 10.18.48.10( \([0-9a-f:]+\))? tell 10.18.51.222' \
           '10.18.51.222.[0-9]+ > 10.18.48.10.500[01]: UDP' \
           'IP 10.18.48.10 > 10.18.49.10: ICMP echo request' \
           'IP 10.18.48.10 > 10.18.49.20: ICMP echo request'; do
    grep -qE "$p" <<<"$2" && echo "  є   $p" || { echo "  НЕМАЄ $p"; ok=0; }
  done
  extra=$(grep -vE 'ARP, (Request who-has [0-9.]+( \([0-9a-f:]+\))? tell|Reply) 10\.18\.51\.222|IP 10\.18\.51\.222\.[0-9]+ > [0-9.]+: UDP|IP 10\.18\.48\.10 > 10\.18\.49\.[0-9]+: ICMP' <<<"$2")
  [ -z "$extra" ] && echo "  зайвого немає" || { echo "  ЗАЙВЕ:"; echo "$extra"; ok=0; }
}
docker compose up -d >/dev/null 2>&1; sleep 3

echo "== 1.1 ping/arping/nc =="
n0=$(L | wc -l)
x a arping -c1 -I eth0 10.18.48.10
x a sh -c 'echo hi | nc -u -w1 10.18.48.10 5000'
x t ping -c1 -W1 10.18.49.10; x t ping -c1 -W1 10.18.49.20
# не повинно потрапити
x a nc -zw1 10.18.48.10 80; x a ping -c1 -W1 10.18.48.10
x b sh -c 'echo hi | nc -u -w1 10.18.48.10 5000'; x b arping -c1 -I eth0 10.18.48.10
x t ping -c1 -W1 10.18.50.5
sleep 1; chk 1.1 "$(L | tail -n +$((n0+1)))"

echo "== 1.2 scapy =="
n1=$(L | wc -l)
x a python3 /s.py a; x t python3 /s.py t
sleep 1; chk 1.2 "$(L | tail -n +$((n1+1)))"

[ $ok = 1 ] && echo "PASS" || { echo "FAIL"; exit 1; }
