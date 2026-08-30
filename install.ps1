# Registers snip-to-path to start at logon (HKCU Run) and starts it now.

$name = 'SnipToPath'
$script = Join-Path $PSScriptRoot 'snip-to-path.ps1'
$ps = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'

$value = '{0} -NoProfile -Sta -WindowStyle Hidden -File "{1}"' -f $ps, $script
New-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name $name -Value $value -PropertyType String -Force | Out-Null
Write-Host "registered at logon: HKCU\Software\Microsoft\Windows\CurrentVersion\Run\$name"

$running = Get-CimInstance Win32_Process -Filter "CommandLine LIKE '%snip-to-path.ps1%'"
if ($running) {
    Write-Host "already running (pid $($running.ProcessId -join ', ')), not starting another instance"
    exit 0
}

Start-Process $ps -ArgumentList "-NoProfile -Sta -WindowStyle Hidden -File `"$script`""
Write-Host "started: $script"
