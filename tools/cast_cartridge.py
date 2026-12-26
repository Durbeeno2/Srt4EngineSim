"""TD04LR centre casting, local to TurboParts.CENTER in mm.

PL 11 Figs. 19, 20, 25, 26 and refs/22-turbo-manifold/06,08.
The bearing shoulders, seal discs and wheel registers remain turned parts.
The TD04 journals are 12.92–12.94 mm OD × 8 mm. Passage layout, web
thicknesses, diametral clearances and axial locations are fit dimensions,
not sectioned measurements of the 49377-09110.

Run python tools/cast_cartridge.py, then pack_cast.gd -- cartridge.
"""
import numpy as np
from cast_mesh import write_mesh

origin = np.array([-20.11, -41.22, -36.11])
pitch = .4
X,Y,Z = np.ix_(*[v+np.arange(n,dtype='f')*pitch for n,v in zip((104,220,185),origin)])
metal = np.hypot(Y,Z) - (27+3*np.clip((-X-8)/7,0,1)+5*np.clip((X-10)/6,0,1))
core = np.full(metal.shape,99,dtype='f')


def join(b,k):
    metal[:] = np.minimum(metal,b)-np.maximum(k-np.abs(metal-b),0)**2/(4*k)


def drill(r,axis,bore,step,passage,depth):
    socket=np.maximum(r-bore-np.maximum(axis+.75,0)*.6,-step-axis)
    throat=np.maximum(r-passage,-depth-axis)
    core[:] = np.minimum(core,np.minimum(socket,throat))


# Radiused central body, register land at the top, and the two lobes of
# the drain flange. Leave room behind the 11 mm of each seated M6 screw.
body=np.hypot(np.maximum(abs(X)-9,0),np.maximum(abs(Z)-17,0))-5
join(np.maximum(body,abs(Y)-28),3)
feed=np.hypot(X,Z)
join(np.maximum(feed-12.0+.12*(Y-43),np.maximum(Y-43,25-Y)),3)
drill(feed,Y-43,6.35,10,2.7,22)
drain=np.hypot(np.maximum(abs(X)-3,0),np.maximum(abs(Z)-16.2,0))-10
join(np.maximum(drain,np.maximum(-Y-38,Y+22)),3)
drill(np.hypot(X,abs(Z)-18.96),-Y-38,3.65,12.8,2.7,14)
drill(feed,-Y-38,7.9,16,6.7,39)

# The two water eyes seal against separate annular pads. Retain a small
# chamfer on the threaded side. Keep the axial passage clear of the socket
# above and the drain screws below.
water=np.hypot(X,abs(Y)-13)
join(np.maximum(water-10.3+.13*(Z-33.6),np.maximum(Z-33.6,17-Z)),2)
drill(water,Z-33.6,6.35,12.6,3.3,18)
# Link the two water ports on the firewall side of the bearing bridge.
# Keep this jacket entirely separate from the oil feed and drain.
core=np.minimum(core,np.hypot(np.hypot(X,Z-17.8),np.maximum(abs(Y)-13,0))-4.2)

# Melett TD04 sheet 6, items 6 and 7. The clips seat inboard of the
# journals. Their grooves are turned separately at full resolution.
r=np.hypot(Y,Z)
core=np.minimum(core,r-5.25)
def pocket(a,b,radius):
    core[:] = np.minimum(core,np.maximum(r-radius,np.maximum(a-X,X-b)))

pocket(-20,-3.13,6.67)
pocket(1.13,20,6.67)
pocket(-5.48,-3.43,7.38)
pocket(1.43,3.48,7.38)
pocket(12.03,20,20.24)
pocket(11.89,20,7.5)
# Oil enters above the two journals and against the thrust face. Leave a
# return at the floor of the thrust chamber as well as the central drain.
core=np.minimum(core,np.hypot(np.hypot(Y-21,Z),np.maximum(abs(X+1)-8.1,0))-1.75)
for x in (-9.,7.):
    core=np.minimum(core,np.hypot(np.hypot(X-x,Z),np.maximum(abs(Y-13.5)-7.75,0))-1.3)
core=np.minimum(core,np.hypot(np.hypot(Y-16,Z-4),np.maximum(abs(X-9)-4,0))-1.3)
core=np.minimum(core,np.hypot(np.hypot(X-6,Z-(20-Y)),np.maximum(abs(Y-18)-2.3,0))-1.5)
core=np.minimum(core,np.hypot(np.hypot(Y+16,Z),np.maximum(abs(X-9)-4,0))-2.3)
metal[:] = np.maximum(metal,np.maximum(-15.3-X,X-16.3))
metal[:] = np.maximum(metal,np.maximum.reduce(np.broadcast_arrays(Y-43,-38-Y,Z-33.6)))
write_mesh('export/cartridge.raw',metal,core,np.maximum(metal,-core),origin,pitch,.85,.944)
