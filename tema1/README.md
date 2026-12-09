
# Tema 1: healthcheck.sh

## Scop

Un script Bash care verifică 5 lucruri pe sistem și scrie rezultatul într-un fișier de log, cu data și ora. Fiecare verificare afișează `OK` sau `FAIL`.

## Cerințe

Scriptul `~/healthcheck.sh` verifică:

1. serviciul **nginx** rulează
2. serviciul **cron** rulează
3. **portul 80** ascultă
4. ai **acces la internet** (ping către `8.8.8.8`)
5. **DNS-ul** funcționează (`nslookup google.com`)

La finalul fiecărei rulări adaugă și:

- spațiul pe disc (partiția `/`)
- numărul de procese

## Formatul log-ului

Fiecare rulare adaugă un bloc în `~/healthcheck.log`:

```
=== 2026-12-09 14:30 ===
nginx: OK
cron: OK
port 80: OK
internet: OK
DNS: FAIL
Disc: /dev/sdd 1007G 1.6G 955G 1% /
Procese: 39
```

Textul îl poți schimba, dar fiecare linie spune clar **ce** a fost verificat și **rezultatul**.

## Reguli

- prima linie a scriptului este `#!/bin/bash` (verifici cu `head -1`)
- în log se adaugă cu `>>`, nu cu `>`
- fiecare mesaj stă într-o **singură pereche de ghilimele**
- fiecare verificare folosește `if / else / fi`
- scriptul nu afișează pe ecran erori inutile (`> /dev/null 2>&1`)

## Comenzi utile

Încearcă-le întâi singure în terminal și vezi codul de ieșire cu `echo $?`:

```bash
systemctl is-active --quiet nginx
ss -tuln | grep -q ":80 "
ping -c 1 -W 2 8.8.8.8 > /dev/null 2>&1
nslookup google.com > /dev/null 2>&1
```

- `grep -q` nu afișează nimic, doar returnează un cod (0 dacă a găsit)
- `-c 1` trimite un singur pachet, `-W 2` așteaptă maxim 2 secunde

## Cum se testează

1. **Totul pornit:** toate liniile sunt `OK`.
2. **nginx oprit** (`sudo systemctl stop nginx`): `nginx` și `port 80` devin `FAIL`, restul rămân `OK`. Repornește-l la final.
3. **Rulat de 3 ori:** în log apar 3 blocuri, nu doar ultimul.

## Partea 2: cron

1. Programează scriptul să ruleze **la fiecare 5 minute** (indiciu: `*/5` în câmpul minutelor).
2. Folosește calea completă a scriptului și adaugă linia în crontab fără editor.
3. Așteaptă 10-15 minute și verifică `cat ~/healthcheck.log`.
4. **Oprește testul** cu `crontab -r`.

## Bonus

Dacă **cel puțin o verificare a eșuat**, scriptul se termină cu `exit 1`, iar dacă toate au trecut, cu `exit 0`. (Indiciu: o variabilă pe care o schimbi când ceva eșuează.)

## De predat

- [ ] `healthcheck.sh` în acest folder
- [ ] conținutul lui `healthcheck.log` după testele 1-3
- [ ] README completat cu: ce face scriptul, cum se rulează, ce verifică