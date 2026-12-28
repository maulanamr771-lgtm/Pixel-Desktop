# Jalankan sekali (dan ulangi kalau menambah akun): menyambungkan Google Calendar ke wallpaper
# dan memperbaruinya otomatis tiap 15 menit lewat Task Scheduler.
# Menghapus jadwal otomatisnya:  Unregister-ScheduledTask -TaskName 'PixelDesktopKalender'
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$urlFile = Join-Path $dir 'kalender-url.txt'
if (-not (Test-Path $urlFile)) {
    Set-Content -Encoding ascii $urlFile @(
        '# Tempel link iCal rahasia, SATU BARIS per kalender / akun Gmail, di bawah baris ini.',
        '# Cara ambil: calendar.google.com > Setelan (roda gigi) > klik nama kalender di kiri >',
        '#             "Integrasikan kalender" > "Alamat rahasia dalam format iCal" > salin.',
        '# Ulangi untuk tiap akun Gmail. Simpan (Ctrl+S) lalu tutup Notepad.',
        '# Jangan bagikan link ini ke siapa pun.')
}
Start-Process notepad.exe -ArgumentList "`"$urlFile`"" -Wait

$skrip = Join-Path $dir 'ambil-kalender.ps1'
& $skrip
if (-not (Test-Path (Join-Path $dir 'kalender-data.js'))) { Write-Host 'Belum tersambung, jadwal otomatis tidak dibuat.'; exit 1 }

# conhost --headless: berjalan tanpa jendela yang berkedip
$aksi = New-ScheduledTaskAction -Execute 'conhost.exe' -Argument "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$skrip`""
$pemicu = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 15)
$setelan = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName 'PixelDesktopKalender' -Action $aksi -Trigger $pemicu -Settings $setelan -Force | Out-Null
Write-Host 'Tersambung. Jadwal akan muncul di wallpaper dalam 15 menit (atau muat ulang wallpaper di Lively).'
