#!/bin/bash

exec >> "$HOME/tema1/healthcheck.log" 2>&1

echo "=======$(date +%Y-%m-%d_%H-%M)======="

REZULTAT=0

if systemctl is-active --quiet nginx; then
	echo "nginx: OK"
else 
	echo "nginx: FAIL"
	REZULTAT=1
fi

if systemctl is-active --quiet cron; then
	echo "cron: OK"
else
	echo "cron: FAIL"
	REZULTAT=1
fi

if ss -tuln | grep -q ":80 "; then
	echo "port 80: OK"
else
	echo "port 80: FAIL"
	REZULTAT=1
fi

if ping -c 1 -W 2 8.8.8.8 > /dev/null 2>&1; then
	echo "internet: OK"
else
	echo "internet: FAIL"
	REZULTAT=1
fi

if nslookup google.com > /dev/null 2>&1; then
	echo "DNS: OK"
else
	echo "DNS: FAIL"
	REZULTAT=1
fi

echo "Disc: $(df -h / | tail -1)"
echo "Procese: $(ps aux | wc -l)"

echo "Rezultat: $REZULTAT"
exit $REZULTAT
