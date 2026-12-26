"""Membuat atlas huruf, ikon, dan suara. Jalankan dari akar proyek."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np, wave, subprocess, os
F='aset/huruf/Bricolage.ttf'
def huruf(u,w=700):
    f=ImageFont.truetype(F,u); f.set_variation_by_axes([24,w,100]); return f
# Atlas 8 x 5: A-Z lalu 0-9
S=128; im=Image.new('L',(S*8,S*5),0); d=ImageDraw.Draw(im)
for i,c in enumerate('ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789'):
    x,y=i%8*S+S/2,i//8*S+S/2+36
    d.text((x,y),c,font=huruf(108,800),fill=255,anchor='ms')
a=Image.new('RGBA',im.size,(255,255,255,0)); a.putalpha(im); a.save('aset/atlas.png')
# Ikon: balok isometrik berhuruf K di atas laut
def ikon(n,latar=True,skala=1.0):
    q=n*4; g=Image.new('RGBA',(q,q),(0,0,0,0)); d=ImageDraw.Draw(g)
    if latar: d.rounded_rectangle((0,0,q-1,q-1),int(q*.22),fill='#1f6f78')
    cx=q/2; w=q*.2*skala
    def balok(x,y,h,top,l,r,ch=None):
        k=w*.58
        P=[(x,y-h-k),(x+w,y-h),(x,y-h+k),(x-w,y-h)]
        d.polygon([(x-w,y-h),(x,y-h+k),(x,y+k),(x-w,y)],fill=l)
        d.polygon([(x+w,y-h),(x,y-h+k),(x,y+k),(x+w,y)],fill=r)
        d.polygon(P,fill=top)
        for s in (-1,1):
            for j in range(int(h//(w*.42))):
                for m in (.28,.66):
                    X=x+s*w*m; Y=y-h+k*(1-m)+w*.3+j*w*.42
                    d.polygon([(X-w*.09,Y-s*-w*.052),(X+w*.09,Y+s*-w*.052),(X+w*.09,Y+s*-w*.052+w*.2),(X-w*.09,Y-s*-w*.052+w*.2)],fill='#ffe3a0')
        if ch:
            t=Image.new('RGBA',(400,400),(0,0,0,0)); ImageDraw.Draw(t).text((200,335),ch,font=huruf(360,800),fill='#23201c',anchor='ms')
            # petakan persegi ke belah ketupat
            A=np.array([[P[3][0],P[3][1]],[P[0][0],P[0][1]],[P[2][0],P[2][1]]])
            ux=(A[1]-A[0])/400; uy=(A[2]-A[0])/400
            M=np.linalg.inv(np.array([[ux[0],uy[0]],[ux[1],uy[1]]])); o=-M@A[0]
            g.alpha_composite(t.transform((q,q),Image.AFFINE,(M[0,0],M[0,1],o[0],M[1,0],M[1,1],o[1]),Image.BICUBIC))
    by=q/2+q*.17*skala; k=w*.58
    balok(cx,by-k,w*1.9,'#f6efdc','#d8432b','#a8321f','K')
    balok(cx-w,by,w*.95,'#f6efdc','#e9b03c','#c48d22','A')
    balok(cx+w,by,w*1.35,'#f6efdc','#5a6fb0','#3f5190','T')
    balok(cx,by+k,w*.35,'#f6efdc','#cfc4a6','#b3a785','A')
    return g.resize((n,n),Image.LANCZOS)
ikon(512).save('aset/ikon.png'); ikon(192).save('aset/ikon_192.png'); ikon(432,False,.8).save('aset/ikon_depan.png')
Image.new('RGB',(432,432),'#1f6f78').save('aset/ikon_latar.png')
# Suara
R=44100
def nada(f,t,a=1,tipe='gong'):
    n=np.arange(int(R*t))/R
    if tipe=='gong': s=sum(b*np.sin(2*np.pi*f*m*n)*np.exp(-n*k) for m,b,k in((1,1,5),(2.76,.35,9),(5.4,.12,16)))
    else: s=np.sin(2*np.pi*f*n)*np.exp(-n*14)+.3*np.sin(4*np.pi*f*n)*np.exp(-n*24)
    s[:60]*=np.linspace(0,1,60); return a*s
def campur(T,ev):
    o=np.zeros(int(R*T))
    for t,s in ev:
        i=int(t*R); m=min(len(s),len(o)-i); o[i:i+m]+=s[:m]
    return o
def simpan(n,s,v=.6):
    s=s/np.abs(s).max()*v; s[-400:]*=np.linspace(1,0,400)
    w=wave.open(f'aset/suara/{n}.wav','wb'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((s*32767).astype('<i2').tobytes()); w.close()
SL=[261.6*2**(c/1200) for c in (0,240,480,720,960)] # slendro
g=lambda i:SL[i%5]*2**(i//5)
simpan('ketik',nada(g(6),.12,1,'ketuk'),.35)
simpan('pilih',campur(.3,[(0,nada(g(4),.25,1,'ketuk')),(.05,nada(g(7),.25,1,'ketuk'))]),.35)
simpan('bangun',campur(.7,[(i*.09,nada(g(x),.35,1-.1*i,'ketuk')) for i,x in enumerate((1,1,3))]),.5)
simpan('distrik',campur(2.6,[(i*.1,nada(g(x),2,1)) for i,x in enumerate((0,2,4,5,7,9,10))]),.6)
rng=np.random.default_rng(3)
n=np.arange(int(R*1.4))/R; b=rng.normal(size=len(n)); b=np.convolve(b,np.ones(24)/24,'same')
simpan('kembang',b*np.exp(-n*5),.5)
# Musik latar: gamelan lirih 38 detik, menyambung mulus
q=.6; N=64; ev=[]; m=[5,7,8,7,5,4,2,4,5,7,9,8,7,5,4,5]
for i in range(N):
    if i%16==0: ev.append((i*q,nada(g(0)/2,4,1.0)))
    if i%8==4: ev.append((i*q,nada(g(3)/2,3,.5)))
    if i%2==0: ev.append((i*q,nada(g(m[(i//2+i//32*3)%16]),1.8,.42)))
    if rng.random()<.45: ev.append((i*q+q/2,nada(g(m[(i//2)%16]+5),1,.13)))
s=campur(N*q+4,ev); L=int(N*q*R); s[:len(s)-L]+=s[L:]; s=s[:L]
w=wave.open('/tmp/m.wav','wb'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((s/np.abs(s).max()*.5*32767).astype('<i2').tobytes()); w.close()
subprocess.run('ffmpeg -y -loglevel error -i /tmp/m.wav -c:a libvorbis -q:a 2 aset/suara/musik.ogg',shell=True,check=True)
