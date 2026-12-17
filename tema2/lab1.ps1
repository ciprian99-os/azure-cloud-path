# Define parameters for the script
param(
    [string]$Prefix = "lab1",
    [string]$Location = "northeurope",
    [string]$VnetAddressPrefix = "10.0.0.0/16",
    [string]$SubnetWebAddressPrefix = "10.0.1.0/24",
    [string]$SubnetDbAddressPrefix = "10.0.2.0/24",
    [string]$SubnetWebName = "snet-web",
    [string]$SubnetDbName = "snet-db",
    [string]$VnetName = "vnet-$Prefix",
    [string]$NSGName = "nsg-$Prefix",
    [string]$NSGRuleAllowHTTP = "Allow-HTTP",
    [int]$Priority = 100,
    [int]$Port = 80,
    [string]$Direction = "Inbound",
    [string]$Access = "Allow",
    [string]$Protocol = "Tcp",
    [string]$SourceAddressPrefix = "Internet"
)

$RG = "rg-$Prefix"

if((az group exists --name $RG) -eq "true") {
    Write-Host "Resource group $RG already exists."
    exit 1
} else {
    Write-Host "Creating resource group $RG in location $Location"
    az group create --name $RG --location $Location | Out-Null # Out-Null is used to suppress the output of the command.
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to create resource group $RG." 
        exit 1
    }
    Write-Host "Resource group $RG created successfully."
}

Write-Host ""

az network vnet show --resource-group $RG --name $VnetName *> $null

if ($LASTEXITCODE -ne 0) { ### "- ne 0" means the command failed, which means the vnet does not exist.
    Write-Host "Creating virtual network $VnetName in resource group $RG"

    az network vnet create --name $VnetName --resource-group $RG --location $Location --address-prefixes $VnetAddressPrefix | Out-Null

    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to create virtual network $VnetName." 
        exit 1
    }
    else {
        Write-Host "Virtual network $VnetName created successfully."
        Write-Host "Creating subnets $SubnetWebName and $SubnetDbName in virtual network $VnetName"

        az network vnet subnet create --name $SubnetWebName --resource-group $RG --vnet-name $VnetName --address-prefixes $SubnetWebAddressPrefix | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Host "Failed to create subnet $SubnetWebName." 
            exit 1
        }
        else {
            Write-Host "Subnet $SubnetWebName created successfully."
        }

        az network vnet subnet create --name $SubnetDbName --resource-group $RG --vnet-name $VnetName --address-prefixes $SubnetDbAddressPrefix | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Host "Failed to create subnet $SubnetDbName." 
            exit 1
        }
        else {
            Write-Host "Subnet $SubnetDbName created successfully."
        }
    }
} else {
    Write-Host "Virtual network $VnetName already exists."
}

Write-Host ""

az network nsg show --resource-group $RG --name $NSGName *> $null

if ($LASTEXITCODE -ne 0) {
    Write-Host "Creating Network Security Group $NSGName in resource group $RG"
    
    az network nsg create --resource-group $RG --name $NSGName --location $Location | Out-Null

    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to create NSG $NSGName."
        exit 1
    }
    Write-Host "NSG $NSGName created successfully."
} else {
    Write-Host "NSG $NSGName already exists."
}

Write-Host ""

az network nsg rule show --resource-group $RG --nsg-name $NSGName --name $NSGRuleAllowHTTP *> $null

if($LASTEXITCODE -ne 0) {
    Write-Host "Creating NSG rule $NSGRuleAllowHTTP in network security group $NSGName"

    az network nsg rule create --name $NSGRuleAllowHTTP --nsg-name $NSGName --resource-group $RG --priority $Priority --direction $Direction --access $Access --protocol $Protocol --source-address-prefixes $SourceAddressPrefix --destination-port-ranges $Port | Out-Null

    if ($LASTEXITCODE -ne 0) {
        Write-Host "Failed to create NSG rule $NSGRuleAllowHTTP." 
        exit 1
    }
    else {
        Write-Host "NSG rule $NSGRuleAllowHTTP created successfully."
    }
} else {
    Write-Host "NSG rule $NSGRuleAllowHTTP already exists."
}

Write-Host ""
Write-Host "Attaching NSG $NSGName to subnet $SubnetWebName"

az network vnet subnet update --resource-group $RG --vnet-name $VnetName --name $SubnetWebName --network-security-group $NSGName | Out-Null

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to attach NSG $NSGName to subnet $SubnetWebName."
    exit 1
}
Write-Host "NSG attached successfully."

if ((az group exists --name $RG) -eq "true"){
    Write-Host "=== Resources created successfully in resource group $RG ==="
    Write-Host ""
    az resource list --resource-group $RG -o table
    Write-Host ""
    az network vnet subnet list --resource-group $RG --vnet-name $VnetName -o table
    Write-Host ""
    az network nsg rule list --resource-group $RG --nsg-name $NSGName -o table
    Write-Host ""
    az network vnet subnet show --resource-group $RG --vnet-name $VnetName --name $SubnetWebName --query networkSecurityGroup.id -o tsv
}



