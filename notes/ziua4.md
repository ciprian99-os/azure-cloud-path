# Ziua 4 - Primul contact cu Azure

Scop: am construit în Azure ce am învățat la networking: un VNet cu subnet-uri, un NSG (firewall) cu reguli și un VM pe care am testat regulile.

Toate comenzile sunt **Azure CLI**, rulate în **PowerShell** (pe Windows, nu în WSL).

> Valorile reale (ID subscripție, tenant, IP public) nu apar aici. Nu se pun în repo.

---

## 1. Ierarhia din Azure

```
Tenant (directorul, Microsoft Entra ID)
  └── Subscription (facturare și limite)
        └── Resource Group (container logic pentru resurse)
              └── Resource (VM, VNet, disc, NSG etc.)
```

- **Tenant** = organizația în Entra ID.
- **Subscription** = contul de facturare; resursele costă pe subscripție.
- **Resource Group (RG)** = un "folder" pentru resurse care aparțin împreună.
- Ștergerea unui RG șterge **tot** ce conține. De aceea: **un RG per lab, șters la final** (evit costuri uitate).

---

## 2. Verificări de bază

```powershell
az account show -o table
```
Arată contul și subscripția active. `State` trebuie să fie `Enabled`.
- `az` = Azure CLI
- `account show` = detalii despre contul activ
- `-o table` = rezultat ca tabel (în loc de JSON)

```powershell
az account list-locations --query "[].name" -o tsv
az account list-locations --query "[].name" -o tsv | Select-String europe
```
Listează regiunile. A doua comandă filtrează cele cu "europe" în nume.
- `--query "[].name"` = păstrează doar numele regiunilor (JMESPath)
- `-o tsv` = o valoare pe linie, text simplu
- `Select-String` = echivalentul lui `grep` din PowerShell

---

## 3. Resource Group

```powershell
az group create --name rg-lab1 --location northeurope
```
Creează RG-ul. Căutăm `"provisioningState": "Succeeded"` în răspuns.
- `--name` = numele (prefixul `rg-` e o convenție)
- `--location` = regiunea

```powershell
az group list -o table
az group show --name rg-lab1 -o table
```
Listează RG-urile / arată detaliile unuia.

```powershell
az group delete --name rg-lab1 --yes --no-wait
```
Șterge RG-ul și tot conținutul lui.
- `--yes` = nu cere confirmare
- `--no-wait` = nu așteaptă finalizarea (ștergerea merge în fundal)

**Problemă întâlnită:** în `westeurope`, crearea de resurse a dat
`RequestDisallowedByAzure ... region is currently not accepting new customers`.
Regiunile pot fi restricționate pe anumite subscripții. **`northeurope` a funcționat**, deci am folosit-o pentru tot. RG-ul era gol, l-am șters și l-am recreat în `northeurope`.

---

## 4. VNet și subnet-uri

```powershell
az network vnet create --resource-group rg-lab1 --name vnet-lab1 --location northeurope --address-prefixes 10.0.0.0/16 --subnet-name snet-web --subnet-prefixes 10.0.1.0/24
```
Creează VNet-ul `10.0.0.0/16` și un prim subnet `10.0.1.0/24`.
- `network vnet create` = creează un Virtual Network
- `--address-prefixes` = intervalul întregului VNet
- `--subnet-name` / `--subnet-prefixes` = primul subnet și intervalul lui (în interiorul celui al VNet-ului)

```powershell
az network vnet subnet create --resource-group rg-lab1 --vnet-name vnet-lab1 --name snet-db --address-prefixes 10.0.2.0/24
```
Adaugă al doilea subnet, `snet-db`, cu `10.0.2.0/24`.

```powershell
az network vnet list --resource-group rg-lab1 -o table
az network vnet subnet list --resource-group rg-lab1 --vnet-name vnet-lab1 -o table
```
Verificare. În tabel: `10.0.1.0/24` (snet-web) și `10.0.2.0/24` (snet-db), ambele `Succeeded`.

### Ce am calculat și reținut despre adrese

| Subiect | Rezultat |
|---|---|
| VNet `10.0.0.0/16` | de la `10.0.0.0` la `10.0.255.255`, 65.536 adrese |
| Subnet-uri `/24` într-un `/16` | **256** (al treilea număr merge de la 0 la 255) |
| Adrese într-un `/24` | 256 |
| Adrese folosibile într-un subnet Azure | **251** (Azure rezervă 5 din fiecare subnet) |
| `10.0.1.0/24` și `10.0.2.0/24` | nu se suprapun (al treilea număr diferă) |
| `10.0.1.128/25` | **s-ar suprapune** cu `10.0.1.0/24` (e a doua lui jumătate) |

Cele 5 adrese rezervate se scad **din fiecare subnet**, nu din numărul de subnet-uri.
Subnet-urile dintr-un VNet nu au voie să se suprapună.

**Observație:** în tabelul de subnet-uri, `DefaultOutboundAccess` era `False` la `snet-web` și gol la `snet-db`. Modul în care VM-urile ies implicit pe internet s-a schimbat în Azure; de verificat în documentația actuală când am nevoie de acces la internet din VM.

---

## 5. NSG (Network Security Group)

Un NSG e un set de reguli care permit sau blochează trafic, după sursă, destinație, port și protocol. Se atașează la un subnet sau la placa de rețea a unui VM.

**Regulă de bază:** regulile se verifică în ordinea priorității. **Numărul mai mic se verifică primul.** Prima regulă care se potrivește decide, restul nu se mai citesc. Prioritățile tale sunt între 100 și 4096.

```powershell
az network nsg create --resource-group rg-lab1 --name nsg-web --location northeurope
```
Creează NSG-ul (`nsg-` = prefix-convenție).

```powershell
az network nsg show --resource-group rg-lab1 --name nsg-web --query "defaultSecurityRules[].{nume:name, prioritate:priority, directie:direction, acces:access}" -o table
```
Arată regulile implicite.

| Regulă implicită | Prioritate | Direcție | Acces | Ce face |
|---|---|---|---|---|
| AllowVnetInBound | 65000 | Inbound | Allow | permite traficul din interiorul VNet-ului |
| AllowAzureLoadBalancerInBound | 65001 | Inbound | Allow | permite traficul de la load balancer-ul Azure |
| **DenyAllInBound** | 65500 | Inbound | **Deny** | blochează tot restul care intră |
| AllowVnetOutBound | 65000 | Outbound | Allow | permite traficul spre interiorul VNet-ului |
| AllowInternetOutBound | 65001 | Outbound | Allow | permite traficul spre internet |
| DenyAllOutBound | 65500 | Outbound | Deny | blochează tot restul care iese |

**Cum se citește un tabel de reguli:** întâi coloana *Acces* (Allow/Deny), apoi direcția, apoi numele. Numele poate păcăli (`AllowVnetInBound` **permite**, nu blochează).

### Regula mea: permite HTTP

```powershell
az network nsg rule create --resource-group rg-lab1 --nsg-name nsg-web --name Allow-HTTP --priority 100 --direction Inbound --access Allow --protocol Tcp --source-address-prefixes Internet --destination-port-ranges 80
```
- `nsg rule create` = adaugă o regulă în NSG
- `--name Allow-HTTP` = nume descriptiv
- `--priority 100` = se verifică printre primele (bate regulile implicite)
- `--direction Inbound` = trafic care **intră**
- `--access Allow` = permite
- `--protocol Tcp` = HTTP merge peste TCP
- `--source-address-prefixes Internet` = etichetă Azure pentru "de oriunde de pe internet"
- `--destination-port-ranges 80` = doar portul 80

```powershell
az network nsg rule list --resource-group rg-lab1 --nsg-name nsg-web -o table
```
Arată **doar regulile mele** (cele implicite se văd doar cu `nsg show`).

### Atașez NSG-ul la subnet

```powershell
az network vnet subnet update --resource-group rg-lab1 --vnet-name vnet-lab1 --name snet-web --network-security-group nsg-web
```
- `subnet update` = modifică un subnet existent
- `--network-security-group` = leagă NSG-ul, deci regulile se aplică la tot ce e în `snet-web`

```powershell
az network vnet subnet show --resource-group rg-lab1 --vnet-name vnet-lab1 --name snet-web --query networkSecurityGroup.id -o tsv
```
Verificare: trebuie să afișeze un ID care se termină cu `/nsg-web`.

---

## 6. VM în `snet-web`

```powershell
az vm create --resource-group rg-lab1 --name vm-web1 --location northeurope --image Ubuntu2404 --size Standard_D2alds_v6 --vnet-name vnet-lab1 --subnet snet-web --admin-username azureuser --generate-ssh-keys --nsg '""'
```
- `vm create` = creează VM-ul (plus placa de rețea, discul și IP-ul public)
- `--image Ubuntu2404` = Ubuntu 24.04
- `--size Standard_D2alds_v6` = dimensiunea VM-ului (cea disponibilă pe subscripția mea; `Standard_B1s` nu a mers)
- `--vnet-name` / `--subnet` = îl pune în `snet-web`
- `--admin-username azureuser` = utilizatorul de pe VM
- `--generate-ssh-keys` = creează o cheie SSH în `C:\Users\<utilizator>\.ssh`
- `--nsg '""'` = nu mai creează un NSG separat pe placa de rețea (regulile sunt deja pe subnet); ghilimelele `'""'` sunt o particularitate PowerShell

Rezultat: VM-ul a primit adresa privată `10.0.1.4`, din `10.0.1.0/24`. Primele adrese din subnet sunt rezervate de Azure, de aceea nu a primit `.0` sau `.1`.

```powershell
az resource list --resource-group rg-lab1 -o table
```
Resursele din RG: VNet, NSG, IP public, placa de rețea, VM, disc. Doar VNet-ul și NSG-ul fuseseră create de mine, restul a adăugat `az vm create`.

```powershell
az network nic list --resource-group rg-lab1 --query "[].networkSecurityGroup" -o json
```
A dat `[]`: placa de rețea nu are NSG propriu, regulile vin doar de pe subnet.

```powershell
az network nic list-effective-nsg --resource-group rg-lab1 --name vm-web1VMNic --query "value[].effectiveSecurityRules[].{nume:name, prioritate:priority, acces:access, directie:direction, port:destinationPortRange}" -o table
```
Arată regulile **efective** aplicate plăcii de rețea (adunate din toate locurile). `Allow-HTTP` (100, portul 80) apărea acolo, deci NSG-ul era aplicat corect.

**Cost:** VM-ul (și IP-ul public) costă cât timp există. Prețurile se verifică pe pagina oficială Azure. După test, ștergi RG-ul.

---

## 7. Testul regulilor

Salvez IP-ul public într-o variabilă (ca să nu-l scriu în comenzi):

```powershell
$IP = az vm show -d --resource-group rg-lab1 --name vm-web1 --query publicIps -o tsv
```
- `az vm show -d` = arată și detaliile de rețea (`-d`)
- `$IP = ...` = pune rezultatul într-o variabilă PowerShell

Instalez nginx pe VM **fără SSH** (portul 22 e blocat), prin API-ul Azure:

```powershell
az vm run-command invoke --resource-group rg-lab1 --name vm-web1 --command-id RunShellScript --scripts "sudo apt-get update -y && sudo apt-get install -y nginx && systemctl is-active nginx && ss -tuln | grep ':80 '" --query "value[0].message" -o tsv
```
- `vm run-command invoke` = rulează o comandă pe VM prin Azure, nu prin rețea
- `--command-id RunShellScript` = tipul de comandă (script Linux)
- `--scripts "..."` = ce rulează pe VM

Testele:

```powershell
curl.exe -m 5 -v http://$IP
echo $LASTEXITCODE

curl.exe -m 5 -v http://${IP}:22
echo $LASTEXITCODE
```
- `curl.exe` (cu `.exe`) = programul real; în PowerShell `curl` simplu e o scurtătură către altă comandă
- `-m 5` = renunță după 5 secunde
- `$LASTEXITCODE` = codul de ieșire al ultimei comenzi (ca `$?` în Bash)
- `${IP}:22` = acoladele separă numele variabilei de `:22`

### Rezultate

| Test | Rezultat | Cod | De ce |
|---|---|---|---|
| port 80 | `HTTP/1.1 200 OK`, `Server: nginx` | 0 | se potrivește cu `Allow-HTTP` (100), pachetul trece și nginx răspunde |
| port 22 | `Connection timed out` după 5 s | 28 | nu există regulă `Allow` pentru 22, pachetul ajunge la `DenyAllInBound` (65500) și e **aruncat fără răspuns** |

### Cum depanez după simptom

| Simptom | Ce s-a întâmplat | Unde mă uit |
|---|---|---|
| `200 OK` | merge | - |
| `Connection refused`, imediat (cod 7) | calculatorul răspunde "aici nu ascultă nimeni" | serviciul e oprit sau ascultă pe alt port (`systemctl status`, `ss -tulpn`) |
| Timeout, după așteptare (cod 28) | pachetul nu primește răspuns, e aruncat pe drum | firewall / NSG, rutare, adresă greșită |

Regula practică: **timeout** = verific NSG-ul, **refused** = verific serviciul.

**Rămas neexplicat:** primul test pe portul 80, făcut **înainte** să instalez nginx, a dat timeout, iar eu mă așteptam la `refused`. Cauza nu e dovedită (posibil VM-ul abia creat sau regulile încă nepropagate). De verificat altă dată.

---

## 8. Curățenie

```powershell
az group delete --name rg-lab1 --yes --no-wait
az group list -o table
```
Șterg RG-ul și verific după câteva minute că a dispărut. Comenzile de mai sus se pot relua oricând pentru a reface mediul.

---

## Ce am învățat

- ierarhia Azure și rolul Resource Group-ului
- VNet-uri, subnet-uri și calculul adreselor (256 de subnet-uri `/24` într-un `/16`, 251 de adrese folosibile)
- NSG: reguli, priorități (numărul mic primul), regulile implicite, regula `Allow-HTTP`
- diferența dintre `200`, `refused` și timeout, și ce verific pentru fiecare
- comenzile Azure CLI se citesc de la general la particular: `az` → grup (`network`) → tip de resursă (`nsg`) → acțiune (`show`, `create`, `list`, `delete`); `-h` la capăt arată opțiunile
- fiecare lab într-un Resource Group propriu, șters la final


