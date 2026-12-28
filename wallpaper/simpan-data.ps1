# Layanan penyimpanan Pixel Desktop. Lively menghapus penyimpanan browser tiap wallpaper dimuat ulang,
# jadi isi widget ditulis ke Documents\PixelDesktop\data.json lewat layanan lokal ini.
# Hanya menerima sambungan dari laptop ini (localhost) dan hanya dari halaman wallpaper Lively (*.localhost).
param([string]$Folder = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PixelDesktop'), [int]$Port = 47653, [string]$AsalTambahan = '')
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Force $Folder | Out-Null
$file = Join-Path $Folder 'data.json'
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
        if ($req.Url.AbsolutePath -ne '/data') { $res.StatusCode = 404; continue }
        if ($req.HttpMethod -eq 'GET') {
            $isi = if (Test-Path $file) { [IO.File]::ReadAllText($file, $utf8) } else { '{}' }
            $b = $utf8.GetBytes($isi)
            $res.ContentType = 'application/json; charset=utf-8'
            $res.OutputStream.Write($b, 0, $b.Length)
        } elseif ($req.HttpMethod -eq 'POST') {
            if ($req.ContentLength64 -gt 5MB) { $res.StatusCode = 413; continue }
            $isi = (New-Object IO.StreamReader($req.InputStream, $utf8)).ReadToEnd()
            # tolak isi rusak supaya data lama tidak tertimpa
            if (-not ($isi.StartsWith('{') -and $isi.EndsWith('}') -and $isi.Contains('"tasks"'))) { $res.StatusCode = 400; continue }
            if (Test-Path $file) {
                $cadangan = Join-Path $Folder ("cadangan-" + (Get-Date).DayOfWeek + '.json')   # 7 hari bergilir
                if (-not (Test-Path $cadangan) -or (Get-Item $cadangan).LastWriteTime.Date -ne (Get-Date).Date) {
                    Copy-Item $file $cadangan -Force; (Get-Item $cadangan).LastWriteTime = Get-Date
                }
            }
            [IO.File]::WriteAllText("$file.tmp", $isi, $utf8)
            Move-Item "$file.tmp" $file -Force
        } else { $res.StatusCode = 405 }
    } catch { try { $ctx.Response.StatusCode = 500 } catch {} }
    finally { try { $ctx.Response.Close() } catch {} }
}
