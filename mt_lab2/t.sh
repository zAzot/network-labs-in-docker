#!/bin/bash
# тест ЛР2
export MSYS_NO_PATHCONV=1
cd "$(dirname "$0")"
x() { docker compose exec -T "$@" 2>&1; }
ok=1
eq() { [ "$2" = "$3" ] && echo "  ok   $1" || { echo "  FAIL $1: [$2] != [$3]"; ok=0; }; }
docker compose up -d >/dev/null 2>&1; sleep 4

offer() { # $1 offers $2 сервер $3-$4 діапазон $5 dns
  awk -v s="$2" -v lo="$3" -v hi="$4" -v d="$5" '$1==s { split($2,a,"."); if (a[1]"."a[2]"."a[3]=="192.168.41" && a[4]>=lo && a[4]<=hi && a[4]!=101 && $3==1200 && $4=="192.168.41.1" && $5==d) f=1 } END { exit !f }' <<<"$1"     && echo "  ok   offer від $2 ($3-$4, dns $5, lease 1200, gw .1)" || { echo "  FAIL offer від $2"; ok=0; }
}
echo "== offers для звичайного клієнта =="
o=$(x c python3 /d.py); echo "$o"
offer "$o" 192.168.41.11 100 120 8.8.8.8
offer "$o" 192.168.41.12 121 125 192.168.41.2

echo "== клієнт з резервацією =="
o=$(x r python3 /d.py); echo "$o"
eq "обидва дали .101" "$(awk '{print $2}' <<<"$o" | sort | uniq -c | tr -s ' ')" " 2 192.168.41.101"

echo "== повний DORA (dhclient) =="
l=$(x c timeout 20 dhclient -d -1 -v -sf /bin/true -lf /tmp/l -pf /tmp/p eth0 | grep -E 'DHCPACK|bound to'); echo "$l"
grep -q 'bound to 192.168.41.1[0-2][0-9]' <<<"$l" && echo "  ok   lease отримано" || { echo "  FAIL lease"; ok=0; }

echo "== s1 вимкнено -> лише s2 =="
docker compose stop s1 >/dev/null 2>&1
o=$(x c python3 /d.py); echo "$o"
eq "1 offer від s2" "$(awk '{print $1}' <<<"$o")" "192.168.41.12"
docker compose start s1 >/dev/null 2>&1

[ $ok = 1 ] && echo PASS || { echo FAIL; exit 1; }
