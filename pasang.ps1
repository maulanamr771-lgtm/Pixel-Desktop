# Memasang Pixel Desktop di laptop ini: Lively, wallpaper, data tersimpan, dan layanan penyimpanan.
# Aman dijalankan ulang; data yang sudah ada tidak ditimpa.
# -Uji <folder> : hanya menyalin berkas ke folder itu (tanpa Lively, tanpa startup), untuk pengujian.
param([string]$Uji = '')
$ErrorActionPreference = 'Stop'
$paket = Split-Path -Parent $MyInvocation.MyCommand.Path
$dokumen = if ($Uji) { Join-Path $Uji 'Documents' } else { [Environment]::GetFolderPath('MyDocuments') }
$lokal = if ($Uji) { Join-Path $Uji 'Local' } else { $env:LOCALAPPDATA }
$rumah = Join-Path $dokumen 'PixelDesktop'
$app = Join-Path $rumah 'app'
$lively = Join-Path $env:ProgramFiles 'Lively Wallpaper\Lively.exe'
$lib = Join-Path $lokal 'Lively Wallpaper\Library\wallpapers\pixel-desktop'

if (-not $Uji -and -not (Test-Path $lively)) {
    $perUser = Join-Path $env:LOCALAPPDATA 'Programs\Lively Wallpaper\Lively.exe'
    if (-not (Test-Path $perUser)) {
        if ((Read-Host 'Lively Wallpaper (gratis) belum ada. Pasang sekarang lewat winget? (y/n)') -ne 'y') { Write-Host 'Dibatalkan.'; exit 1 }
        winget install --id rocksdanister.LivelyWallpaper -e --accept-source-agreements --accept-package-agreements
    }
    if (-not (Test-Path $lively)) { $lively = $perUser }
    if (-not (Test-Path $lively)) { Write-Host 'Lively tidak ditemukan. Pasang manual, lalu jalankan lagi.'; exit 1 }
}

New-Item -ItemType Directory -Force $app, $lib | Out-Null
Copy-Item (Join-Path $paket 'wallpaper\*') $app -Force
Copy-Item (Join-Path $paket 'wallpaper\*') $lib -Force

$data = Join-Path $rumah 'data.json'
$bawaan = Join-Path $paket 'data.json'
if (Test-Path $bawaan) {
    if (Test-Path $data) {
        Copy-Item $bawaan (Join-Path $rumah 'data-dari-paket.json') -Force
        Write-Host "Data di laptop ini sudah ada, tidak ditimpa. Data dari paket disimpan sebagai data-dari-paket.json."
    } else { Copy-Item $bawaan $data }
}
if ($Uji) { Write-Host 'Uji selesai.'; exit 0 }

# layanan penyimpanan: jalan sekarang dan otomatis setiap masuk Windows
$argumen = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$app\simpan-data.ps1`""
$ws = New-Object -ComObject WScript.Shell
$lnk = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) 'PixelDesktop-simpan.lnk'))
$lnk.TargetPath = "$env:SystemRoot\System32\conhost.exe"
$lnk.Arguments = $argumen
$lnk.Save()
Start-Process "$env:SystemRoot\System32\conhost.exe" -ArgumentList $argumen -WindowStyle Hidden

# layanan info laptop (sistem, Wi-Fi, musik): sama seperti layanan simpan, jalan otomatis
$argumenInfo = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$app\info-laptop.ps1`""
$lnkInfo = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Startup')) 'PixelDesktop-info.lnk'))
$lnkInfo.TargetPath = "$env:SystemRoot\System32\conhost.exe"
$lnkInfo.Arguments = $argumenInfo
$lnkInfo.Save()
Start-Process "$env:SystemRoot\System32\conhost.exe" -ArgumentList $argumenInfo -WindowStyle Hidden

# supaya bisa mengetik di wallpaper: InputForward = 2 (mouse dan keyboard)
$setelan = Join-Path $env:LOCALAPPDATA 'Lively Wallpaper\Settings.json'
if (-not (Test-Path $setelan)) { Start-Process $lively; Start-Sleep 10 }
if (Test-Path $setelan) {
    $isi = [IO.File]::ReadAllText($setelan)
    if ($isi -notmatch '"InputForward":\s*2') {
        Get-Process Lively* -ErrorAction SilentlyContinue | Stop-Process -Force
        Start-Sleep 2
        Copy-Item $setelan "$setelan.bak" -Force
        [IO.File]::WriteAllText($setelan, ($isi -replace '"InputForward":\s*\d+', '"InputForward": 2'))
    }
}
Start-Process $lively; Start-Sleep 5
& $lively setwp --file $lib
Write-Host ''
Write-Host "Selesai. Data tersimpan di $data"
Write-Host "Untuk Google Calendar, jalankan: $app\pasang-sinkron.ps1"
