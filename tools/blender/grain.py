"""Bake seamless oak and paper relief to a linear RGB texture using Blender's NumPy."""
import numpy as np
import zlib,struct
from pathlib import Path
n=1024
rng=np.random.default_rng(344)
y,x=np.indices((n,n))/n
def noise(w,h,u=x,v=y):
    grid=rng.standard_normal((h,w))
    a,b=u*w,v*h
    i,j=np.floor(a).astype(int),np.floor(b).astype(int)
    f,g=a-i,b-j
    f,g=f*f*(3-2*f),g*g*(3-2*g)
    def row(k):
        return grid[k%h,i%w]*(1-f)+grid[k%h,(i+1)%w]*f
    return row(j)*(1-g)+row(j+1)*g
# Bent grain flows around elliptical knots. Keep the border periodic for mipmaps.
v=y+.012*noise(3,7)+.003*noise(9,22)
knots=np.zeros_like(x)
for cx,cy,w,h in ((.32,.25,.09,.042),(.76,.69,.072,.034),(.14,.88,.054,.025),(.58,.48,.11,.053)):
    dx=(x-cx)/w
    dy=(y-cy)/h
    r=np.sqrt(dx*dx+dy*dy)
    v-=h*dy*.83*np.exp(-.62*r*r)
    knots+=np.exp(-2*r*r)*(.38+.17*np.cos(21*r+.7*noise(16,19)))
rings=np.sin(2*np.pi*(36*v+.51*noise(3,12)))
fibers=noise(9,138,x,v)
pores=np.maximum(0,noise(104,566,x,v)-.84)
wood=(.55+.09*noise(4,32,x,v)+.098*fibers+.061*rings
      -.19*np.maximum(0,rings-.76)*4-.16*pores+.043*noise(148,833)-knots)
paper=.5+.105*noise(12,17)+.083*noise(88,90)+.13*rng.standard_normal(x.shape)
data=(np.clip(np.stack([wood,.5+1.43*(np.roll(wood,1,0)-wood),paper],axis=2),0,1)*255).astype('uint8')
def chunk(k,d):
    return struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
path=Path(__file__).resolve().parents[2]/'assets/textures/grain.png'
path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',n,n,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\0'+r.tobytes() for r in data)))+chunk(b'IEND',b''))
