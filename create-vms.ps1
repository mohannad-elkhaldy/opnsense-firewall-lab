<#
Creates the lab network and two virtual machines in VirtualBox 7:
  lab-pfsense  firewall, one leg on each network
  lab-ubuntu   victim, only reachable through the firewall
Machines and networks that already exist are left alone.

  .\create-vms.ps1 -PfSenseIso C:\iso\netgate-installer.iso -UbuntuIso C:\iso\ubuntu-desktop.iso
#>
param(
    [Parameter(Mandatory)] [string] $PfSenseIso,
    [Parameter(Mandatory)] [string] $UbuntuIso,
    [string] $VBoxManage = "$env:ProgramFiles\Oracle\VirtualBox\VBoxManage.exe",
    [string] $Folder = (Join-Path $HOME 'VirtualBox VMs')
)
$ErrorActionPreference = 'Stop'
$WanNet = 'cyberlab-wan'
$LanNet = 'cyberlab-lan'

foreach ($file in $VBoxManage, $PfSenseIso, $UbuntuIso) {
    if (-not (Test-Path -LiteralPath $file)) { throw "File not found: $file" }
}

function Invoke-VBox {
    $output = & $VBoxManage @args
    if ($LASTEXITCODE -ne 0) { throw "VBoxManage failed: $args" }
    $output
}

function New-LabVm([string] $Name, [string] $OsType, [int] $MemoryMb, [int] $DiskMb, [string] $Iso, [string[]] $Network) {
    if ((Invoke-VBox list vms) -match "^`"$([regex]::Escape($Name))`"") {
        Write-Host "$Name already exists, skipped"
        return
    }
    $disk = Join-Path (Join-Path $Folder $Name) "$Name.vdi"
    Invoke-VBox createvm --name $Name --ostype $OsType --basefolder $Folder --register | Out-Null
    Invoke-VBox modifyvm $Name --memory $MemoryMb --cpus 2 --vram 64 --graphicscontroller vmsvga --audio-driver none @Network
    Invoke-VBox createmedium disk --filename $disk --size $DiskMb | Out-Null
    Invoke-VBox storagectl $Name --name SATA --add sata --portcount 2
    Invoke-VBox storageattach $Name --storagectl SATA --port 0 --device 0 --type hdd --medium $disk
    Invoke-VBox storageattach $Name --storagectl SATA --port 1 --device 0 --type dvddrive --medium $Iso
    Write-Host "$Name created"
}

if (-not ((Invoke-VBox natnetwork list) -match $WanNet)) {
    Invoke-VBox natnetwork add --netname $WanNet --network '10.0.50.0/24' --enable --dhcp on
    Write-Host "Network $WanNet created"
}

New-LabVm 'lab-pfsense' 'FreeBSD_64' 2048 20480 $PfSenseIso @(
    '--nic1', 'natnetwork', '--nat-network1', $WanNet, '--nic2', 'intnet', '--intnet2', $LanNet)
New-LabVm 'lab-ubuntu' 'Ubuntu_64' 4096 25600 $UbuntuIso @('--nic1', 'intnet', '--intnet1', $LanNet)

Write-Host "`nNext: in VirtualBox, set your Kali machine's Adapter 1 to NAT Network, $WanNet. Then follow README.md."
