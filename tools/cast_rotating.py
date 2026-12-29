"""Generate the piston slipper casting and I-beam forging in millimetres.

2004 VIN S Group 9, refs/12-pistons/00, 06 and DNJ P164 (turbo).
External radii and eye fits from engine_specs. Web drafts, pocket depths
and small cast radii are photo fits. Exact ring lands are turned separately.
Run python tools/cast_rotating.py then pack_cast.gd -- skirt and -- beam.
"""
import numpy as np
from cast_mesh import write_mesh

lo, hi = np.minimum, np.maximum


def blend(a, b, radius):
    return lo(a,b) - .25/radius * hi(radius - np.abs(a-b),0)**2


def grid(halfwidth, bottom, top, halfdepth, step):
    origin = np.array([-halfwidth,bottom,-halfdepth],dtype='f')
    x,y,z = np.ogrid[-halfwidth:halfwidth+step:step,bottom:top+step:step,-halfdepth:halfdepth+step:step]
    return origin, *[v.astype('f') for v in (x,y,z)]


def skirt():
    pitch = .38
    origin,x,y,z = grid(46,-28,29,46,pitch)
    u,w = np.abs(x),np.abs(z)
    r = np.hypot(x,z)
    # Barrelled thrust panels and shallow relief at the skirt foot.
    barrel = r - (43.7225 - .00016*(y+13)**2)
    edge = 23.8-0.042*y
    panel = hi(hi(barrel,40.6-r),u-edge)
    pin_radius = np.hypot(y,z-1)
    # The flats continue down from the oil land to the side of the pin
    # bosses. The lower arch leaves the counterweights a swept pocket.
    flat = hi(hi(u-26.6,22.6-u),w-37.5)
    flat = hi(flat,-y-17-.009*w*w)
    pin = hi(hi(u-34.3,11.5-u),pin_radius-15.3)
    buttress = hi(hi(hi(u-26.2,11.5-u),w-(14.5+.32*y)),-y-3)
    metal = blend(panel,flat,2.0)
    metal = blend(metal,blend(pin,buttress,2),2.5)
    # Crown support webs, oil return cut-outs and outer snap-ring seats.
    metal = blend(metal,hi(hi(r-43,38-r),12.3-y),1.75)
    # Tie both boss arches into the underside of the bowl. The machined
    # ring section takes over the exterior at the 14.36 mm parting height.
    metal = hi(metal,hi(hi(y-26.1,-25.43-y),barrel))
    metal = hi(metal,lo(y-14.5,r-38.7))
    core = lo(pin_radius-11.01,hi(32.9-u,pin_radius-11.83))
    core = lo(core,hi(np.hypot(w-16.8,y-11.7)-1.08,18-u))
    # Room for the oil jet at the bottom of the stroke, on the exhaust side of the bore: a
    # relief in the skirt's foot over its tube and a flat pocket beside its nozzle. The jet's
    # place is measured, the shape of the relief is not visible in any reference.
    foot = hi(np.hypot(x-20.4,hi(y+23.8,0))-4.9,33-z)
    beside = hi(hi(x-24.5,20-x),hi(18.5-z,z-34))
    core = lo(core,lo(foot,beside))
    core = np.broadcast_to(core,metal.shape)
    write_mesh('export/skirt.raw',metal,core,hi(metal,-core),origin,pitch,.43,.945)


def beam():
    # The big end fills the measured 26.1 mm between the crank cheeks less a
    # mid-range side clearance, PL/SRT-4 9-104.
    pitch = .36
    origin,x,y,z = grid(16,-35,172,43,pitch)
    u,w = np.abs(x),np.abs(z)
    big,small = np.hypot(y,z), np.hypot(y-151,z)
    metal = hi(big-(31.3+.65*np.clip(-y/28,0,1)),u-12.52)
    # Side columns narrow into the cap, bolt seats face the sump.
    pads = hi(hi(w-37.7+.06*np.abs(y),25.7-w),hi(-19-y,y-19))
    metal = blend(metal,hi(pads,u-11.1),3.8)
    metal = blend(metal,hi(small-15.25,u-9.9),1.2)
    # Flaring I-section shank with recessed die pockets on both cheeks.
    radius = 7.45+.018*(136-y)+.009*hi(54-y,0)**2+.023*hi(y-126,0)**2
    height = hi(25-y,y-141)
    width = 7.35+.013*(136-y)
    web = hi(hi(w-radius,height),u-width)
    metal = blend(metal,web,4.0)
    pocket = hi(hi(w-radius+3.35,hi(34-y,y-134)),2.4-u)
    pocket = hi(pocket,hi(36.7-big,17.8-small))
    metal = -blend(-metal,pocket,2.15)
    # Oil drilling from the small end crown and cheek passage above the big end.
    oil = hi(np.hypot(x,z)-1.2,151-y)
    squirter = hi(np.hypot(x,.866*z-.5*y)-.88,13-y)
    core = lo(lo(big-26.5,small-11.0055),lo(oil,squirter))
    # Stepped seam only at the outer edge, not across the bearing bore.
    seam = hi(np.abs(y)-.33,lo(11.4-u,36.6-w))
    core = lo(core,seam)
    for side in [-1,1]:
        core = lo(core,hi(np.hypot(x,z-side*31.7)-4.05,hi(y-13,-y-20)))
    core = np.broadcast_to(core,metal.shape)
    write_mesh('export/beam.raw',metal,core,hi(metal,-core),origin,pitch,.4,.937)


if __name__ == '__main__':
    skirt()
    beam()
