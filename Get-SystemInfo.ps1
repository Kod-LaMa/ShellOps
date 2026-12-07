function Get-SystemInfo {
<#
.SYNOPSIS
    Collects identity and operating system information for this computer.
.DESCRIPTION
    Read-only. Uses CIM queries and reads (never writes) one registry key.
    Compatible with Windows PowerShell 5.1 and PowerShell 7.
.EXAMPLE
    . .\src\Get-SystemInfo.ps1
    Get-SystemInfo | Format-List
#>



    [CmdletBinding()]
    param()

    # --- Core queries: if these fail, nothing useful can be shown ---
    try {
        $os   = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $cs   = Get-CimInstance -ClassName Win32_ComputerSystem  -ErrorAction Stop
        $bios = Get-CimInstance -ClassName Win32_BIOS            -ErrorAction Stop
        $cpu  = Get-CimInstance -ClassName Win32_Processor       -ErrorAction Stop | Select-Object -First 1
    }
    catch {
        Write-Warning "Could not read system information: $($_.Exception.Message)"
        return
    }

    
Write-Host '╔══════════════════════════════╗' -ForegroundColor Cyan
Write-Host '║   ShellOps Diagnostic Tool   ║' -ForegroundColor Cyan
Write-Host '╚══════════════════════════════╝' -ForegroundColor Cyan


 Write-Output '  System Information'
 Write-Output '╚════════════════════╝'

    # --- Date format: same on every PC, whatever the Windows language ---
    $dateFormat = 'dd MMM yyyy HH:mm'
    $english    = [cultureinfo]::InvariantCulture

    # --- Current user: name only, without "COMPUTER\" in front ---
    if ($cs.UserName) { $user = ($cs.UserName -split '\\')[-1] }
    else              { $user = '{0} (script user)' -f $env:USERNAME }

    # --- Version label (read-only registry access) ---
    $reg = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction SilentlyContinue

    if ($reg -and $reg.DisplayVersion)  { $versionLabel = $reg.DisplayVersion }   # 20H2 and newer: "22H2"
    elseif ($reg -and $reg.ReleaseId)   { $versionLabel = $reg.ReleaseId }        # 1507 to 2004: "1909"
    else                                { $versionLabel = 'Unknown version' }

    # --- Full build number: 19045 + .6466 ---
    $build = $os.BuildNumber
    if ($reg -and $null -ne $reg.UBR) { $build = '{0}.{1}' -f $build, $reg.UBR }

    $osName = $os.Caption -replace '^Microsoft\s+', ''     # "Microsoft Windows 10 Pro" -> "Windows 10 Pro"

    # --- Model + family ---
    if ($cs.SystemFamily) { $model = '{0} ({1})' -f $cs.Model, $cs.SystemFamily }
    else                  { $model = $cs.Model }

    # --- BIOS version: "R0SET50W (1.34 )" -> "R0SET50W (1.34)" ---
    $biosVersion = $bios.SMBIOSBIOSVersion -replace '\s+\)', ')'

    # --- Firmware type with readable labels ---
    $firmware = 'Not available'
    try {
        $fw = (Get-ComputerInfo -Property BiosFirmwareType -ErrorAction Stop).BiosFirmwareType
        switch ([string]$fw) {
            'Uefi'  { $firmware = 'UEFI' }
            'Bios'  { $firmware = 'Legacy BIOS' }
            default { $firmware = 'Unknown' }
        }
    }
    catch { }

    # --- Processor: remove (R) and (TM), then collapse any double spaces ---
    $cpuName = ($cpu.Name -replace '\(R\)|\(TM\)', '') -replace '\s{2,}', ' '
    $processor = '{0} [ {1} cores / {2} threads ]' -f $cpuName.Trim(), $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors

    # --- Domain (keep the name: IT needs it) or plain "Workgroup" ---
    if ($cs.PartOfDomain) { $network = 'Domain: {0}' -f $cs.Domain }
    else                  { $network = 'Workgroup' }

    # --- Uptime ---
    $uptime     = (Get-Date) - $os.LastBootUpTime
    $uptimeText = '{0} days, {1} hours, {2} minutes' -f $uptime.Days, $uptime.Hours, $uptime.Minutes

    [PSCustomObject]@{
        CurrentUser       = $user
        ComputerName      = $cs.Name
        OsInfo            = '{0} {1} [ Build : {2} ]' -f $osName, $versionLabel, $build
        Architecture      = $os.OSArchitecture
        Manufacturer      = $cs.Manufacturer
        Model             = $model
        BIOSVersion       = $biosVersion
        BIOSFirmwareType  = $firmware
        BIOSSerialNumber  = $bios.SerialNumber
        Processor         = $processor
        BootupState       = $cs.BootupState
        DomainOrWorkgroup = $network
        TimeZone          = (Get-TimeZone).DisplayName
        Locale            = (Get-Culture).Name
        LastBoot          = $os.LastBootUpTime.ToString($dateFormat, $english)
        Uptime            = $uptimeText
        DateNow           = (Get-Date).ToString($dateFormat, $english)
    }
}