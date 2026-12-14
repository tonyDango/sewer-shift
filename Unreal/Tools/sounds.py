"""Convert our existing score and interaction cues to Unreal's PCM input."""
from pathlib import Path
import soundfile as sf
root=Path(__file__).resolve().parents[2]
dest=root/'Unreal/Bake/Sounds'
dest.mkdir(exist_ok=True,parents=True)
for path in [*(root/'audio').glob('*.wav'),*(root/'music').glob('*.ogg')]:
    samples,rate=sf.read(path)
    sf.write(dest/('S_'+path.stem+'.wav'),samples,rate,subtype='PCM_16')
