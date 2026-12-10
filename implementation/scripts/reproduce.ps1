$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Set-Location $Root
$Yosys = (Get-Command yosys.exe -ErrorAction Stop).Source
$Nextpnr = (Get-Command nextpnr-ice40.exe -ErrorAction Stop).Source
$Iverilog = (Get-Command iverilog.exe -ErrorAction Stop).Source
$Vvp = (Get-Command vvp.exe -ErrorAction Stop).Source
$RTL = @(Get-ChildItem "implementation/reproduction_sources/rtl" -Filter "*.v" | ForEach-Object { $_.FullName })
$Opt = @(
    (Join-Path $Root "implementation/reproduction_sources/optimized/lif_neuron_ce_satopt.v"),
    (Join-Path $Root "implementation/reproduction_sources/optimized/neurocore_shared_parallel_ref_opt.v"),
    (Join-Path $Root "implementation/reproduction_sources/optimized/stdp_shared_engine_bram_arithopt.v"),
    (Join-Path $Root "implementation/reproduction_sources/optimized/neurocore_shared_bram_fullopt.v"),
    (Join-Path $Root "implementation/reproduction_sources/optimized/neurocore_shared_bram_fullopt_tb.v")
)
$Summary = @("NeuroCore implementation reproduction", "Device: iCE40 HX8K CT256", "Clock constraint: 12 MHz", "")
foreach ($n in 8,16,32) {
    $Dir = "implementation/reproduced/n$n"
    $VvpFile = "$Dir/differential.vvp"
    $CompileOut = "$Dir/iverilog.out"
    $CompileErr = "$Dir/iverilog.err"
    $SimOut = "$Dir/simulation.out"
    $SimErr = "$Dir/simulation.err"
    $ArgsList = @("-g2012", "-Pneurocore_shared_bram_fullopt_tb.N=$n", "-s", "neurocore_shared_bram_fullopt_tb", "-o", $VvpFile) + $RTL + $Opt
    $P = Start-Process -FilePath $Iverilog -ArgumentList $ArgsList -WorkingDirectory $Root -Wait -PassThru -NoNewWindow -RedirectStandardOutput $CompileOut -RedirectStandardError $CompileErr
    if ($P.ExitCode -ne 0) { throw "Icarus compile failed at N=$n" }
    $P = Start-Process -FilePath $Vvp -ArgumentList @($VvpFile) -WorkingDirectory $Root -Wait -PassThru -NoNewWindow -RedirectStandardOutput $SimOut -RedirectStandardError $SimErr
    $Text = (Get-Content $SimOut -Raw) + (Get-Content $SimErr -Raw)
    if ($P.ExitCode -ne 0 -or !$Text.Contains("TOTAL ERRORS: 0") -or !$Text.Contains("FULL NETWORK EQUIVALENCE: PASS")) { throw "Differential simulation failed at N=$n" }
    $Summary += "N=$n differential simulation: PASS (32 logical steps, zero errors)"
    Write-Host "N=$n differential simulation: PASS"
}
foreach ($n in 8,16) {
    $Dir = "implementation/reproduced/n$n"
    $YosysOut = "$Dir/yosys.out"
    $YosysErr = "$Dir/yosys.err"
    $P = Start-Process -FilePath $Yosys -ArgumentList @("-s", "implementation/scripts/n$n.ys") -WorkingDirectory $Root -Wait -PassThru -NoNewWindow -RedirectStandardOutput $YosysOut -RedirectStandardError $YosysErr
    if ($P.ExitCode -ne 0) { throw "Yosys synthesis failed at N=$n" }
    $NpOut = "$Dir/nextpnr.out"
    $NpErr = "$Dir/nextpnr.err"
    $P = Start-Process -FilePath $Nextpnr -ArgumentList @("--hx8k", "--package", "ct256", "--json", "$Dir/synth.json", "--asc", "$Dir/routed.asc", "--pcf-allow-unconstrained", "--freq", "12") -WorkingDirectory $Root -Wait -PassThru -NoNewWindow -RedirectStandardOutput $NpOut -RedirectStandardError $NpErr
    $Text = (Get-Content $NpOut -Raw) + (Get-Content $NpErr -Raw)
    $Freq = [regex]::Matches($Text, "Max frequency for clock [^\r\n]+: ([0-9.]+) MHz \(PASS at 12\.00 MHz\)")
    if ($P.ExitCode -ne 0 -or $Freq.Count -eq 0 -or $Text.Contains("ERROR:")) { throw "nextpnr implementation failed at N=$n" }
    $FinalFreq = $Freq[$Freq.Count - 1].Groups[1].Value
    $LcMatch = [regex]::Match($Text, "ICESTORM_LC:\s+([0-9,]+)/\s*([0-9,]+)")
    $LcText = if ($LcMatch.Success) { "$($LcMatch.Groups[1].Value)/$($LcMatch.Groups[2].Value)" } else { "see nextpnr log" }
    $Summary += "N=$n synthesis: PASS; nextpnr: PASS; LC=$LcText; final reported Fmax=$FinalFreq MHz"
    Write-Host "N=$n nextpnr: PASS; LC=$LcText; final Fmax=$FinalFreq MHz"
}
$Summary | Set-Content implementation/reproduced/RUN_SUMMARY.txt
Write-Host "IMPLEMENTATION REPRODUCTION COMPLETE"
