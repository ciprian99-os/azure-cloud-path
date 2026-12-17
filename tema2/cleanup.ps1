#define param
param([string]$Prefix = "lab1")

$RG = "rg-$Prefix"

if((az group exists --name $RG) -eq "true"){
    $Answer = Read-Host "Resource group $RG already exists. Do you want to delete it and all its resources? (y/n)"
    if($Answer -ne "y") {
        Write-Host "Exiting script."
        exit 0
    }
    Write-Host "Deleting it..."
    az group delete --name $RG --yes | Out-Null # Out-Null is used to suppress the output of the command.
    if($LASTEXITCODE -ne 0) {
        Write-Host "Failed to delete resource group $RG." 
        exit 1
    }
    Write-Host "Resource group $RG deleted successfully."
}else{
    Write-Host "Resource group $RG does not exist."
}

