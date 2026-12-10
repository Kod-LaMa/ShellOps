<#
.SYNOPSIS
    ShellOps Windows IT Diagnostic Toolkit: main entry point.
.DESCRIPTION
    Shows a menu. Use the Up/Down arrow keys to move, Enter to choose
    and Esc to exit. Falls back to a numbered menu in PowerShell ISE.
.EXAMPLE
    .\src\Invoke-Diagnostics.ps1
#>

# --- Load modules ---
. "$PSScriptRoot\Get-SystemInfo.ps1"

# ================= Display helpers =================

function Write-Banner {
    Write-Host '╔══════════════════════════════╗' -ForegroundColor Cyan
    Write-Host '║   ShellOps Diagnostic Tool   ║' -ForegroundColor Cyan
    Write-Host '╚══════════════════════════════╝' -ForegroundColor Cyan
    Write-Host ''
}

function Write-SectionHeader {
    param([string]$Title)
    Write-Host ("  {0}" -f $Title.ToUpper()) -ForegroundColor Yellow
    Write-Host ('  ' + ('─' * 40)) -ForegroundColor DarkGray
}

function Write-KeyHint {
    Write-Host ''
    Write-Host '  ↑ ↓'       -ForegroundColor Cyan     -NoNewline
    Write-Host ' move    '   -ForegroundColor DarkGray -NoNewline
    Write-Host 'Enter'       -ForegroundColor Cyan     -NoNewline
    Write-Host ' select    ' -ForegroundColor DarkGray -NoNewline
    Write-Host 'Esc'         -ForegroundColor Cyan     -NoNewline
    Write-Host ' exit'       -ForegroundColor DarkGray
}

function Show-Menu {
    param(
        [string]$Title,
        [string[]]$Options,
        [string[]]$Descriptions = @()
    )

    Clear-Host
    Write-Banner

    # --- Fallback: no real console (e.g. PowerShell ISE) -> numbered menu ---
    if ($Host.Name -eq 'Windows PowerShell ISE Host' -or [Console]::IsInputRedirected) {
        Write-Host $Title
        for ($i = 0; $i -lt $Options.Count; $i++) {
            Write-Host ('  {0}. {1}' -f ($i + 1), $Options[$i])
        }
        while ($true) {
            $answer = Read-Host 'Type a number and press Enter'
            $number = 0
            if ([int]::TryParse($answer, [ref]$number) -and $number -ge 1 -and $number -le $Options.Count) {
                return ($number - 1)
            }
            Write-Host "  Please type a number from 1 to $($Options.Count)." -ForegroundColor Red
        }
    }

    # --- Header ---
    $e   = [char]27
    $now = (Get-Date).ToString('dd MMM yyyy HH:mm', [cultureinfo]::InvariantCulture)
    Write-Host ('  Computer: {0}    {1}' -f $env:COMPUTERNAME, $now) -ForegroundColor DarkGray
    Write-Host ''
    Write-Host "  $e[4m$Title$e[0m"          # underlined title
    Write-KeyHint
    Write-Host ''

    # --- Arrow-key menu ---
    $selected = 0
    $top = [Console]::CursorTop
    try { [Console]::CursorVisible = $false } catch { }

    try {
        while ($true) {
            [Console]::SetCursorPosition(0, $top)

            for ($i = 0; $i -lt $Options.Count; $i++) {
                if ($i -eq $selected) {
                    $line = ('  * ' + $Options[$i]).PadRight(60)
                    Write-Host $line -ForegroundColor Green
                }
                else {
                    $color = 'White'
                    if ($Options[$i] -eq 'Exit') { $color = 'DarkGray' }   # dim Exit
                    $line = ('    ' + $Options[$i]).PadRight(60)
                    Write-Host $line -ForegroundColor $color
                }
            }

            # --- Description of the highlighted option ---
            $description = ''
            if ($selected -lt $Descriptions.Count) { $description = $Descriptions[$selected] }
            Write-Host ''
            $line = ('  ' + $description).PadRight(70)
            Write-Host $line -ForegroundColor Cyan

            $key = [Console]::ReadKey($true)
            switch ($key.Key) {
                'UpArrow'   { if ($selected -gt 0) { $selected-- } else { $selected = $Options.Count - 1 } }
                'DownArrow' { if ($selected -lt $Options.Count - 1) { $selected++ } else { $selected = 0 } }
                'Enter'     { return $selected }
                'Escape'    { return ($Options.Count - 1) }   # Esc = last option (Exit)
            }
        }
    }
    finally {
        try { [Console]::CursorVisible = $true } catch { }
    }
}

# ================= Main program =================

$menu = [ordered]@{
    'System Information'     = 'Computer name, Windows version, BIOS and uptime'
    'Hardware & Performance' = 'Processor, memory (RAM) , graphics card , storage info'
    'Network & Connectivity' = 'Network adapters, IP settings, DNS and internet access'
    'Windows Events'         = 'Recent errors and critical events from Windows logs'
    'Exit'                   = 'Close ShellOps'
}
$options = @($menu.Keys)

while ($true) {
    $choice = Show-Menu -Title 'What would you like to check?' -Options $options -Descriptions @($menu.Values)
    $name   = $options[$choice]

    if ($name -eq 'Exit') { break }

    Clear-Host
    Write-Banner
    Write-SectionHeader $name

    try {
        switch ($name) {
            'System Information' { Get-SystemInfo | Format-List | Out-Host }
            default              { Write-Host "`n  This module is not available yet.`n" -ForegroundColor DarkYellow }
        }
    }
    catch {
        Write-Host "`n  This check failed: $($_.Exception.Message)`n" -ForegroundColor Red
    }

    Read-Host 'Press Enter to return to the menu'
}

Clear-Host
Write-Host 'Goodbye!' -ForegroundColor Cyan
