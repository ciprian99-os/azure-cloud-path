#Load Balancer, NSG, Firewall etc


# Pasul 1: firewall

Un firewall decide ce trafic are voie să treacă, pe baza unor reguli. O regulă spune de obicei:

- de unde vine traficul (adresa IP sursă)
- încotro merge (adresa IP destinație și portul)
- ce protocol e (TCP/UDP)
- ce se face cu el: allow (lasă) sau deny (blochează)

- Regulile se verifică în ordine. Dacă niciuna nu se potrivește, se aplică o regulă implicită, de obicei „blochează tot ce nu am permis explicit“. În Azure, firewall-ul de la nivel de subnet sau de placă de rețea se numește NSG (Network Security Group), iar regulile lui au o prioritate: cea cu numărul mai mic se verifică prima.


> Experimentul: cum se simte un firewall, față de un port închis

Ai văzut mai devreme că un serviciu oprit dă Connection refused. Un firewall se comportă altfel. Rulează pe rând:

Port închis, calculator care răspunde:

curl -v -m 5 http://localhost:81
echo $?

* -m 5 = renunță după 5 secunde
* portul 81 nu are nimic care să asculte pe el


Adresă care nu răspunde deloc:

curl -v -m 5 http://192.0.2.1
echo $?
192.0.2.1 e o adresă rezervată pentru exemple, la care nu e nimeni, deci pachetul se pierde pe drum, ca și cum ar fi aruncat de un firewall


# Pasul 2: load balancer

Un load balancer primește cererile utilizatorilor și le împarte între mai multe servere identice. Are trei avantaje:

Capacitate: un singur server are o limită, mai multe pot duce mai mult.
Disponibilitate: dacă un server pică, load balancer-ul trimite cererile doar la celelalte.
Adresă unică: utilizatorii folosesc o singură adresă, indiferent câte servere sunt în spate.


> Experiment: două servere mici

Pornim două servere web simple pe porturi diferite, cu pagini diferite.

Comanda 1: pregătești conținutul

* mkdir -p ~/lb/a ~/lb/b
* echo "Server A" > ~/lb/a/index.html
* echo "Server B" > ~/lb/b/index.html
* mkdir -p = creează folderele (și părinții lor), fără eroare dacă există
* echo "..." > fisier = scrie textul în fișier (> suprascrie, cum știi)

Comanda 2: pornești serverele în fundal

* python3 -m http.server 8081 --directory ~/lb/a > /dev/null 2>&1 &
* python3 -m http.server 8082 --directory ~/lb/b > /dev/null 2>&1 &
* python3 -m http.server = pornește un server web foarte simplu
* 8081, 8082 = porturile pe care ascultă
* --directory = folderul ale cărui fișiere le servește
* > /dev/null 2>&1 = aruncă mesajele
* & = rulează în fundal (ca la sleep)

Comanda 3: le testezi

* jobs
* curl http://localhost:8081
* curl http://localhost:8082
* sudo ss -tulpn | grep -E "8081|8082"
* grep -E "8081|8082" = păstrează liniile care conțin 8081 sau 8082 (-E permite |)

Comanda 4: le oprești la final

* kill %1 %2
* jobs
* kill %1 %2 = oprește joburile 1 și 2 (ca la sleep)

# Pasul 3: nginx ca load balancer

Folosim nginx-ul pe care îl ai deja, ca să împartă cererile între cele două servere mici. Totul pe un port nou, 8080, ca să nu strici site-ul de pe portul 80.

> Comanda 1: repornește serverele (dacă le-ai oprit cu kill)

* jobs
* python3 -m http.server 8081 --directory ~/lb/a > /dev/null 2>&1 &
* python3 -m http.server 8082 --directory ~/lb/b > /dev/null 2>&1 &

Dacă jobs arată deja ambele Running, sari peste cele două comenzi cu python3.

> Comanda 2: scrii configurația, fără editor

* sudo tee /etc/nginx/conf.d/lb.conf > /dev/null <<'EOF'
upstream backend {
    server 127.0.0.1:8081;
    server 127.0.0.1:8082;
}

server {
    listen 8080;

    location / {
        proxy_pass http://backend;
    }
}
EOF

Pe bucăți:

* sudo tee fisier = scrie ce primește în fișier, cu drepturi de administrator (sudo echo ... > fisier nu merge, pentru că > se execută cu drepturile tale, nu ale lui sudo)
* <<'EOF' ... EOF = tot textul dintre cele două EOF ajunge ca intrare pentru tee
* upstream backend { ... } = lista de servere din spatele load balancer-ului
* server 127.0.0.1:8081; = un server din listă (adresă și port)
* listen 8080; = nginx primește cereri pe portul 8080
* proxy_pass http://backend; = fiecare cerere e trimisă mai departe unuia dintre serverele din listă

> Comanda 3: verifică și aplică
* sudo nginx -t
* sudo systemctl reload nginx
* nginx -t = verifică sintaxa configurației, fără să schimbe nimic. Trebuie să vezi syntax is ok și test is successful
* reload = aplică configurația nouă fără să oprească nginx (diferit de restart)

> Comanda 4: testează

* for i in 1 2 3 4 5 6; do curl -s http://localhost:8080; done
* for i in 1 2 3 4 5 6; do ...; done = repetă comanda de șase ori
* curl -s = silent, afișează doar răspunsul

> Curăță experimentul

Configurația de load balancer e doar pentru test, nu o lăsa activă:

* kill %2 %3
* jobs
* sudo rm /etc/nginx/conf.d/lb.conf
* sudo nginx -t
* sudo systemctl reload nginx
* curl -I http://localhost
* kill %2 %3 = oprește cele două servere Python (numerele de job le ai din jobs, la tine 2 și 3)
* rm = șterge fișierul de configurație
* nginx -t = verifică sintaxa după ștergere
* curl -I http://localhost = confirmă că site-ul normal, de pe portul 80, merge în continuare (200 OK)

