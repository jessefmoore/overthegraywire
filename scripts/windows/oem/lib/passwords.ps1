# ---------------------------------------------------------------------------
# GrayWire — deterministic password library (Windows track)
# Mirrors the Linux track's scheme so the game is reproducible from a SEED.
#   Level 0 is the well-known entry point:  user graywire0 / password graywire0
#   Level N password = sha256( SEED :: "graywire" :: N )  -> first 32 hex chars
# ---------------------------------------------------------------------------

function Get-GwPassword {
    param(
        [Parameter(Mandatory=$true)][string]$Seed,
        [Parameter(Mandatory=$true)][int]$Index
    )
    if ($Index -eq 0) { return 'graywire0' }
    $sha  = [System.Security.Cryptography.SHA256]::Create()
    $bytes = [System.Text.Encoding]::UTF8.GetBytes("$Seed::graywire::$Index")
    $hash = $sha.ComputeHash($bytes)
    ($hash | ForEach-Object { $_.ToString('x2') }) -join '' | ForEach-Object { $_.Substring(0,32) }
}
