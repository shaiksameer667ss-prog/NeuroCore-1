$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$Yosys = (Get-Command yosys.exe -ErrorAction Stop).Source
$Cases = @(
    @{Name="stdp_synapse_default"; Cells=162},
    @{Name="stdp_synapse_init2867"; Cells=162},
    @{Name="lif_rounding"; Cells=83},
    @{Name="lif_saturation"; Cells=83},
    @{Name="bram_stdp_rounding"; Cells=704}
)
$Summary = @("NeuroCore formal proof reproduction","Yosys: $(& $Yosys -V)","")
foreach ($Case in $Cases) {
    $Script = "formal/scripts/$($Case.Name).ys"
    $Out = "formal/results/reproduced/$($Case.Name).out"
    $Err = "formal/results/reproduced/$($Case.Name).err"
    $P = Start-Process -FilePath $Yosys -ArgumentList @("-s",$Script) -WorkingDirectory $Root -Wait -PassThru -NoNewWindow -RedirectStandardOutput $Out -RedirectStandardError $Err
    $Text = (Get-Content $Out -Raw) + (Get-Content $Err -Raw)
    $Expected = "Of those cells $($Case.Cells) are proven and 0 are unproven."
    if ($P.ExitCode -ne 0 -or !$Text.Contains("Equivalence successfully proven!") -or !$Text.Contains($Expected)) {
        $Summary += "$($Case.Name): FAIL (exit $($P.ExitCode))"
        $Summary | Set-Content formal/results/reproduced/RUN_SUMMARY.txt
        throw "Formal proof failed: $($Case.Name)"
    }
    $Summary += "$($Case.Name): PASS ($($Case.Cells) proven, 0 unproven)"
    Write-Host "$($Case.Name): PASS"
}
$Summary | Set-Content formal/results/reproduced/RUN_SUMMARY.txt
Write-Host "ALL FIVE FORMAL PROOFS PASSED"
