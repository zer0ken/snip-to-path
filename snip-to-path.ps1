# Snipping Tool already writes each capture to Pictures\Screenshots and puts the
# image on the clipboard. This watches that folder and adds the saved file's path
# to the clipboard as text, so a terminal Ctrl+V yields the path while image apps
# still paste the image. It creates no files of its own.
#
# Run: powershell.exe -NoProfile -Sta -WindowStyle Hidden -File snip-to-path.ps1

Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$dir = Join-Path $env:USERPROFILE 'Pictures\Screenshots'
if (-not (Test-Path $dir)) { exit 1 }

$logDir = Join-Path $env:LOCALAPPDATA 'SnipToPath'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir 'log.txt'

function Write-Log {
    param([string]$Message)
    try { Add-Content -LiteralPath $log -Encoding UTF8 -Value ((Get-Date -Format 'HH:mm:ss.fff') + '  ' + $Message) } catch { }
}

# the clipboard is a single shared resource; another process holding it open makes
# these calls throw, so every access retries before giving up on this capture
function Invoke-Clip {
    param([scriptblock]$Action)
    for ($i = 0; $i -lt 5; $i++) {
        try { return & $Action } catch { Start-Sleep -Milliseconds 120 }
    }
    throw 'clipboard busy'
}

# carries the image across as raw format bytes rather than a managed Bitmap, so the
# formats stay on the clipboard even if this process is terminated
function Add-PathToClipboard {
    param([string]$Path)
    $orig = Invoke-Clip { [System.Windows.Forms.Clipboard]::GetDataObject() }
    $do = New-Object System.Windows.Forms.DataObject
    $carried = @()
    foreach ($fmt in @('DeviceIndependentBitmap', 'Format17', 'PNG')) {
        if ($orig.GetDataPresent($fmt, $false)) {
            $data = $orig.GetData($fmt, $false)
            if ($data) { $do.SetData($fmt, $false, $data); $carried += $fmt }
        }
    }
    $do.SetText($Path)
    $files = New-Object System.Collections.Specialized.StringCollection
    $files.Add($Path) | Out-Null
    $do.SetFileDropList($files)
    Invoke-Clip { [System.Windows.Forms.Clipboard]::SetDataObject($do, $true) }
    Write-Log ("merged, carried image formats: " + ($carried -join ', '))
}

$fsw = New-Object System.IO.FileSystemWatcher $dir, '*.png'
$fsw.IncludeSubdirectories = $false

Write-Log "watcher started, dir=$dir"

$lastName = ''
$lastTime = [datetime]::MinValue

while ($true) {
    $r = $fsw.WaitForChanged([System.IO.WatcherChangeTypes]::All, 600000)
    if ($r.TimedOut) { continue }

    # a single save raises several events; handle each file once
    if ($r.Name -eq $lastName -and ((Get-Date) - $lastTime).TotalSeconds -lt 5) {
        continue
    }
    $lastName = $r.Name
    $lastTime = Get-Date

    Write-Log "event=$($r.ChangeType) name=$($r.Name)"
    $path = Join-Path $dir $r.Name

    try {
        # the capture tool is still writing; wait until the file opens for read
        $opened = $false
        for ($i = 0; $i -lt 20; $i++) {
            try { [System.IO.File]::Open($path, 'Open', 'Read', 'None').Close(); $opened = $true; break }
            catch { Start-Sleep -Milliseconds 100 }
        }
        if (-not $opened) { Write-Log "  file never became readable: $path"; continue }

        # the clipboard write and the file write race; wait for the image to land
        $ready = $false
        for ($i = 0; $i -lt 30; $i++) {
            if (Invoke-Clip { [System.Windows.Forms.Clipboard]::ContainsImage() }) { $ready = $true; break }
            Start-Sleep -Milliseconds 100
        }
        if (-not $ready) { Write-Log "  no image on clipboard for: $path"; continue }

        Add-PathToClipboard $path

        # a late clipboard write by the capture tool would drop the path; put it back
        Start-Sleep -Milliseconds 700
        $text = Invoke-Clip { [System.Windows.Forms.Clipboard]::GetText() }
        if ($text -ne $path -and (Invoke-Clip { [System.Windows.Forms.Clipboard]::ContainsImage() })) {
            Write-Log '  path was overwritten by a late capture write, re-merging'
            Add-PathToClipboard $path
        }
    } catch {
        Write-Log "  ERROR: $($_.Exception.Message)"
    }
}
