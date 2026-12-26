"""Offline surface nets for the one-piece TD04LR hot side. Run from the
project root with numpy, then run Godot --headless --script res://tools/pack_cast.gd.
Coordinates in the mirrored build frame, mm. Hidden sections are approximations.
The inlet and outlet cores remain separate until they reach the wheel."""
from cast_mesh import write_mesh
import numpy as np

pitch = 1.7
origin = np.array([-203.3, 198.3, 85.7])
shape = (242, 138, 153)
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

# Bare TD04LR views 00, 02, 08 and the registered exhaust reference.
# PL/SRT-4 11-7 to 11-9 establishes the mating parts, not the core sections.
# The flywheel end widens into the feed. Fit the outside independently from
# the inferred passages so their join cannot erase the web under the rod.
def cubic(a,b,c,d):
    t=np.linspace(0,1,17)[:,None]
    return (1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c+t**3*d

def oval(field, stations, blend):
    # Cross sections normal to Z: station, centre X/Y and half widths.
    z,x,y,w,h = np.array(stations, dtype='f').T
    a,b,r,s = (np.interp(Z,z,v).astype('f') for v in (x,y,w,h))
    face = (np.hypot((X-a)/r,(Y-b)/s)-1)*np.minimum(r,s)
    join(field,np.maximum(face,np.maximum(z[0]-Z,Z-z[-1])),blend)

# Shallow log. Taper away toward No. 1, with flat gasket registers.
span(metal,[(-150,273,123),(-122,276,142),(-80,278,146),(-35,276,149),
            (25,275,148),(99,281,145),(149,277,128)],[19,20,21,22,22,23,20],8)
span(core,[(-151,273,123),(-115,274,134),(-54,275,136),
           (43,275,136),(106,277,136),(150,273,123)],[12,14,16,17,16,12],3)
for x in [-144,-48,48,144]:
    t=np.clip((Z-103)/24,0,1)
    for target,w,h in [(metal,30,18.5),(core,24,12.5)]:
        profile=(((X-x)/w)**4+((Y-272.5-1.5*t)/h)**4)**0.25
        join(target,np.maximum((profile-1)*h,Z-128),4)

# A continuous drafted cheek under the linkage, necking into the
# underside of the scroll. Retain the daylight inside the U bend.
oval(metal,[(119,111,276,60,18),(140,113,282,56,25),(160,112,290,49,28),
            (180,108,297,42,30),(200,102,303,35,33),(220,100,311,30,32),
            (240,103,316,25,29),(259,108,322,21,23)],10)
feed=cubic([85,275,134],[109,284,154],[103,304,194],[107,316,223])
throat=cubic([107,316,223],[109,324,241],[111,327,258],[111,327,271])
span(core,feed,np.linspace(18,16,len(feed)),6)
span(core,throat,np.linspace(16,11,len(throat)),3)
# Draft away from the cartridge register before it is faced off below.
core=np.maximum(core,np.minimum(X-114-0.2*np.maximum(Z-225,0),Z-182))

# Axial discharge leaves the small end of the wheel and turns back over
# the gate to the four-bolt elbow. The two sides meet at the blade band.
out=np.vstack([cubic([104,361,265.7],[47,361,265.7],[-2,364,265],[-2,331,202]),
               cubic([-2,331,202],[-2,310,163],[11.4,286,169],[11.4,261.65,178.2])[1:]])
discharge=np.full_like(core,99)
radii=np.interp(np.arange(len(out)),[0,8,15,23,32],[22,22,24,25,27])
span(metal,out,radii+6,7)
span(discharge,out,radii,4)
span(discharge,[(11.4,271,174.34),(11.4,250,183.1)],[27.6,28],2)
# Recess for the moving valve. Its spindle and sealing lip are separate
# machined pieces so full travel does not require a second cast lever.
span(metal,[(18,293,188),(43,295,203),(60,295,201)],[29,23,16],7)
span(discharge,[(14,293,185),(41,295,207),(53,295,206)],[22,17,14],5)
span(metal,[(60,280,201),(60,308,201)],[14,10],5)
# The discharge pocket must contain the poppet through the full opening
# arc. Keep the machined seating face at Z=195.2 when shut.
span(discharge,[(43,295,209),(47,295,214)],[14.3,14.4],2)
offset=(261.65-Y)*.9225+(Z-178.2)*.386
limit=np.hypot(X-11.4,(Y-261.65)*.386+(Z-178.2)*.9225)
# Draft the pocket away from the underside of the diamond flange.
# Maintain a continuous wall around the outlet and the bypass recess.
discharge=np.maximum(discharge,np.minimum(offset+5.3,limit-27.8))
# Clearance below the swinging eye and bent pull rod. The recess is cast
# into the web, with a flat boss around the vertical spindle.
relief=np.full_like(metal,99)
span(relief,[(39,325,186),(39,325,201),(60,325,201)],[12,12,12])
span(relief,[(69,328,198),(101,328,177),(123,328,166)],[6,6,6])
discharge=np.maximum(discharge,4.0-relief)
# Leave the partition intact except for the metered wastegate passage.
core=np.maximum(core,5-discharge)
join(core,discharge,1)
span(metal,[(43,274,140),(43,295,160),(43,295,198)],[17,17,17],6)
# A short web closes the base of the fork and roots the shield lug.
span(metal,[(46,282,152),(63,282,169),(79,290,191)],[20,18,20],8)
span(metal,[(51,303,147),(63,301,159),(82,296,169)],[5,4,6],6)

# PL 11-8 Fig. 11, support at the underside of the turbine feed. The
# registered EDV hot side has a pierced ear on X=84.8..94.3. Lower
# edge at Y=234.6, web flaring inboard towards the scroll. Do not fit
# a second solid over the passage or close off the underside of the arch.
ear_r=np.hypot((Y-252.62)*.92,Z-242.86)
foot=np.maximum(np.abs(X-89.55)-4.8,ear_r-16.3)
web=np.maximum.reduce(np.broadcast_arrays(np.abs(X-89.55)-4.8,
    Z-259-.03*(Y-252),226-.6*(Y-252)-Z,252-Y,Y-302,Z-262,184-Z))
join(metal,np.minimum(foot,web),5)

# Shield mounting bosses and the low cast rib across Nos. 1 and 2.
bosses=[((-147,274,143),(-156,274,160)),((-16,350,237),(-31,350,255)),
        ((49,292,147),(49,328,147)),((106,397,289),(106,405,309)),
        ((156,278,136),(187,278,136))]
for a,b in bosses:
    span(metal,[a,b],[10,8],5)
# Run a raised seam along the actual upper skin rather than a chord
# that would float where the collector narrows between port pads.
rib=[]
for x in range(-148,-16,3):
    z=124+11*((x+148)/132)**3
    column=metal[np.searchsorted(axes[0],x),:,np.searchsorted(axes[2],z)]
    i=np.flatnonzero(column<0)[-1]
    y=axes[1][i]+pitch*(-column[i])/(column[i+1]-column[i])
    rib.append((x,y-.6,z))
span(metal,rib,[2.2]*len(rib),2)
# TD04LR pilot at X=132.2 mm. Keep full radial clearance to the blade band
# and a five millimetre minimum wall around the tapering scroll.
r=np.hypot(Y-361,Z-265.7)
angle=np.arctan2(Y-361,Z-265.7)
outer=50+6*((1+np.sin(angle))/2)**1.5
join(metal,np.hypot(np.maximum(abs(X-112)-8,0),np.maximum(r-outer+15,0))-15,6)
channel=np.hypot(X-111,r-34)-(11+3.4*((1+np.sin(angle))/2))
join(core,np.maximum(channel,X-121),2)
join(core,np.maximum(abs(X-121.2)-4.3,r-34),1)
join(core,np.maximum(100-X,r-np.interp(X,[106,119,125,131],[22.6,24,25.6,26])),2)
# Guarantee a continuous arch before machining the three interfaces.
join(metal,np.maximum(core-5,np.maximum(101-Z,X-129)),3)
span(core,[(60,297,201),(60,324,201)],[5.3,5.3],2)
for a,b in bosses:
    axis=np.subtract(b,a)
    axis=axis/np.linalg.norm(axis)
    drill=np.full_like(core,99)
    span(drill,[b-axis*5,b+axis*12],[3.2,3.2],1)
    # The pilot is blind, including on the thin upper scroll.
    core=np.minimum(np.maximum(core,4-drill),drill)
    # Drill into a flat seating face, not a domed end.
    dist=sum((v-u)*d for v,u,d in zip((X,Y,Z),b,axis))
    local=sum((v-u)**2 for v,u in zip((X,Y,Z),b))
    metal=np.maximum(metal,np.minimum(dist,(144-local)/12))
metal=np.maximum(metal,101.5-Z)
seat=np.interp(r,[0,36,39,48,60],[128,128,125,124,119])
metal=np.maximum(metal,np.minimum(X-seat,Z-212))
# Plane cut local to the outlet. Keep it off the shared log.
metal=np.maximum(metal,np.minimum(offset+1.0,69-limit))
# Restore the annular wall where the discharge and bypass cores meet.
# A machined seat in manifold_casting.gd finishes the upper lip.
bypass=np.hypot(X-43,Y-295)
sleeve=np.maximum(bypass-14,np.maximum(164-Z,Z-193))
join(metal,sleeve,2)
core=np.maximum(core,-sleeve)
span(core,[(43,274,127),(43,295,160),(43,295,202)],[9.6,9.6,9.6],1)
metal=np.maximum(metal,-relief)
# Drill the transverse eye after the passage wall-thickness pass.
eye=np.hypot(Y-252.62,Z-242.86)
core=np.minimum(core,np.maximum(eye-6.25,np.abs(X-89.55)-12))
# Relieve the casting behind all four tapped lands of the M8 x 20
# O2 screws, to the depth of the machined 10 mm flange. Include
# clearance for the faceted bore and keep the feed wall intact.
for u,v in [(56.73,11.89),(-56.71,-11.89),(-12.04,56.75),(11.98,-56.77)]:
    distance=np.hypot(X-11.4-u,(Y-261.65)*.386+(Z-178.2)*.9225-v)
    core=np.minimum(core,np.maximum(distance-4.95,np.abs(offset+5)-7))
# PL 11-9 Fig. 13. The previous blend into the log filled the underside
# scallops below #2 and #3 and the shoulder above #4. Fit the registered
# hot side along each fastener axis. The #4 shoulder rolls inward by
# Z=130, leaving room to disengage the screw but not to extract it
# straight through the runner. Allow for the approximated flange and
# surface-net error at #3. These are cast contours, not counterbores.
for x,y,profile in [(-81,249,[12,11.4,11.6,11.8,12,12,0]),
                    (81,249,[11.5,10.7,10.3,10.1,10,10,0]),
                    (111,307,[15,14.6,11.6,8.8,5.5,-2,-3])]:
    radius=np.interp(Z,[110,119,125,130,135,146,163],profile).astype('f')
    space=np.hypot(X-x,Y-y)-radius
    # Blend tangentially into surrounding metal while retaining the
    # inferred inner wall around the exhaust passages.
    metal=np.maximum(metal,-space)+np.maximum(3-np.abs(metal+space),0)**2/12
    core=np.maximum(core,3.8-space)
field=np.maximum(metal,-core)
write_mesh('export/cast.raw',metal,core,field,origin,pitch,reduce=.7)
