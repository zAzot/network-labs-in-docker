# DHCPDISCOVER і вивід усіх OFFER (адресу не займає)
from scapy.all import *
conf.verb = 0
conf.checkIPaddr = False
mac = get_if_raw_hwaddr("eth0")[1]
p = (Ether(dst="ff:ff:ff:ff:ff:ff") / IP(src="0.0.0.0", dst="255.255.255.255") /
     UDP(sport=68, dport=67) / BOOTP(chaddr=mac, xid=RandInt(), flags=0x8000) /
     DHCP(options=[("message-type", "discover"), "end"]))
ans, _ = srp(p, iface="eth0", multi=True, timeout=3)
for _, r in sorted(ans, key=lambda x: x[1][IP].src):
    o = {k[0]: k[1] for k in r[DHCP].options if isinstance(k, tuple)}
    print(r[IP].src, r[BOOTP].yiaddr, o.get("lease_time"), o.get("router"), o.get("name_server"))
