import sys
from scapy.all import *
conf.verb = 0
t, a = "10.18.48.10", "10.18.51.222"
if sys.argv[1] == "a":
    sendp(Ether(dst="ff:ff:ff:ff:ff:ff") / ARP(op=1, psrc=a, pdst=t))  # ok: ARP
    send(IP(dst=t) / UDP(sport=4000, dport=5001) / Raw("x"))          # ok: UDP
    send(IP(dst=t) / TCP(dport=80, flags="S"))                        # ні: TCP
    send(IP(dst=t) / ICMP())                                          # ні: вхідний ICMP
else:
    for d in ("10.18.49.10", "10.18.49.20"):
        send(IP(dst=d) / ICMP())                                      # ok: ICMP в 10.18.49.0/24
    send(IP(dst="10.18.50.5") / ICMP())                               # ні: інша мережа
    send(IP(dst="10.18.49.10") / UDP(dport=53))                       # ні: не ICMP
