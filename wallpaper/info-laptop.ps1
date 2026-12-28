# Layanan info laptop Pixel Desktop: CPU, RAM, disk, Wi-Fi, dan musik yang sedang diputar (Spotify atau aplikasi media lain).
# Hanya menerima sambungan dari laptop ini dan hanya dari halaman wallpaper Lively, sama seperti simpan-data.ps1.
param([int]$Port = 47654, [string]$AsalTambahan = '')
$ErrorActionPreference = 'Stop'

# Kontrol media Windows (WinRT) dipakai lewat PowerShell 5.1
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -like 'IAsyncOperation*' } | Select-Object -First 1
function Tunggu($op, [Type]$tipe) { $t = $asTask.MakeGenericMethod($tipe).Invoke($null, @($op)); $t.Wait(-1) | Out-Null; $t.Result }
[void][Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager, Windows.Media.Control, ContentType = WindowsRuntime]
[void][Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties, Windows.Media.Control, ContentType = WindowsRuntime]
$tipeMgr = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionManager]
$tipeProp = [Windows.Media.Control.GlobalSystemMediaTransportControlsSessionMediaProperties]

function Ambil-Musik {
    try {
        $mgr = Tunggu ($tipeMgr::RequestAsync()) $tipeMgr
        $sesi = $mgr.GetCurrentSession()
        if (-not $sesi) { return $null }
        $p = Tunggu ($sesi.TryGetMediaPropertiesAsync()) $tipeProp
        return @{ judul = $p.Title; artis = $p.Artist; main = ($sesi.GetPlaybackInfo().PlaybackStatus -eq 'Playing'); aplikasi = $sesi.SourceAppUserModelId }
    } catch { return $null }
}
function Kirim-Aksi($aksi) {
    $mgr = Tunggu ($tipeMgr::RequestAsync()) $tipeMgr
    $sesi = $mgr.GetCurrentSession(); if (-not $sesi) { return }
    if ($aksi -eq 'toggle') { [void](Tunggu ($sesi.TryTogglePlayPauseAsync()) ([bool])) }
    elseif ($aksi -eq 'next') { [void](Tunggu ($sesi.TrySkipNextAsync()) ([bool])) }
    elseif ($aksi -eq 'prev') { [void](Tunggu ($sesi.TrySkipPreviousAsync()) ([bool])) }
}
function Ambil-Sistem {
    $cpu = (Get-CimInstance Win32_Processor | Measure-Object LoadPercentage -Average).Average
    $os = Get-CimInstance Win32_OperatingSystem
    $disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
    $wifi = $null
    $teks = (netsh wlan show interfaces) -join "`n"
    if ($teks -match '(?m)^\s*State\s*:\s*connected' -and $teks -match '(?m)^\s*SSID\s*:\s*(.+?)\s*$') {
        $nama = $matches[1]   # disimpan dulu: pencarian sinyal di bawah menimpa $matches
        $sinyal = if ($teks -match 'Signal\s*:\s*(\d+)%') { [int]$matches[1] } else { $null }
        $wifi = @{ nama = $nama; sinyal = $sinyal }
    }
    return @{
        cpu = [int]$cpu
        ramTotal = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
        ramPakai = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 1)
        diskTotal = [math]::Round($disk.Size / 1GB)
        diskSisa = [math]::Round($disk.FreeSpace / 1GB)
        wifi = $wifi
        musik = Ambil-Musik
    }
}

$utf8 = New-Object Text.UTF8Encoding $false
$server = New-Object Net.HttpListener
$server.Prefixes.Add("http://localhost:$Port/")
try { $server.Start() } catch { exit 0 }   # sudah ada yang berjalan

while ($server.IsListening) {
    $ctx = $server.GetContext()
    try {
        $req = $ctx.Request; $res = $ctx.Response
        $asal = $req.Headers['Origin']
        if (-not ($asal -and ($asal -match '^https://[0-9a-f]+\.localhost$' -or $asal -eq $AsalTambahan))) { $res.StatusCode = 403; continue }
        $res.Headers.Add('Access-Control-Allow-Origin', $asal)
        $res.Headers.Add('Cache-Control', 'no-store')
        $jalur = $req.Url.AbsolutePath
        if ($jalur -eq '/info' -and $req.HttpMethod -eq 'GET') {
            $b = $utf8.GetBytes((ConvertTo-Json (Ambil-Sistem) -Depth 4 -Compress))
            $res.ContentType = 'application/json; charset=utf-8'
            $res.OutputStream.Write($b, 0, $b.Length)
        } elseif ($jalur -eq '/musik' -and $req.HttpMethod -eq 'POST') {
            $aksi = $req.QueryString['aksi']
            if ($aksi -notin 'toggle', 'next', 'prev') { $res.StatusCode = 400; continue }
            Kirim-Aksi $aksi
        } else { $res.StatusCode = 404 }
    } catch { try { $ctx.Response.StatusCode = 500 } catch {} }
    finally { try { $ctx.Response.Close() } catch {} }
}
