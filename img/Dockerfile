FROM debian:12-slim
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    iproute2 iputils-ping iputils-arping iputils-tracepath tcpdump python3-scapy nmap \
    netcat-openbsd curl dnsutils traceroute net-tools iptables \
    isc-dhcp-server isc-dhcp-client frr ulogd2 openssh-server procps \
 && rm -rf /var/lib/apt/lists/*
CMD ["sleep", "infinity"]
