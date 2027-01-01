"""Offline synthesis. No samples or runtime dependencies."""
from pathlib import Path
import subprocess, wave
import numpy as np
out=Path(__file__).resolve().parents[1]/'game/sound'
sr=24000
rng=np.random.default_rng(430)
def write(name,length,fn,edge=.015):
    t=np.arange(int(length*sr))/sr
    def tone(f):return np.sin(t*(np.pi*2)*f)
    def noise(n):
        v=rng.normal(size=len(t))
        return np.convolve(v,np.ones(n)/np.sqrt(n),mode='same')
    y=fn(t,tone,noise)*np.clip(np.minimum(t,length-t)/edge,0,1)
    with wave.open(str(out/(name+'.wav')),'wb') as file:
        file.setparams((1,2,sr,0,'NONE','NONE'));file.writeframes((y*25500/abs(y).max()).astype('<i2').tobytes())
write('step',.37,lambda t,s,n:(n(15)+.38*n(2)+s(125-t*120))*np.exp(-17*t)+.2*n(3)*np.exp(-90*abs(t-.145)))
write('grit',.35,lambda t,s,n:(n(4)+.3*n(1))*np.exp(-11*t)*(1+.7*s(28)))
write('skitter',.39,lambda t,s,n:(n(12)+s(780-600*t))*np.exp(-15*t)*(1+s(24)))
write('relay',.37,lambda t,s,n:n(3)*np.exp(-70*t)+.28*s(904)*np.exp(-9*t)+s(1356)*np.exp(-22*abs(t-.122)))
write('door',2,lambda t,s,n:(.6*n(17)+s(115+3*s(2))+s(64))*(1-.4*s(9))+n(10)*5*np.exp(-19*abs(t-1.8)))
write('voice',1.44,lambda t,s,n:(s(110-35*t+2*s(7))+s(168-50*t+2*s(7))+.5*n(10)+s(323-89*t+2*s(14)))*np.sin(t*np.pi/1.44)**2)
write('engine',2,lambda t,s,n:s(52)+s(104)+.4*s(156)+.48*n(40)+.12*n(6))
write('air',12,lambda t,s,n:(.42*n(180)+.09*n(12)+.31*s(61)+.2*s(121))*(1+.17*s(.25)),.15)
write('undertow',16,lambda t,s,n:(s(41.25)+.85*s(61.875)+.25*s(124)+.13*s(170))*(.51+.29*s(.125))+.33*s(82.5)*s(.0625)+.26*s(117)*s(.1875),.45)
write('pulse',8,lambda t,s,n:(s(58)+.42*s(89)+.12*n(60))*np.exp(-6*(t%.8))+.16*s(116)*s(.5),.15)
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','lavfi','-i','flite=text=Attention. Containment failure. Evacuate through loading dock two.:voice=slt','-af','highpass=f=380,lowpass=f=2800,aecho=0.8:0.7:142:0.39','-ar',str(sr),str(out/'evacuate.wav')],check=True)
