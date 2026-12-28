<#
Creates the lab network and two virtual machines in VirtualBox 7:
  lab-opnsense  firewall, one leg on each network, made from the OPNsense nano image
  lab-victim    a copy of your Kali machine, only reachable through the firewall
Machines and networks that already exist are left alone. Shut Kali down first.

  .\create-vms.ps1 -OpnsenseImage C:\iso\OPNsense-26.7-nano-amd64.img -KaliName "kali"
#>
param(
    [Parameter(Mandatory)] [string] $OpnsenseImage,
    [Parameter(Mandatory)] [string] $KaliName,
    [string] $VBoxManage = "$env:ProgramFiles\Oracle\VirtualBox\VBoxManage.exe",
    [string] $Folder = (Join-Path $HOME 'VirtualBox VMs')
)
$ErrorActionPreference = 'Stop'
$WanNet = 'cyberlab-wan'
$LanNet = 'cyberlab-lan'

foreach ($file in $VBoxManage, $OpnsenseImage) {
    if (-not (Test-Path -LiteralPath $file)) { throw "File not found: $file" }
}

function Invoke-VBox {
    # VBoxManage prints progress on the error stream, so only the exit code counts.
    $ErrorActionPreference = 'Continue'
    $output = & $VBoxManage @args 2>&1 | ForEach-Object { "$_" }
    if ($LASTEXITCODE -ne 0) { throw "VBoxManage $args failed: $output" }
    $output
}

function Test-Vm([string] $Name) {
    [bool](@(Invoke-VBox list vms) -match "^`"$([regex]::Escape($Name))`"")
}

if (-not (Test-Vm $KaliName)) { throw "No machine called '$KaliName' in VirtualBox" }

if (-not (@(Invoke-VBox natnetwork list) -match $WanNet)) {
    Invoke-VBox natnetwork add --netname $WanNet --network '10.0.50.0/24' --enable --dhcp on | Out-Null
    Write-Host "Network $WanNet created"
}

$vm = 'lab-opnsense'
if (Test-Vm $vm) {
    Write-Host "$vm already exists, skipped"
} else {
    $vmFolder = Join-Path $Folder $vm
    $disk = Join-Path $vmFolder "$vm.vdi"
    Invoke-VBox createvm --name $vm --ostype FreeBSD_64 --basefolder $Folder --register | Out-Null
    # OPNsense takes the first card as LAN and the second as WAN.
    Invoke-VBox modifyvm $vm --memory 2048 --cpus 2 --vram 32 --graphicscontroller vmsvga --audio-driver none `
        --nic1 intnet --intnet1 $LanNet --nic2 natnetwork --nat-network2 $WanNet `
        --uart1 0x3F8 4 --uartmode1 file (Join-Path $vmFolder 'console.txt') | Out-Null
    Invoke-VBox convertfromraw $OpnsenseImage $disk --format VDI | Out-Null
    Invoke-VBox modifymedium disk $disk --resize 20480 | Out-Null
    Invoke-VBox storagectl $vm --name SATA --add sata --portcount 1 | Out-Null
    Invoke-VBox storageattach $vm --storagectl SATA --port 0 --device 0 --type hdd --medium $disk | Out-Null
    Write-Host "$vm created"
}

if (Test-Vm 'lab-victim') {
    Write-Host 'lab-victim already exists, skipped'
} else {
    Write-Host "Copying $KaliName, this takes a few minutes..."
    Invoke-VBox clonevm $KaliName --name lab-victim --register | Out-Null
    Invoke-VBox modifyvm lab-victim --memory 3072 --cpus 2 --nic1 intnet --intnet1 $LanNet --nic2 none | Out-Null
    Write-Host 'lab-victim created'
}

Write-Host "`nNext: in VirtualBox, set Adapter 1 of $KaliName to NAT Network, $WanNet. Then follow README.md."
