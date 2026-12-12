# Child process used by check-shell.ps1. Reports exactly what it received.
# Reports are Base64, so they survive any console encoding.
# Usage: receiver.ps1 args <values...> | receiver.ps1 stdin | receiver.ps1 stdout

$utf8 = New-Object System.Text.UTF8Encoding $false
$raw = [Environment]::GetCommandLineArgs()

# Read the raw command line: PowerShell's own parameter binding could hide changes.
$self = 0..($raw.Count - 1) | Where-Object { $raw[$_] -like '*receiver.ps1' } | Select-Object -First 1
$mode = $raw[$self + 1]

switch ($mode) {
    'args' {
        for ($i = $self + 2; $i -lt $raw.Count; $i++) {
            [Console]::WriteLine('b64:' + [Convert]::ToBase64String($utf8.GetBytes($raw[$i])))
        }
    }
    'stdin' {
        $buffer = New-Object System.IO.MemoryStream
        [Console]::OpenStandardInput().CopyTo($buffer)
        [Console]::WriteLine('b64:' + [Convert]::ToBase64String($buffer.ToArray()))
    }
    'stdout' {
        # Same four characters as check-shell.ps1, written as raw UTF-8 bytes.
        $bytes = $utf8.GetBytes((-join [char[]](0x7E41, 0x9AD4, 0x4E2D, 0x6587)) + "`n")
        $out = [Console]::OpenStandardOutput()
        $out.Write($bytes, 0, $bytes.Length)
        $out.Flush()
    }
    default { exit 2 }
}
exit 0
