$ErrorActionPreference="Stop"
$dir=Join-Path (Split-Path $PSScriptRoot) ".cache/look"
[IO.Directory]::CreateDirectory($dir) | Out-Null
$episodes=[IO.File]::ReadAllText("$PSScriptRoot/echoes.json") | ConvertFrom-Json
Add-Type -AssemblyName System.Speech
$reader=New-Object System.Speech.Synthesis.SpeechSynthesizer
$reader.SelectVoice('Microsoft Huihui Desktop')
$index=0
foreach($section in $episodes) {
    foreach($turn in $section) {
        $reader.Rate=if($turn[0] -eq 0){1}else{0}
        $reader.SetOutputToWaveFile("$dir/Line$index.wav")
        $reader.Speak($turn[1])
        $reader.SetOutputToNull()
        $index++
    }
}
$reader.Dispose()
Write-Output "$index original readings"