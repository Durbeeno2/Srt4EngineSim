"""Throttle centre casting. Local mm before placement in InductionParts.
Refs 21/06,07,09, stock left side. Nominal butterfly diameter 52 mm.
The hidden path around the IAC sleeve is schematic. Rebuild with NumPy
then run tools/pack_cast.gd -- throttle. Spigot and flanges are analytic.
"""
import numpy as np
from cast_mesh import write_mesh

pitch=.85
origin=np.array([-43.27,-39.6,1.32])
shape=(104,132,60)
X,Y,Z=np.ix_(*[origin[i]+np.arange(n,dtype='f')*pitch for i,n in enumerate(shape)])
r=np.hypot(X,Y)
metal=np.maximum(r-33+np.maximum(Z-24,0)*.13,np.maximum(16.92-Z,Z-33.07))
core=np.maximum(r-26,np.maximum(10-Z,Z-36))


def join(a,b,k):
    a[:] = np.minimum(a,b)-np.maximum(k-np.abs(a-b),0)**2/(4*k)


# Shaft supports cast with the barrel. Through drilling on the local X axis.
bore=np.hypot(Y,Z-26)
join(metal,np.maximum(bore-9.7+np.maximum(abs(X)-32,0)*.23,abs(X)-38),2)
for h in [-12,12]:
    join(metal,np.maximum(np.hypot(Y-h,Z-21)-5,abs(X)-37.55),2)
# A through cut after blending prevents bosses filling the bore.
core[:]=np.minimum(core,bore-3.8)
# 21/06,09 show a blind casting pad below the bore. PCV feeds the neck.
join(metal,np.maximum(np.hypot(X-3,Z-22)-6,abs(Y+31)-4),2)
pod=np.maximum(np.maximum(abs(X-2)-20,abs(Y-37)-10),np.maximum(16.92-Z,Z-38))
join(metal,pod,4)
idle=np.hypot(Y-52,Z-31)
join(metal,np.maximum(idle-13,abs(X)-19),2)
# Single-tab cartridge retainer and screw. Use a blind tapped bore.
lug=np.hypot(Y-43.5,Z-42)
join(metal,np.maximum(lug-5.35,abs(X-11)-8),4)
core[:]=np.minimum(core,np.maximum(lug-2.38,7-X))
join(metal,np.maximum(np.hypot(X+8,Z-31)-9,abs(Y-59)-9),2)
# Air enters from above, passes the sleeve windows, and exits at the face slot.
join(core,np.maximum(np.hypot(X+8,Z-31)-5.3,52-Y),1)
join(core,np.maximum(idle-6.9,-14-X),1.5)
join(core,np.maximum(idle-8.35,-2-X),.8)
join(core,np.maximum(idle-10.8,4.85-X),.75)
join(core,np.maximum(np.hypot(X-9,Z-30)-4.2,abs(Y-43)-9),1.7)
slot=np.hypot(np.maximum(abs(X-8.5)-6.6,0),Y-34)-3.45
join(core,np.maximum(slot,Z-33),1.8)
# Do not grow the nose into the two mounting screws or the back into
# the spacer. The motor overhangs the flange where it clears the bolt ears.
metal[:]=np.maximum(metal,np.minimum(16.95-Z,33-Y))
metal[:]=np.maximum(metal,np.minimum(Z-33.05,32-Y))
for x,y in [(30.5,-25.5),(-30.5,25.5)]:
    metal[:]=np.maximum(metal,8.56-np.hypot(X-x,Y-y))
metal[:]=np.where(Y>32,np.maximum(metal,X-19),metal)
# Relieve the lower edge of the IAC lug above the charge-hose clamp.
metal[:]=np.maximum(metal,np.minimum(Z-37.8,39.45-r))
core[:]=np.minimum(core,r-26)
write_mesh('export/throttle.raw',metal,core,np.maximum(metal,-core),origin,pitch,.43)
