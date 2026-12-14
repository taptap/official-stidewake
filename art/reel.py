"""Encode the in-engine edit produced by Play.ps1 -storyfilm. Requires FFmpeg."""
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
WORK = ROOT / ".cache" / "look"
SOUNDS = ROOT / "assets" / "Sounds"
COUNT = 1932

def encode():
    if not all((WORK / f"film{i:04d}.jpg").is_file() for i in range(1, COUNT + 1)):
        raise RuntimeError("Incomplete -storyfilm capture")
    cmd = ["ffmpeg", "-nostdin", "-hide_banner", "-loglevel", "error", "-n",
           "-framerate", "24", "-start_number", "1", "-i", "film%04d.jpg"]
    effects = []
    def cue(name, start, level, length=0, loops=False):
        index = len(effects)+1
        if loops:
            cmd.extend(["-stream_loop", "-1"])
        cmd.extend(["-i", str(SOUNDS / (name+".ogg"))])
        trim = (f"atrim=duration={length},afade=t=in:d=0.16,afade=t=out:st={length-.44}:d=0.44,"
                if length else "")
        effects.append(f"[{index}:a]aresample=48000,{trim}volume={level},adelay={round(start*1000)}:all=1[a{index}]")
    cue("Deep", 0, .216, COUNT/24, True)
    cue("Talk1", 0, 1.14)
    cue("Drive", 433/24, .44, 4.10)
    cue("Spray", 433/24, .31, 4.32)
    cue("Pulse", 471/24, .423)
    for start in [529/24+.22, 529/24+.704, 576/24, 588/24]:
        cue("Short", start, .62)
    for start in [529/24+1.192, 612/24]:
        cue("Long", start, .58)
    cue("Spray", 613/24, .67, 5.7)
    cue("Found", 613/24+.62, .37)
    cue("Found", 613/24+1.97, .49)
    cue("Crash", 613/24+1.97, .50)
    cue("Bell", 697/24, .422)
    cue("Talk4", 769/24, 1.14)
    cue("Drive", 1107/24, .46, 5.08)
    cue("Spray", 1107/24, .366, 5.16)
    cue("Bell", 1182/24, .401)
    cue("Talk5", 1296/24, 1.14)
    cue("Spray", 1736/24, .148, 5.5)
    cue("Bell", 1736/24, .32)
    cue("Found", 1859/24, .52)
    tracks = "".join(f"[a{i+1}]" for i in range(len(effects)))
    mix = tracks + f"amix=inputs={len(effects)}:duration=first:normalize=0,alimiter=level=false:limit=.942:latency=true[out]"
    cmd.extend(["-filter_complex", ";".join(effects+[mix]), "-map", "0:v", "-map", "[out]",
                "-vf", "scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p",
                "-c:v", "libx264", "-threads", "9", "-crf", "15", "-preset", "fast", "-colorspace", "bt709",
                "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "192k",
                "-movflags", "+faststart", "-t", str(COUNT/24), "Echoes.mp4"])
    subprocess.run(cmd, cwd=WORK, check=True)
if __name__=="__main__":
    encode()
