#!/bin/sh
# MODE=static|rip|ospf; NETS - підмережі маршрутизатора; ST - статичні маршрути "дест через;..."
ip route del default 2>/dev/null
case $MODE in
static)
  echo "$ST" | tr ';' '\n' | while read d v; do [ -n "$d" ] && ip route add $d via $v; done ;;
rip|ospf)
  sed -i "s/^${MODE}d=no/${MODE}d=yes/" /etc/frr/daemons
  {
    if [ $MODE = rip ]; then
      echo "router rip"; echo " version 2"; echo " timers basic 5 15 10"
      for n in $NETS; do echo " network $n"; done
    else
      for n in $NETS; do
        echo "interface $(ip -o -4 route show $n | awk '{print $3}')"
        echo " ip ospf network point-to-point"; echo " ip ospf hello-interval 1"; echo " ip ospf dead-interval 4"
      done
      echo "router ospf"
      for n in $NETS; do echo " network $n area 0"; done
    fi
  } > /etc/frr/frr.conf
  chown frr:frr /etc/frr/frr.conf
  /usr/lib/frr/frrinit.sh start >/dev/null 2>&1 ;;
esac
exec sleep infinity
