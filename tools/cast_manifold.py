"""Offline surface nets for the one-piece TD04LR hot side. Run from the
project root with numpy, then run Godot --headless --script res://tools/pack_cast.gd.
Coordinates in the mirrored build frame, mm. Hidden sections are approximations.
The inlet and outlet cores remain separate until they reach the wheel."""
from cast_mesh import write_mesh
import numpy as np

pitch = 1.8
origin = np.array([-203.3, 194.3, 108.7])
shape = (230, 102, 150)
axes = [np.arange(n,dtype=np.float32)*pitch+v for n,v in zip(shape,origin.astype('f'))]
X,Y,Z = np.ix_(*axes)
metal = np.full(shape,99,dtype='f')
core = metal.copy()

def join(a, b, k):
    a[:] = np.minimum(a,b) - np.maximum(k-np.abs(a-b),0)**2/(4*k)

def span(field, coords, radii, fillet=4):
    # Blend a whole sweep into adjoining castings once. Blending each pair of
    # segments independently swells the metal at every bend.
    swept=np.full_like(field,99)
    for a,b,r,s in zip(coords,coords[1:],radii,radii[1:]):
        margin=max(r,s)+fillet+4
        box=tuple(slice(*np.searchsorted(axis,[min(u,v)-margin,max(u,v)+margin]))
                  for axis,u,v in zip(axes,a,b))
        d=np.subtract(b,a).astype('f')
        p=[axis-u for axis,u in zip(np.ix_(*(ax[i] for ax,i in zip(axes,box))),a)]
        t=np.clip(sum(v*w for v,w in zip(p,d))/d.dot(d),0,1)
        dist=np.sqrt(sum((v-t*w)**2 for v,w in zip(p,d)))-r-(s-r)*t
        swept[box]=np.minimum(swept[box],dist)
    join(field,swept,fillet)

def pipe(path,r,wall):
    span(metal,path,[s+wall for s in r],5)
    span(core,path,r,3)

# Log and raised arch. The end ports are fed all the way to the inner bends.
pipe([(-161,282,155),(-115,281,155),(-35,280,156),(47,280,160),
      (140,280,160),(158,282,156)],[14,16,18,18,17,15],7)
for x in [-144,-48,48,144]:
    # Match the fourth-power superellipse in BlockHead._port_offset.
    t=np.clip((Z-132)/24,0,1)
    for target,w,h in [(metal,30,18.5),(core,24,12.5)]:
        profile=(((X-x)/w)**4+((Y-284+2*t)/h)**4)**0.25
        join(target,np.maximum((profile-1)*h,Z-156),4)
arc=[(8,285,158),(9,288,186),(11,295,215),(16,305,249),(26,314,276),
     (40,320,294),(61,323,310),(85,320,318),(110,315,325),(135,307,335)]
def fair(path, radii):
    v=np.column_stack((path,radii))
    for _ in range(2):
        a,b=v[:-1],v[1:]
        v=np.vstack([v[0],np.stack([.75*a+.25*b,.25*a+.75*b],1).reshape(-1,4),v[-1]])
    return v[:,:3],v[:,3]
pipe(*fair(arc,[18,18,17,16,16,16,16,16,16,15]),6)
# Discharge goes back under the loop. Keep the web between the two passages.
span(metal,[(138,278,163),(127,278,201),(123,278,245),(135,287,278)],[30,34,33,29],11)
span(metal,[(120,281,262),(92,268,239),(70,261,220),(70,247,223)],[31,35,35,34],10)
span(metal,[(145,302,300),(119,302,300),(99,293,274),(79,277,245)],[35,31,30,33],9)
span(core,[(146,302,300),(121,302,300),(108,299,291),(93,290,268),
           (76,276,238),(70,261,219),(70,240,225)],[23,23,23,23,24,27,28],3)
# Integral wastegate bypass and spindle land.
pipe([(112,281,162),(111,278,192),(100,265,240)],[9,9,10],6)
span(metal,[(83,292,244),(83,298,244)],[10,9])
for x in [-96,40]:
    span(metal,[(x,296,155),(x,306,155)],[8,8])
# Asymmetric hot scroll, narrowing around the wheel, opening on the blade band.
r=np.hypot(Y-302,Z-300)
angle=np.arctan2(Y-302,Z-300)
outer=49+10*((1+np.cos(angle))/2)**1.5
join(metal,np.hypot(np.maximum(abs(X-145)-8,0),np.maximum(r-outer+16,0))-16,6)
t=(1+np.cos(angle-0.6))/2
channel=np.hypot(X-141,r-34)-(12+1.9*t)
channel=np.maximum(channel,X-149)
join(core,channel,2)
join(core,np.maximum(abs(X-150)-4,r-32),1)
join(core,np.maximum(115-X,r-np.interp(X,[137,148,154,160],[22.6,24,25.6,26])),2)
# Flat seats to receive separate machined interfaces. Only trim the scroll
# at the clamp face, leaving the cylinder 4 end of the log untouched.
# Enforce a minimum outer wall before cutting the three mating planes.
join(metal,np.maximum(core-5, np.maximum(129-Z, X-158)),3)
metal=np.maximum(metal,130-Z)
# Leave the raised register land inboard of the clamp lips. The scroll
# relief must only remove metal on the rear (+Z) side, never at port four.
seat=np.interp(r,[0,36,39,48,60],[157,157,154,153,148])
metal=np.maximum(metal,np.minimum(X-seat,Z-240))
# Machine just the angled downpipe pad. A plane extended to infinity
# shaves off the bottom of the scroll well outside the outlet.
offset=(247-Y)*0.965926+(Z-223)*0.258819
limit=np.hypot(X-70,(Y-247)*0.258819+(Z-223)*0.965926)
metal=np.maximum(metal,np.minimum(offset+4,47-limit))
field=np.maximum(metal,-core)
write_mesh('export/cast.raw',metal,core,field,origin,pitch)
