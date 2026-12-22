#!/bin/bash
# тест ЛР4 (варіант 5)
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")"
x() { docker compose exec -T "$@" 2>&1; }
ok=1
yes() { if "${@:2}" >/dev/null 2>&1; then echo "  ok   $1"; else echo "  FAIL $1"; ok=0; fi; }
no()  { if "${@:2}" >/dev/null 2>&1; then echo "  FAIL $1"; ok=0; else echo "  ok   $1"; fi; }
docker compose up -d >/dev/null 2>&1; sleep 4
x r1 sh -c ': > /var/log/ulog.log'

echo "== H1,H2 -> зовнішня мережа (все дозволено, NAT) =="
for h in h1 h2; do
  yes "$h ping h3"   x $h ping -c1 -W2 10.10.2.3
  yes "$h tcp:80 h3" x $h curl -s -m3 -o /dev/null http://10.10.2.3/
  yes "$h udp h3"    x $h sh -c 'echo x | nc -u -w1 10.10.2.3 9999'
done
yes "h3 бачить src=R1 (NAT)" sh -c "docker compose logs --no-log-prefix h3 | grep -q '^10.10.2.1 '"
x h1 ping -c1 -W3 8.8.8.8 >/dev/null && echo "  ok   інтернет з h1 (8.8.8.8)" || echo "  warn інтернет з h1 недоступний"

echo "== ICMP до R1 =="
yes "h3 -> r1 ping дозволено" x h3 ping -c1 -W2 10.10.2.1
no  "h4 -> r1 ping заборонено" x h4 ping -c1 -W2 10.10.2.1
no  "h1 -> r1 ping заборонено (інше)" x h1 ping -c1 -W2 10.10.1.1
sleep 1
echo "-- лог R1:"; x r1 grep -E 'OK-H3|DROP-EXT' /var/log/ulog.log | cut -c1-160
yes "лог: OK-H3-R1 є"    docker compose exec -T r1 grep -q 'OK-H3-R1:.*SRC=10.10.2.3 ' /var/log/ulog.log
yes "лог: DROP-EXT-R1 є" docker compose exec -T r1 grep -q 'DROP-EXT-R1:.*SRC=10.10.2.4 ' /var/log/ulog.log

echo "== 2222 -> H1:22 =="
b=$(x h3 sh -c 'nc -w3 10.10.2.1 2222 </dev/null | head -1'); echo "  банер: $b"
[[ $b == SSH-2.0* ]] && echo "  ok   h3 -> r1:2222 -> h1:22" || { echo "  FAIL 2222"; ok=0; }

echo "== решта заборонено =="
no "h3 -> r1:2223"         x h3 nc -zw2 10.10.2.1 2223
no "h3 -> r1:80"           x h3 nc -zw2 10.10.2.1 80
no "h3 -> h1:22 напряму"   x h3 nc -zw2 10.10.1.11 22
no "h3 -> h1 ping напряму" x h3 ping -c1 -W2 10.10.1.11

[ $ok = 1 ] && echo PASS || { echo FAIL; exit 1; }
