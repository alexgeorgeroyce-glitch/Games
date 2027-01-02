"""Original dialogue rendered locally using the existing FFmpeg/Flite workflow."""
from pathlib import Path
import subprocess
out=Path(__file__).resolve().parents[1]/'game/sound'
for name,lines in {
    'home':["Vale. I found the missing tenants. They signed out this morning.", "Mira. We sealed the district last night. Who signed for them?"],
    'radio':["Mira are you there? The bus is empty. I can hear everyone inside the radio.", "Kill the carrier Vale. It is learning the muster call."],
    'lab':["The chamber never held a second specimen. It was listening to the first.", "Then the voices on the line are still part of the Suture."],
    'evac':["Dispatch to field team. Send the roll call and we will open the sea gate.", "Wait for my signal. If it answers for us keep that gate closed."],
    'send':["Sea gate open. I count one more voice than I have seats.","Keep them talking. We will sort it out on the crossing."],
    'seal':["Land circuit isolated. The last bus has turned around.","Stay on this line Vale. I need to know when the silence starts."]
}.items():
    inputs=[]
    for line,voice in zip(lines,['rms','slt']):
        inputs+=['-f','lavfi','-i',f'flite=text={line}:voice={voice}']
    subprocess.run(['ffmpeg','-y','-loglevel','error',*inputs,'-filter_complex','[0:a][1:a]concat=n=2:v=0:a=1,highpass=f=420,lowpass=f=2950,aecho=0.82:0.7:83:0.25','-ar','24000',str(out/f'call_{name}.wav')],check=True)
