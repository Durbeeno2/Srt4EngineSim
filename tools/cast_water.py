"""Stock Neon turbo lower water box and upper outlet, from the factory layout,
owner photo and OEM front/rear part photos. Estimated contours. All dimensions
in mirrored assembly mm. Run here from the project root with numpy, followed
by tools/pack_cast.gd -- waterbox and tools/pack_cast.gd -- filler in Godot.
Flange planes, screws and valve hardware are built in BlockHead.
"""
from cast_mesh import write_mesh
import numpy as np

origin = np.array([-268.3,235.6,-237.3])
pitch = 1.22
shape = (89,99,111)
X,Y,Z = np.ix_(*[origin[i]+np.arange(n,dtype='f')*pitch for i,n in enumerate(shape)])
metal = np.full(shape,99,dtype='f')
core = metal.copy()


def join(a,b,k):
    a[:] = np.minimum(a,b)-np.maximum(k-np.abs(a-b),0)**2/(4*k)


def branch(p,axis,start,end,r,inside,k=3):
    d = np.array(axis)/np.linalg.norm(axis)
    u = (X-p[0],Y-p[1],Z-p[2])
    t = sum(a*b for a,b in zip(u,d))
    radial = np.sqrt(sum((a-t*b)**2 for a,b in zip(u,d)))
    join(metal,np.maximum(radial-r,np.maximum(start-t,t-end)),k)
    join(core,np.maximum(radial-inside,np.maximum(start-2-t,t-end-3)),k)


# Rectangular water jacket exit with generous corner radii. The transition
# sweeps toward the timing end under the poppet, clear of the bolt lugs.
u = np.clip((-Z-135)/32,0,1)
for field, allowance in [(metal,5.0),(core,0)]:
    dx = abs(X+199+21*u*u*(3-2*u))-(10.8+4*u+allowance)
    dy = abs(Y-277+u)-(16.7-2.4*u+allowance)
    corner = 5+7*u+allowance
    box = np.hypot(np.maximum(dx+corner,0),np.maximum(dy+corner,0))-corner
    join(field,np.maximum(box,-170-Z),3)
    bowl = np.hypot(X+223,Z+167)
    join(field,np.hypot(bowl,np.maximum(277-Y,0))-18.6-allowance,6)
# ECT boss, heater connection and bleed screw tower.
branch((-223,277,-161),(-1,0,0),5,29,11,6.4)
branch((-215,270,-171),(.76,-.65,.04),4,28,12,7.5)
branch((-235,277,-180),(-.38,.85,-.35),1,24,6,2)
# Trim for the perpendicular flanges.
metal[:] = np.maximum(metal,np.maximum(Y-293.5,Z+134.8))
write_mesh('export/waterbox.raw',metal,core,np.maximum(metal,-core),origin,pitch,0.46)

metal.fill(99)
core.fill(99)
# Intersect the radiator branch and filler bore before cutting either opening.
branch((-223,308,-167),(-.15,1,-.13),-9,34,21.5,16.5)
branch((-224,319,-168),(.55,-.09,-.835),0,34,18.2,13.6)
metal[:] = np.maximum(metal,307.5-Y)
write_mesh('export/filler.raw',metal,core,np.maximum(metal,-core),origin,pitch,0.40)
