<#
  Compile-check the mod's redscript in a sandbox VM, never on the host. Two runs: with Mod Settings' scripts and without.
  Works in its own folder in the VM (~/clt), so it does not disturb other users of the VM. The VM must be running.

    & ./scripts/sandbox_compile.ps1 -VmAddress <ip> -KeyPath <ssh key> -Bundle <final.redscripts> -ModSettings <folder>

  Exit codes: 0 no error or warning in either run, 1 the compiler reported some, 2 set-up problem.
  Keep this file ASCII-only.
#>
param(
  [Parameter(Mandatory)] [string]$VmAddress,
  [Parameter(Mandatory)] [string]$KeyPath,
  [Parameter(Mandatory)] [string]$Bundle,       # a copy of the game's unmodded r6/cache/final.redscripts
  [Parameter(Mandatory)] [string]$ModSettings,  # a copy of Mod Settings' .reds files
  [string]$Scripts = (Join-Path $PSScriptRoot '../mod/r6/scripts/CraftLowerTiers'),
  [string]$User    = 'ubuntu',
  [string]$CliPath = '~/redscript-0532/target/release/redscript-cli'  # 0.5.32: the version the install runs
)
function Fail([string]$m) { Write-Host "sandbox_compile: $m" -ForegroundColor Red; exit 2 }
foreach ($p in $KeyPath, $Bundle, $ModSettings, $Scripts) { if (-not (Test-Path -LiteralPath $p)) { Fail "not found: $p" } }
$o = '-i', $KeyPath, '-o', 'StrictHostKeyChecking=no', '-o', 'UserKnownHostsFile=NUL', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=5', '-o', 'LogLevel=ERROR'
$t = "$User@$VmAddress"
ssh @o $t 'rm -rf ~/clt/run && mkdir -p ~/clt/run'; if ($LASTEXITCODE) { Fail 'the VM does not answer' }
scp @o -q $Bundle "${t}:clt/run/final.redscripts"; if ($LASTEXITCODE) { Fail 'cannot copy the bundle' }
scp @o -q -r $Scripts "${t}:clt/run/mod"; if ($LASTEXITCODE) { Fail 'cannot copy the mod' }
scp @o -q -r $ModSettings "${t}:clt/run/settings"; if ($LASTEXITCODE) { Fail 'cannot copy Mod Settings' }
# 0.5.32 exits 0 even when it reports errors, so the log decides; a run must also have written its output.
$job = @"
cd ~/clt/run; bad=0
check() {
  name=`$1; shift
  $CliPath compile "`$@" -b final.redscripts -o `$name.redscripts > `$name.log 2>&1
  # lint's own exit code is not trusted either: its log joins the compile log
  $CliPath lint "`$@" -b final.redscripts >> `$name.log 2>&1
  n=`$(grep -cE '^ *(ERROR|WARN)|error\[|warning\[' `$name.log)
  [ -s `$name.redscripts ] || n=`$((n+1))
  echo "== `$name: `$n problem(s), `$(ls mod/*.reds | wc -l) mod files"; cat `$name.log
  [ `$n -eq 0 ] || bad=1
}
check with-mod-settings -s mod -s settings
check without-mod-settings -s mod
exit `$bad
# the pipe ends this line with CRLF
"@ -replace "`r", ''
$job | ssh @o $t 'bash -s'
exit ([int]($LASTEXITCODE -ne 0))
