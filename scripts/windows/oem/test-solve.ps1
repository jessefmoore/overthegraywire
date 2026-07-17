# ---------------------------------------------------------------------------
# GrayWire — Windows track self-check (run INSIDE the guest as Administrator)
# Verifies every level's secret is planted and recoverable with the intended
# skill, and that it matches the deterministic answer key. Instructor CI.
#   powershell -ExecutionPolicy Bypass -File C:\OEM\test-solve.ps1 -Seed "..."
# ---------------------------------------------------------------------------
param(
    [string]$Seed = 'change-me-in-production',
    [int]$MaxLevel = 6
)
. (Join-Path $PSScriptRoot 'lib\passwords.ps1')
function Pw($i){ Get-GwPassword -Seed $Seed -Index $i }
$fails = 0
function Check($idx,$got){
    $want = Pw $idx
    if ($got -eq $want) { Write-Host ("  OK   graywire{0} secret recovered" -f $idx) -Foreground Green }
    else { Write-Host ("  FAIL graywire{0}: got [{1}] want [{2}]" -f $idx,$got,$want) -Foreground Red; $script:fails++ }
}

# L1: rogue admin Description
$d = (Get-LocalUser -Name 'n0ct0wl').Description
Check 2 ($d -replace '.*recovery-token:','')

# L2: service binPath
$p = (Get-CimInstance Win32_Service | Where-Object Name -eq 'GrayReconAgent').PathName
Check 3 (($p | Select-String 'auth-token=([0-9a-f]{32})').Matches.Groups[1].Value)

# L3: scheduled task args
$a = (Get-ScheduledTask -TaskName 'GrayUpdaterTask').Actions.Arguments
Check 4 (($a | Select-String 'beacon-key=([0-9a-f]{32})').Matches.Groups[1].Value)

# L4: registry Run key
$r = (Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run').GraySync
Check 5 (($r | Select-String 'startup-token=([0-9a-f]{32})').Matches.Groups[1].Value)

# L5: svc-backup Description
$sd = (Get-LocalUser -Name 'svc-backup').Description
Check 6 (($sd | Select-String 'pw=([0-9a-f]{32})').Matches.Groups[1].Value)

Write-Host ('-' * 55)
if ($fails -eq 0) { Write-Host 'ALL WINDOWS LEVELS OK' -Foreground Green }
else { Write-Host ("FAILURES: {0}" -f $fails) -Foreground Red }
exit $fails
