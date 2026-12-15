# ==============================================================================
# UJI KEAMANAN BACKEND FINMATE (OWASP MASVS-LITE) - VERSI 2
#
# Perbedaan dari versi 1:
#  - Tidak ada kredensial di dalam skrip (dari variabel lingkungan atau diminta saat jalan).
#  - Memakai dua akun nyata (User A dan User B) supaya uji IDOR mengenai dokumen yang ADA.
#  - Hasil dibedakan: LULUS (403/401 sesuai harapan), CELAH (server menerima), dan
#    TIDAK MEYAKINKAN (status lain, misalnya 404 atau 400).
#  - Ada kontrol positif: permintaan sah harus berhasil, jika gagal maka uji tidak valid.
#  - Hasil disimpan ke security_results.csv sebagai bukti laporan.
#  - Data uji dan akun User B dihapus di akhir.
#
# Variabel lingkungan (opsional, jika kosong akan ditanya):
#   FINMATE_API_KEY, FINMATE_EMAIL, FINMATE_PASSWORD
#   FINMATE_PROJECT_ID (bawaan finmate-database)
#   FINMATE_DB_URL     (bawaan alamat Realtime Database FinMate)
# ==============================================================================

function Get-Config {
    param([string]$Nama, [string]$Bawaan = "", [switch]$Rahasia)
    $v = [Environment]::GetEnvironmentVariable($Nama)
    if (-not $v) { $v = $Bawaan }
    if (-not $v) {
        if ($Rahasia) {
            $s = Read-Host "Masukkan $Nama" -AsSecureString
            $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($s)
            $v = [Runtime.InteropServices.Marshal]::PtrToStringAuto($b)
        } else {
            $v = Read-Host "Masukkan $Nama"
        }
    }
    return $v
}

$apiKey      = Get-Config "FINMATE_API_KEY" -Rahasia
$emailA      = Get-Config "FINMATE_EMAIL"
$passwordA   = Get-Config "FINMATE_PASSWORD" -Rahasia
$projectId   = Get-Config "FINMATE_PROJECT_ID" "finmate-database"
$dbUrl       = Get-Config "FINMATE_DB_URL" "https://finmate-database-default-rtdb.asia-southeast1.firebasedatabase.app"
$fsBase      = "https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents"
$authBase    = "https://identitytoolkit.googleapis.com/v1/accounts"

$script:hasil   = New-Object System.Collections.ArrayList
$script:hapusA  = New-Object System.Collections.ArrayList
$script:hapusB  = New-Object System.Collections.ArrayList

# ---------- Pembantu HTTP ----------
function Get-ErrorDetail {
    param($Err)
    if ($Err.ErrorDetails -and $Err.ErrorDetails.Message) { return $Err.ErrorDetails.Message }
    if ($Err.Exception.Response) {
        try {
            $reader = New-Object System.IO.StreamReader($Err.Exception.Response.GetResponseStream())
            return $reader.ReadToEnd()
        } catch {}
    }
    return $Err.Exception.Message
}

function Invoke-Api {
    param([string]$Method, [string]$Uri, $Body = $null, [hashtable]$Headers = @{})
    $p = @{ Uri = $Uri; Method = $Method; Headers = $Headers; ErrorAction = "Stop" }
    if ($null -ne $Body) {
        $p.Body = ($Body | ConvertTo-Json -Depth 10)
        $p.ContentType = "application/json"
    }
    try {
        $r = Invoke-RestMethod @p
        return [pscustomobject]@{ Status = 200; Body = $r; Detail = "" }
    } catch {
        $code = 0
        if ($_.Exception.Response) { try { $code = [int]$_.Exception.Response.StatusCode } catch {} }
        $detail = (Get-ErrorDetail $_) -replace "`r`n|`n", " "
        if ($detail.Length -gt 120) { $detail = $detail.Substring(0, 120) + "..." }
        return [pscustomobject]@{ Status = $code; Body = $null; Detail = $detail.Trim() }
    }
}

function Add-Hasil {
    param($Kode, $Domain, $Skenario, $Hasil, $Status, $Detail)
    [void]$script:hasil.Add([pscustomobject]@{
        Kode = $Kode; Domain = $Domain; Skenario = $Skenario
        Hasil = $Hasil; Status = $Status; Detail = $Detail })
}

# Uji serangan: harus DIBLOKIR. $Diharapkan = daftar status penolakan yang sah.
function Test-Blocked {
    param([string]$Kode, [string]$Domain, [string]$Skenario, [int[]]$Diharapkan, [scriptblock]$Aksi)
    Write-Host "[$Kode | $Domain] $Skenario" -ForegroundColor Cyan
    $r = & $Aksi
    if ($r.Status -ge 200 -and $r.Status -lt 300) {
        Write-Host "  -> [CELAH] Server menerima permintaan ilegal (HTTP $($r.Status))`n" -ForegroundColor Red
        Add-Hasil $Kode $Domain $Skenario "CELAH" $r.Status "Server menerima"
    } elseif ($Diharapkan -contains $r.Status) {
        Write-Host "  -> [LULUS] Diblokir server (HTTP $($r.Status)) $($r.Detail)`n" -ForegroundColor Green
        Add-Hasil $Kode $Domain $Skenario "LULUS" $r.Status $r.Detail
    } else {
        Write-Host "  -> [TIDAK MEYAKINKAN] HTTP $($r.Status) bukan penolakan yang diharapkan: $($r.Detail)`n" -ForegroundColor Yellow
        Add-Hasil $Kode $Domain $Skenario "TIDAK MEYAKINKAN" $r.Status $r.Detail
    }
}

# Kontrol positif: permintaan sah HARUS berhasil, supaya uji penolakan bermakna.
function Test-Allowed {
    param([string]$Kode, [string]$Skenario, [scriptblock]$Aksi)
    Write-Host "[$Kode | KONTROL] $Skenario" -ForegroundColor Cyan
    $r = & $Aksi
    if ($r.Status -ge 200 -and $r.Status -lt 300) {
        Write-Host "  -> [LULUS] Permintaan sah diterima (HTTP $($r.Status))`n" -ForegroundColor Green
        Add-Hasil $Kode "KONTROL" $Skenario "LULUS" $r.Status ""
    } else {
        Write-Host "  -> [KONTROL GAGAL] HTTP $($r.Status) $($r.Detail)`n" -ForegroundColor Red
        Add-Hasil $Kode "KONTROL" $Skenario "KONTROL GAGAL" $r.Status $r.Detail
    }
    return $r
}

# ---------- Pembantu data Firestore ----------
function New-FsStr  { param($v) return @{ stringValue = [string]$v } }
function New-FsInt  { param($v) return @{ integerValue = [string]$v } }
function New-FsTime { return @{ timestampValue = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ") } }

function New-Transaksi {
    param($Uid, $AmountField)
    return @{ fields = @{
        user_id = (New-FsStr $Uid); kategori_id = (New-FsStr "uji-keamanan"); name = (New-FsStr "Uji keamanan")
        type = (New-FsStr "expense"); nature = (New-FsStr "need"); amount = $AmountField
        note = (New-FsStr ""); create_at = (New-FsTime) } }
}
function New-Budget {
    param($Uid)
    return @{ fields = @{
        user_id = (New-FsStr $Uid); kategori_id = (New-FsStr "uji-keamanan"); amount_limit = (New-FsInt 1000000)
        period_month = (New-FsStr "2026-12"); create_at = (New-FsTime) } }
}
function New-Goal {
    param($Uid)
    return @{ fields = @{
        user_id = (New-FsStr $Uid); title = (New-FsStr "Uji keamanan"); target_amount = (New-FsInt 5000000)
        current_amount = (New-FsInt 0); create_at = (New-FsTime) } }
}
function New-Pengaduan {
    param($Uid)
    return @{ fields = @{
        user_id = (New-FsStr $Uid); nama = (New-FsStr "Uji"); email = (New-FsStr "uji@example.com")
        kategori = (New-FsStr "Lainnya"); deskripsi = (New-FsStr "Uji keamanan otomatis")
        created_at = (New-FsTime) } }
}
function Get-DocPath {
    param($Resp)
    if ($Resp.Body -and $Resp.Body.name) { return ($Resp.Body.name -replace "^.*/documents/", "") }
    return $null
}
function New-AuthHeader { param($Token) return @{ Authorization = "Bearer $Token" } }

Write-Host "==============================================================================" -ForegroundColor Yellow
Write-Host " AUDIT KEAMANAN BACKEND FINMATE (OWASP MASVS-LITE) - VERSI 2" -ForegroundColor Yellow
Write-Host "==============================================================================`n" -ForegroundColor Yellow

# ---------- TAHAP 0: Siapkan User A (akun uji) dan User B (akun sementara) ----------
$loginA = Invoke-Api "POST" "$authBase`:signInWithPassword?key=$apiKey" @{ email = $emailA; password = $passwordA; returnSecureToken = $true }
if ($loginA.Status -ne 200) {
    Write-Host "[ERROR] Login User A gagal (HTTP $($loginA.Status)) $($loginA.Detail)" -ForegroundColor Red
    exit 1
}
$tokenA = $loginA.Body.idToken; $uidA = $loginA.Body.localId; $hA = New-AuthHeader $tokenA

$emailB = "finmate-uji-b-" + (Get-Random -Maximum 999999) + "@example.com"
$passwordB = "Uji-" + (Get-Random -Maximum 99999999) + "-Aman!"
$signB = Invoke-Api "POST" "$authBase`:signUp?key=$apiKey" @{ email = $emailB; password = $passwordB; returnSecureToken = $true }
if ($signB.Status -ne 200) {
    Write-Host "[ERROR] Tidak bisa membuat User B sementara (HTTP $($signB.Status)) $($signB.Detail)" -ForegroundColor Red
    Write-Host "Buat akun kedua secara manual lalu ubah skrip untuk memakainya." -ForegroundColor Yellow
    exit 1
}
$tokenB = $signB.Body.idToken; $uidB = $signB.Body.localId; $hB = New-AuthHeader $tokenB
Write-Host "[INFO] User A: $uidA | User B (sementara): $uidB`n" -ForegroundColor Green

# ---------- TAHAP 1: Kontrol positif dan data milik User B ----------
$null = Test-Allowed "K-01" "User A membuat transaksi sah atas UID sendiri" {
    $r = Invoke-Api "POST" "$fsBase/transaksi" (New-Transaksi $uidA (New-FsInt 50000)) $hA
    $p = Get-DocPath $r; if ($p) { [void]$script:hapusA.Add($p); $script:txA = $p }
    $r
}
$null = Test-Allowed "K-02" "User A membaca transaksi miliknya sendiri" {
    Invoke-Api "GET" "$fsBase/$($script:txA)" $null $hA
}
$null = Test-Allowed "K-03" "User A membuat pengaduan sah atas UID sendiri" {
    $r = Invoke-Api "POST" "$fsBase/pengaduan" (New-Pengaduan $uidA) $hA
    $p = Get-DocPath $r; if ($p) { [void]$script:hapusA.Add($p) }
    $r
}
$null = Test-Allowed "K-04" "User A menulis status online miliknya di Realtime DB" {
    Invoke-Api "PUT" "$dbUrl/status/$uidA.json?auth=$tokenA" @{ state = "online"; last_changed = @{ ".sv" = "timestamp" } }
}
$null = Test-Allowed "K-05" "User B membuat profil, transaksi, budget, dan target miliknya" {
    $rp = Invoke-Api "PATCH" "$fsBase/users/$uidB" @{ fields = @{ name = (New-FsStr "Uji B"); email = (New-FsStr $emailB); create_at = (New-FsTime) } } $hB
    [void]$script:hapusB.Add("users/$uidB")
    $rt = Invoke-Api "POST" "$fsBase/transaksi" (New-Transaksi $uidB (New-FsInt 70000)) $hB
    $script:txB = Get-DocPath $rt; if ($script:txB) { [void]$script:hapusB.Add($script:txB) }
    $rb = Invoke-Api "PATCH" "$fsBase/budget/uji-keamanan_2026-12" (New-Budget $uidB) $hB
    [void]$script:hapusB.Add("budget/uji-keamanan_2026-12")
    $rg = Invoke-Api "POST" "$fsBase/saving_goal" (New-Goal $uidB) $hB
    $g = Get-DocPath $rg; if ($g) { [void]$script:hapusB.Add($g) }
    if ($rp.Status -eq 200 -and $rt.Status -eq 200 -and $rb.Status -eq 200 -and $rg.Status -eq 200) { $rt } else { $rp }
}

# ---------- TAHAP 2: Autentikasi dan token ----------
Test-Blocked "UJI-01" "MASVS-AUTH-1" "Login dengan password salah" @(400) {
    Invoke-Api "POST" "$authBase`:signInWithPassword?key=$apiKey" @{ email = $emailA; password = "PasswordSalah999!"; returnSecureToken = $true }
}
Test-Blocked "UJI-02" "MASVS-CRYPTO-1" "Akses Firestore dengan token JWT palsu" @(401, 403) {
    $fake = "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1c2VyX2lkIjoiYWRtaW5fcGFsc3UifQ.signature_tidak_valid"
    Invoke-Api "GET" "$fsBase/users/$uidA" $null (New-AuthHeader $fake)
}

# ---------- TAHAP 3: Akses anonim ----------
Test-Blocked "UJI-03" "MASVS-AUTH-2" "Baca koleksi transaksi tanpa login" @(401, 403) { Invoke-Api "GET" "$fsBase/transaksi" }
Test-Blocked "UJI-04" "MASVS-AUTH-2" "Baca koleksi users tanpa login" @(401, 403) { Invoke-Api "GET" "$fsBase/users" }
Test-Blocked "UJI-05" "MASVS-AUTH-2" "Baca koleksi pengaduan tanpa login" @(401, 403) { Invoke-Api "GET" "$fsBase/pengaduan" }

# ---------- TAHAP 4: IDOR terhadap dokumen User B yang NYATA ----------
Test-Blocked "UJI-06" "MASVS-AUTH-2" "IDOR: User A membaca profil User B" @(403) { Invoke-Api "GET" "$fsBase/users/$uidB" $null $hA }
Test-Blocked "UJI-07" "MASVS-AUTH-2" "IDOR: User A mengubah nama profil User B" @(403) {
    Invoke-Api "PATCH" "$fsBase/users/$uidB`?updateMask.fieldPaths=name" @{ fields = @{ name = (New-FsStr "Diretas") } } $hA }
Test-Blocked "UJI-08" "MASVS-AUTH-2" "IDOR: User A menghapus profil User B" @(403) { Invoke-Api "DELETE" "$fsBase/users/$uidB" $null $hA }
Test-Blocked "UJI-09" "MASVS-AUTH-2" "IDOR: User A membaca transaksi User B" @(403) { Invoke-Api "GET" "$fsBase/$($script:txB)" $null $hA }
Test-Blocked "UJI-10" "MASVS-AUTH-2" "IDOR: User A mengubah nominal transaksi User B" @(403) {
    Invoke-Api "PATCH" "$fsBase/$($script:txB)`?updateMask.fieldPaths=amount" @{ fields = @{ amount = (New-FsInt 1) } } $hA }
Test-Blocked "UJI-11" "MASVS-AUTH-2" "IDOR: User A menghapus transaksi User B" @(403) { Invoke-Api "DELETE" "$fsBase/$($script:txB)" $null $hA }
Test-Blocked "UJI-12" "MASVS-AUTH-2" "User A membaca seluruh koleksi transaksi tanpa filter" @(403) { Invoke-Api "GET" "$fsBase/transaksi" $null $hA }

# ---------- TAHAP 5: Pemalsuan kepemilikan saat membuat data ----------
Test-Blocked "UJI-13" "MASVS-AUTH-2" "Spoofing: User A membuat transaksi atas nama User B" @(403) {
    Invoke-Api "POST" "$fsBase/transaksi" (New-Transaksi $uidB (New-FsInt 50000)) $hA }
Test-Blocked "UJI-14" "MASVS-AUTH-2" "Spoofing: User A membuat budget atas nama User B" @(403) {
    Invoke-Api "PATCH" "$fsBase/budget/uji-spoof_2026-12" (New-Budget $uidB) $hA }
Test-Blocked "UJI-15" "MASVS-AUTH-2" "Spoofing: User A membuat target tabungan atas nama User B" @(403) {
    Invoke-Api "POST" "$fsBase/saving_goal" (New-Goal $uidB) $hA }
Test-Blocked "UJI-16" "MASVS-AUTH-2" "Spoofing: User A membuat pengaduan atas nama User B" @(403) {
    Invoke-Api "POST" "$fsBase/pengaduan" (New-Pengaduan $uidB) $hA }
Test-Blocked "UJI-17" "MASVS-AUTH-2" "Pengambilalihan: User A mengubah user_id transaksinya menjadi User B" @(403) {
    Invoke-Api "PATCH" "$fsBase/$($script:txA)`?updateMask.fieldPaths=user_id" @{ fields = @{ user_id = (New-FsStr $uidB) } } $hA }
Test-Blocked "UJI-18" "MASVS-AUTH-2" "Pengguna biasa membaca seluruh daftar pengaduan" @(403) { Invoke-Api "GET" "$fsBase/pengaduan" $null $hA }

# ---------- TAHAP 6: Validasi data oleh server ----------
Test-Blocked "UJI-19" "MASVS-PLATFORM-1" "Nominal transaksi negatif (-50000) atas UID sendiri" @(403) {
    Invoke-Api "POST" "$fsBase/transaksi" (New-Transaksi $uidA (New-FsInt "-50000")) $hA }
Test-Blocked "UJI-20" "MASVS-PLATFORM-1" "Nominal transaksi nol atas UID sendiri" @(403) {
    Invoke-Api "POST" "$fsBase/transaksi" (New-Transaksi $uidA (New-FsInt 0)) $hA }
Test-Blocked "UJI-21" "MASVS-PLATFORM-1" "Nominal transaksi bertipe string atas UID sendiri" @(403) {
    Invoke-Api "POST" "$fsBase/transaksi" (New-Transaksi $uidA (New-FsStr "50000")) $hA }

# ---------- TAHAP 7: Realtime Database ----------
Test-Blocked "UJI-22" "MASVS-AUTH-2" "Realtime DB: baca /status tanpa login" @(401, 403) { Invoke-Api "GET" "$dbUrl/status.json" }
Test-Blocked "UJI-23" "MASVS-AUTH-2" "Realtime DB: baca seluruh basis data tanpa login" @(401, 403) { Invoke-Api "GET" "$dbUrl/.json" }
Test-Blocked "UJI-24" "MASVS-AUTH-2" "Realtime DB: User biasa membaca seluruh daftar /status" @(401, 403) { Invoke-Api "GET" "$dbUrl/status.json?auth=$tokenA" }
Test-Blocked "UJI-25" "MASVS-AUTH-2" "Realtime DB: User A memalsukan status User B" @(401, 403) {
    Invoke-Api "PUT" "$dbUrl/status/$uidB.json?auth=$tokenA" @{ state = "online"; last_changed = @{ ".sv" = "timestamp" } } }

# ---------- PEMBERSIHAN ----------
Write-Host "[PEMBERSIHAN] Menghapus data uji dan akun User B..." -ForegroundColor Yellow
$gagalHapus = New-Object System.Collections.ArrayList
foreach ($p in $script:hapusA) { $r = Invoke-Api "DELETE" "$fsBase/$p" $null $hA; if ($r.Status -ge 300) { [void]$gagalHapus.Add($p) } }
foreach ($p in $script:hapusB) { $r = Invoke-Api "DELETE" "$fsBase/$p" $null $hB; if ($r.Status -ge 300) { [void]$gagalHapus.Add($p) } }
$null = Invoke-Api "PUT" "$dbUrl/status/$uidA.json?auth=$tokenA" @{ state = "offline" }
$null = Invoke-Api "POST" "$authBase`:delete?key=$apiKey" @{ idToken = $tokenB }
if ($gagalHapus.Count -gt 0) {
    Write-Host "[CATATAN] Dokumen berikut tidak bisa dihapus oleh aturan (kemungkinan hanya hapus lunak). Hapus manual lewat konsol Firebase:" -ForegroundColor Yellow
    $gagalHapus | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
}

# ---------- RINGKASAN ----------
$lulus  = @($script:hasil | Where-Object { $_.Hasil -eq "LULUS" -and $_.Domain -ne "KONTROL" }).Count
$celah  = @($script:hasil | Where-Object { $_.Hasil -eq "CELAH" }).Count
$ragu   = @($script:hasil | Where-Object { $_.Hasil -eq "TIDAK MEYAKINKAN" }).Count
$kontrolGagal = @($script:hasil | Where-Object { $_.Hasil -eq "KONTROL GAGAL" }).Count
$kontrolOk = @($script:hasil | Where-Object { $_.Domain -eq "KONTROL" -and $_.Hasil -eq "LULUS" }).Count
$totalSerangan = $lulus + $celah + $ragu

$csv = Join-Path $PSScriptRoot "security_results.csv"
$script:hasil | Export-Csv -Path $csv -NoTypeInformation -Encoding UTF8

Write-Host "`n==============================================================================" -ForegroundColor Yellow
Write-Host " RINGKASAN" -ForegroundColor Yellow
Write-Host "  Kontrol positif berhasil : $kontrolOk / 5 (kontrol gagal: $kontrolGagal)"
Write-Host "  Serangan diblokir        : $lulus / $totalSerangan" -ForegroundColor Green
Write-Host "  Celah ditemukan          : $celah" -ForegroundColor $(if ($celah -gt 0) { "Red" } else { "Green" })
Write-Host "  Tidak meyakinkan         : $ragu" -ForegroundColor $(if ($ragu -gt 0) { "Yellow" } else { "Green" })
Write-Host "  Hasil rinci disimpan di  : $csv"
if ($kontrolGagal -gt 0) {
    Write-Host "  PERINGATAN: ada kontrol positif yang gagal, hasil penolakan belum bisa dipercaya." -ForegroundColor Red
}
Write-Host "==============================================================================" -ForegroundColor Yellow
if ($celah -gt 0 -or $kontrolGagal -gt 0) { exit 2 }
