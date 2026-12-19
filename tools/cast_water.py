"""Stock Neon turbo lower water box and upper outlet, from the factory layout,
owner photo and OEM front/rear part photos. Estimated contours. All dimensions
in mirrored assembly mm. Run here from the project root with numpy, followed
by tools/pack_cast.gd -- waterbox and tools/pack_cast.gd -- filler in Godot.
Flange planes, screws and valve hardware are built in BlockHead.
"""
from cast_mesh import write_mesh
import numpy as np

origin = np.array([-274.4,228.3,-236.6])
pitch = 1.0
shape = (148,182,155)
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


# PL cooling Figs 16, 23. Measured joint positions in BlockHead:
# head port (-203.5,284,-93.8), valve (-224,309,-167). The wall
# transitions below are fitted sections, free of scan triangulation.
u = np.clip((-Z-107)/60,0,1)
u = u*u*(3-2*u)
for field, allowance in [(metal,5.0),(core,0)]:
    dx = abs(X+203.5+20.5*u)-(12+2.8*u+allowance)
    dy = abs(Y-284+4*u)-(19.5-5.2*u+allowance)
    corner = 5+7*u+allowance
    box = np.hypot(np.maximum(dx+corner,0),np.maximum(dy+corner,0))-corner
    join(field,np.maximum(box,-170-Z),3)
    bowl = np.hypot(X+224,Z+167)
    join(field,np.hypot(bowl,np.maximum(280-Y,0))-18.6-allowance,6)
# Sender bore enters the lower elbow. The heater branch meets the
# passage behind the three-hole flange and ends under a rolled spigot.
branch((-241,272,-135),(1,0,0),0,28,10.5,6.25)
branch((-145,248,-155),(-.84,.54,-.055),18,76,11.2,7.35)
metal[:] = np.maximum(metal,np.maximum(Y-302.65,Z+106.15))
write_mesh('export/waterbox.raw',metal,core,np.maximum(metal,-core),origin,pitch,0.46,reduce=.78)

metal.fill(99)
core.fill(99)
# Tapered lower register, angled filler, radiator outlet and the
# small transverse recovery passage behind the cap's pressure valve.
branch((-224,309,-167),(0,1,0),0,21,23.7,16.5)
branch((-222,395,-182),(0,-1,.18),7,72,22.6,16.5)
branch((-222,395,-182),(0,-1,.18),7,19.6,22.6,20.15,.55)
# Match the upper spigot in BlockHead. Clock it toward the radiator
# to clear the end of the fuel rail with the spring band installed.
branch((-180,341,-224),(-.64,.06,.766),20,67,19.4,14.3)
branch((-222,385,-164),(-1,0,0),0,28,5.9,3.15,1.1)
metal[:] = np.maximum(metal,316.35-Y)
write_mesh('export/filler.raw',metal,core,np.maximum(metal,-core),origin,pitch,0.40,reduce=.78)
