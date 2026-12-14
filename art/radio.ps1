$ErrorActionPreference="Stop"
Add-Type -AssemblyName System.Speech
$speaker=New-Object System.Speech.Synthesis.SpeechSynthesizer
$speaker.SelectVoice("Microsoft Huihui Desktop")
$speaker.Rate=0
$lines=@(
"海拔零点，向上修正，三十一米。",
"今天，最后一座山，也从地图上消失了。",
"这里是九号台。有人听见吗？",
"我们听见了敲门声。在海面以下。",
"海燕号，请重连三座信标。",
"舱门快撑不住了。请，带他们回家。",
"末班列车没有离站。我们把车厢，改成了育儿舱。",
"风机还有电。那些敲门声，是孩子们在打拍子。",
"白礁医院，七十二名新生儿。氧气，还剩一小时。",
"中继接通。只够再做一次大功率传输。",
"航道已公开。海面上的每一盏灯，都在向这里靠近。",
"浮升完成。七十二次心跳，第一次，听见海风。"
)
$dir=Join-Path (Split-Path $PSScriptRoot) ".cache/look"
for($j=0;$j -lt $lines.Count;$j++){
    $speaker.SetOutputToWaveFile("$dir/r$j.wav")
    $speaker.Speak($lines[$j])
    $speaker.SetOutputToNull()
}
$speaker.Dispose()