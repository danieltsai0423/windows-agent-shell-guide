#requires -Version 5.1
<#
.SYNOPSIS
    Tests what really happens to text when this PowerShell talks to a native program.
.DESCRIPTION
    Sends known values to a child process (receiver.ps1) and compares what came back.
    Works on Windows PowerShell 5.1 and PowerShell 7+. Changes nothing on the system.
    Exit codes: 0 = all checks passed, 1 = at least one check failed, 2 = could not run.

    This file is ASCII-only on purpose, so every PowerShell version reads it the same way.
.EXAMPLE
    pwsh -NoProfile -File .\check-shell.ps1
#>
[CmdletBinding()]
param()

if ($env:OS -ne 'Windows_NT') {
    Write-Output 'This check only runs on Windows.'
    exit 2
}

$utf8 = New-Object System.Text.UTF8Encoding $false
$childExe = Join-Path ([Environment]::SystemDirectory) 'WindowsPowerShell\v1.0\powershell.exe'
$childScript = Join-Path $PSScriptRoot 'receiver.ps1'

# Bypass applies to the child process only. Without it, a default Windows client refuses to run receiver.ps1.
$childArgs = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', $childScript)

# Four Chinese characters (Traditional Chinese), written as code points to keep this file ASCII.
$chinese = -join [char[]](0x7E41, 0x9AD4, 0x4E2D, 0x6587)
$json = '{"name": "two words"}'

function ConvertFrom-Report([object[]]$Lines) {
    foreach ($line in $Lines) {
        if ($line -like 'b64:*') {
            $utf8.GetString([Convert]::FromBase64String($line.Substring(4)))
        }
    }
}

function New-Check([string]$Name, [bool]$Passed, [string]$Fix) {
    [pscustomobject]@{ Name = $Name; Passed = $Passed; Fix = $Fix }
}

# The marker proves the child really ran, so a broken child is never reported as a shell problem.
$hello = @(ConvertFrom-Report (& $childExe @childArgs args marker))
if ($LASTEXITCODE -ne 0 -or $hello[0] -cne 'marker') {
    Write-Output 'Could not start the child process. Check the messages above and your execution policy.'
    exit 2
}

$results = @()

$text = @(ConvertFrom-Report ($chinese | & $childExe @childArgs stdin))
$received = ([string]$text[0]).TrimStart([char]0xFEFF).TrimEnd("`r", "`n")
$results += New-Check 'send Chinese through a pipeline' ($received -ceq $chinese) `
    'Set $OutputEncoding to UTF-8 in this session.'

$text = @(& $childExe @childArgs stdout)
$results += New-Check 'read Chinese output (UTF-8)' (([string]$text[0]) -ceq $chinese) `
    'Set [Console]::OutputEncoding to UTF-8 in this session.'

$text = @(ConvertFrom-Report (& $childExe @childArgs args $chinese))
$results += New-Check 'pass Chinese as an argument' ($text.Count -eq 1 -and $text[0] -ceq $chinese) `
    'Pass the text in a UTF-8 file.'

$text = @(ConvertFrom-Report (& $childExe @childArgs args $json))
$results += New-Check 'pass double quotes in an argument' ($text.Count -eq 1 -and $text[0] -ceq $json) `
    'Use PowerShell 7.3+, or pass the text in a file.'

$text = @(ConvertFrom-Report (& $childExe @childArgs args '' end))
$results += New-Check 'pass an empty argument' ($text.Count -eq 2 -and $text[0] -ceq '' -and $text[1] -ceq 'end') `
    'Use PowerShell 7.3+, or avoid empty arguments.'

Write-Output ('PowerShell {0} ({1})' -f $PSVersionTable.PSVersion, $PSVersionTable.PSEdition)
Write-Output ('sending: {0}, receiving: {1}' -f $OutputEncoding.WebName, [Console]::OutputEncoding.WebName)
Write-Output ''
foreach ($r in $results) {
    Write-Output ('[{0}] {1}' -f $(if ($r.Passed) { ' ok ' } else { 'FAIL' }), $r.Name)
    if (-not $r.Passed) { Write-Output ('       -> {0}' -f $r.Fix) }
}

$failed = @($results | Where-Object { -not $_.Passed }).Count
Write-Output ''
Write-Output ('{0} of {1} checks failed' -f $failed, $results.Count)
if ($failed -gt 0) { exit 1 }
exit 0
