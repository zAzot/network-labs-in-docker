#!/bin/bash
# тест ЛР3: усі три режими; на виході стек лишається в ospf
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")"
x() { docker compose exec -T "$@" 2>&1; }
H="h1:192.168.1.10 h2:192.168.1.74 h3:192.168.1.138 h4:192.168.2.10"
R="192.168.3.1 192.168.3.2 192.168.3.9 192.168.3.10 192.168.3.17 192.168.3.18 192.168.3.25 192.168.3.26"
ok=1
all() { # 0 якщо все пінгується
  for s in $H; do for d in $H; do [ ${s%%:*} = ${d%%:*} ] && continue
    x ${s%%:*} ping -c1 -W1 ${d##*:} >/dev/null || return 1; done; done
  for r in r1 r2 r3 r4; do for a in $R; do x $r ping -c1 -W1 $a >/dev/null || return 1; done; done
}
for m in static rip ospf; do
  echo "== $m =="
  M=$m docker compose up -d --force-recreate >/dev/null 2>&1
  for i in $(seq 1 40); do all && break; sleep 2; done
  if all; then echo "  ok   host<->host (12 пар), router->усі 8 лінк-адрес (32)"; else echo "  FAIL ping"; ok=0; fi
  if [ $m != static ]; then
    for r in r1 r2 r3 r4; do
      n=$(x $r ip route | grep -cE 'proto (rip|ospf|188|189)')
      [ "$n" -ge 4 ] && echo "  ok   $r: $n маршрутів від $m" || { echo "  FAIL $r: $n маршрутів від $m"; ok=0; }
    done
  fi
  echo "  таблиця r1:"; x r1 ip route | sed 's/^/    /'
  echo "  traceroute h1->h3:"; x h1 traceroute -n -w1 192.168.1.138 | sed 's/^/    /'
done
[ $ok = 1 ] && echo PASS || { echo FAIL; exit 1; }
