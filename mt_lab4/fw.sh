#!/bin/sh
# R1: NAT + фаєрвол (варіант 5), лог через NFLOG -> ulogd -> /var/log/ulog.log
IN=$(ip -o -4 addr | awk '$4 ~ /^10\.10\.1\.1\//{print $2}')
OUT=$(ip -o -4 addr | awk '$4 ~ /^10\.10\.2\.1\//{print $2}')
H1=10.10.1.11; H3=10.10.2.3
ip route replace default via 10.10.2.254

P=$(ls -d /usr/lib/*/ulogd)
cat > /tmp/u.conf <<EOC
[global]
logfile="/var/log/ulogd.log"
loglevel=3
plugin="$P/ulogd_inppkt_NFLOG.so"
plugin="$P/ulogd_raw2packet_BASE.so"
plugin="$P/ulogd_filter_IFINDEX.so"
plugin="$P/ulogd_filter_IP2STR.so"
plugin="$P/ulogd_filter_PRINTPKT.so"
plugin="$P/ulogd_output_LOGEMU.so"
stack=l1:NFLOG,b1:BASE,i1:IFINDEX,i2:IP2STR,p1:PRINTPKT,e1:LOGEMU
[l1]
group=1
[e1]
file="/var/log/ulog.log"
sync=1
EOC
ulogd -d -c /tmp/u.conf

L() { echo "-j NFLOG --nflog-group 1 --nflog-prefix $1"; }

iptables -P INPUT DROP; iptables -P FORWARD DROP; iptables -P OUTPUT ACCEPT
iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT   -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# дозволити + лог: ICMP echo request/reply від H3 до R1
for t in echo-request echo-reply; do
  iptables -A INPUT -i $OUT -s $H3 -p icmp --icmp-type $t $(L OK-H3-R1:) 
  iptables -A INPUT -i $OUT -s $H3 -p icmp --icmp-type $t -j ACCEPT
done
# заборонити + лог: ICMP echo request/reply від решти зовнішніх хостів до R1
for t in echo-request echo-reply; do
  iptables -A INPUT -i $OUT -p icmp --icmp-type $t $(L DROP-EXT-R1:)
  iptables -A INPUT -i $OUT -p icmp --icmp-type $t -j DROP
done

# дозволити: увесь трафік H1, H2 -> зовнішня мережа
iptables -A FORWARD -i $IN -o $OUT -j ACCEPT
iptables -t nat -A POSTROUTING -o $OUT -j MASQUERADE

# 2222 -> H1:22
iptables -t nat -A PREROUTING -i $OUT -p tcp --dport 2222 -j DNAT --to-destination $H1:22
iptables -A FORWARD -i $OUT -o $IN -p tcp -d $H1 --dport 22 -j ACCEPT
# Docker підміняє чужу src на мосту in, тому SNAT на адресу R1 з боку in
iptables -t nat -A POSTROUTING -o $IN -p tcp -d $H1 --dport 22 -j MASQUERADE

exec sleep infinity
