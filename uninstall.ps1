# Removes the logon entry and stops any running snip-to-path process.

$name = 'SnipToPath'
Remove-ItemProperty -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -Name $name -ErrorAction SilentlyContinue
Write-Host "removed logon entry: $name"

Get-CimInstance Win32_Process -Filter "CommandLine LIKE '%snip-to-path.ps1%'" |
    ForEach-Object {
        Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
        Write-Host "stopped process: $($_.ProcessId)"
    }
