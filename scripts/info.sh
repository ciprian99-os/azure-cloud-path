#!/bin/bash

echo "======= Raport sistem ======="
echo "Data: $(date +%Y-%m-%d_%H-%M)"
echo "Utilizator: $(whoami)"
echo "Calculator: $(hostname)"
echo "Timp functionare: $(uptime -p)"
echo "Disc: $(df -h / | tail -1)"
echo "Procese: $(ps aux | wc -l)"


