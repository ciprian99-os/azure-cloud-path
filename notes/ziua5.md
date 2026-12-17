# Ziua 5 – Identitate și administrare

## Entra ID
- Tenant = instanță de Entra ID (registrul de identități); subscription = locul unde creez resurse și unde se adună costurile.
- Contul meu personal apare în tenant ca utilizator extern (#EXT#).
- Rolurile se dau grupurilor, nu oamenilor: mai ușor de urmărit și de schimbat.
- Comenzi: `az account show`, `az ad signed-in-user show`, `az ad group create`, `az ad group member add/list`, `az ad group delete`.

## RBAC
- Cine + ce rol + unde (scope). Permisiunile din mai multe roluri se adună.
- Atribuirile se moștenesc de sus în jos (subscription -> resource group).
- Atribuire orfană: apare ca "Unknown" când identitatea a fost ștearsă. La ștergerea unei identități, șterg și atribuirile ei.
- Comenzi: `az role assignment create/list/delete`.

## Tag-uri
- `az group update --tags` ÎNLOCUIEȘTE toate tag-urile.
- `az tag update --operation merge` adaugă fără să piardă; `delete` scoate doar tag-ul numit.
- Numele tag-urilor nu țin cont de majuscule, valorile da.

## Policy
- RBAC = cine are voie să facă ce; Policy = ce resurse sunt acceptate. Nici Owner nu o ocolește.
- Definiție + atribuire (assignment); fără atribuire nu se aplică nimic.
- Politica "Require a tag on resources" (mod Indexed) a refuzat un storage account fără tag: RequestDisallowedByPolicy.
- Atribuirea poate avea nevoie de ~30 min ca să devină activă.

## Lock-uri
- CanNotDelete: ștergerea e blocată chiar și pentru Owner (eroare ScopeLocked); scot întâi lock-ul, apoi șterg.
- Comenzi: `az lock create/delete/list`.

## De verificat
- La nivel de subscription am văzut o atribuire Contributor orfană (grup șters) și două atribuiri Owner de tip User; de clarificat ce sunt.

