FROM debian:13
RUN apt-get update \
 && apt-get install -y --no-install-recommends systemd systemd-sysv dbus python3 iproute2 iputils-ping curl ca-certificates procps \
 && apt-get clean
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
