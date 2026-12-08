param(
    [string]$ProjectRoot = "C:\Users\Shahid\NeuroCore-1"
)

$ErrorActionPreference = "Stop"
Set-Location $ProjectRoot

$envScript = "C:\tools\oss-cad-suite\environment.ps1"
if (Test-Path $envScript) {
    . $envScript
}

$yosys = (Get-Command yosys.exe -ErrorAction Stop).Source
$nextpnr = (Get-Command nextpnr-ice40.exe -ErrorAction Stop).Source

New-Item -ItemType Directory -Force ".\build\repro_abc9" | Out-Null
New-Item -ItemType Directory -Force ".\reports\repro_abc9" | Out-Null

$ysLines = @(
    "read_verilog -sv rtl/lif_neuron_ce.v rtl/stdp_shared_engine.v rtl/neurocore_8_shared.v rtl/neurocore_8_shared_top.v",
    "hierarchy -check -top neurocore_8_shared_top",
    "synth_ice40 -device hx -top neurocore_8_shared_top -json build/repro_abc9/neurocore_8_shared_top.json",
    "check",
    "stat"
)

$ysFile = Join-Path $ProjectRoot "build\repro_abc9\design.ys"
Set-Content $ysFile $ysLines -Encoding ASCII

$yp = Start-Process `
    -FilePath $yosys `
    -ArgumentList @("-s", $ysFile) `
    -WorkingDirectory $ProjectRoot `
    -Wait -PassThru -NoNewWindow `
    -RedirectStandardOutput ".\reports\repro_abc9\yosys_stdout.txt" `
    -RedirectStandardError ".\reports\repro_abc9\yosys_stderr.txt"

if ($yp.ExitCode -ne 0) {
    throw "Yosys failed with exit code $($yp.ExitCode). Inspect reports\repro_abc9."
}

$json = Join-Path $ProjectRoot "build\repro_abc9\neurocore_8_shared_top.json"
$asc = Join-Path $ProjectRoot "build\repro_abc9\neurocore_8_shared_top.asc"

$np = Start-Process `
    -FilePath $nextpnr `
    -ArgumentList @(
        "--hx8k",
        "--package", "ct256",
        "--json", $json,
        "--asc", $asc,
        "--pcf-allow-unconstrained",
        "--freq", "12"
    ) `
    -WorkingDirectory $ProjectRoot `
    -Wait -PassThru -NoNewWindow `
    -RedirectStandardOutput ".\reports\repro_abc9\nextpnr_stdout.txt" `
    -RedirectStandardError ".\reports\repro_abc9\nextpnr_stderr.txt"

if ($np.ExitCode -ne 0) {
    throw "nextpnr failed with exit code $($np.ExitCode). Inspect reports\repro_abc9."
}

Write-Host "ABC9 synthesis and nextpnr placement/routing completed."
Write-Host "JSON: $json"
Write-Host "ASC:  $asc"
