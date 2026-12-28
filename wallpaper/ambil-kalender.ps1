# Mengunduh jadwal Google Calendar (link iCal rahasia) menjadi kalender-data.js supaya wallpaper bisa membacanya.
# kalender-url.txt: satu link per baris (boleh dari beberapa akun Gmail). Baris berawalan # diabaikan.
# Google tidak mengizinkan halaman lokal mengambil iCal langsung, makanya pakai skrip ini.
$ErrorActionPreference = 'Stop'
$dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$urlFile = Join-Path $dir 'kalender-url.txt'
if (-not (Test-Path $urlFile)) { Write-Host 'kalender-url.txt belum ada.'; exit 0 }
$urls = @(Get-Content $urlFile | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') })
if (-not $urls.Count) { Write-Host 'Belum ada link di kalender-url.txt.'; exit 0 }

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$wc = New-Object Net.WebClient
$wc.Encoding = [Text.Encoding]::UTF8
$isi = @()
$no = 0
foreach ($url in $urls) {
    $no++
    # link tidak dicetak karena bersifat rahasia
    if (-not $url.StartsWith('https://')) { Write-Warning "Link ke-$no harus diawali https://"; continue }
    try {
        $text = $wc.DownloadString($url)
        if ($text -notmatch 'BEGIN:VCALENDAR') { Write-Warning "Link ke-$no bukan file iCal."; continue }
        $isi += ConvertTo-Json $text -Compress
        Write-Host "Link ke-$no : berhasil"
    } catch { Write-Warning "Link ke-$no gagal diunduh. Cek internet atau link-nya." }
}
if (-not $isi.Count) { exit 1 }   # data lama dibiarkan

$out = "window.KALENDER_ICS = [`n" + ($isi -join ",`n") + "`n];`nwindow.KALENDER_WAKTU = '$(Get-Date -Format 'HH:mm')';`n"
$tujuan = @($dir)
$lively = Join-Path $env:LOCALAPPDATA 'Lively Wallpaper\Library\wallpapers\pixel-desktop'
if ((Test-Path $lively) -and ($lively -ne $dir)) { $tujuan += $lively }
foreach ($t in $tujuan) {
    # tulis ke file sementara dulu supaya wallpaper tidak membaca file setengah jadi
    $tmp = Join-Path $t 'kalender-data.tmp'
    [IO.File]::WriteAllText($tmp, $out, (New-Object Text.UTF8Encoding $false))
    Move-Item $tmp (Join-Path $t 'kalender-data.js') -Force
}
