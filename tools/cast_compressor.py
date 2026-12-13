"""Cold casting. Run from the project root, then pack_cast.gd -- compressor.
TD04LR 49377-00240 face and side views, including the three-bolt bypass.
Coordinates relative to the compressor wheel datum in mm. The unseen diffuser
and scroll section are illustrative. Use the same port axes as turbo.gd.
"""
from cast_mesh import write_mesh
import numpy as np

pitch = .88
origin = np.array([-29.37, -103.32, -93.47], dtype='f')
shape = (108, 209, 213)
x, y, z = np.ix_(*(a + np.arange(n, dtype='f') * pitch for a, n in zip(origin, shape)))
r = np.hypot(y, z)


def blend(a, b, k):
    return np.minimum(a, b) - np.maximum(k - np.abs(a-b), 0)**2 / (4*k)


def cylinder(radial, axial, radius, start, end):
    return np.maximum(radial-radius, np.maximum(start-axial, axial-end))


# A scroll expanding toward the rear/downward tangent. Cut the backplate
# register and retaining-ring groove after blending in the necks.
growth = (.5 + .5 * np.cos(np.arctan2(z, y)-2.25))**1.55
metal = np.hypot(x-1.5, r-42-6*growth) - (20+5.8*growth)
metal = blend(metal, cylinder(r, x, 57, -24, 8), 6)
metal = blend(metal, cylinder(r, x, 33, -12, 25), 9)
metal = blend(metal, cylinder(r, x, 31, 13, 39), 8)
core = np.hypot(x-2, r-43-6*growth) - (12+6*growth)
core = blend(core, cylinder(r, x, 44, -17, -5.5), 2)
# The compressor tips interpolate from r29 at x=-7.5 to r22.8 at x=14.
core = blend(core, r-np.maximum(24.6, 29.9-.288*(x+7.5)), 2)

# Smoothly merge the hose socket. The same tool cuts through the scroll
# transition, leaving no embedded pipe end visible from either side.
u = -.939693*(y+77)+.34202*(z-52)
v = .34202*(y+77)+.939693*(z-52)
d = np.hypot(x, v)
metal = blend(metal, cylinder(d, u, 25.4+np.clip((-u-22)*.13, 0, 5), -64, -19), 11)
metal = np.maximum(metal, np.minimum(u+19, 29-d))
core = blend(core, cylinder(d, u, 22.4, -54, 10), 6)
# Rectangular cross passage with a thin machined seat on the surge end.
a = -.6*(y+53)-.8*(z+41)
b = .8*(y+53)-.6*(z+41)
duct = np.maximum(abs(b)-25, abs(x-7)-24)
bridge = np.maximum(duct, np.maximum(a+3, -a-61))
metal = blend(metal, bridge, 8)
metal = blend(metal, cylinder(np.hypot(b, x-7), a, 28.6, -20, -3), 4)
core = blend(core, cylinder(np.hypot(b, x-7), a, 17, -44, 10), 4)
metal = np.maximum(metal, a+3)
# Flat ID land, two tapped lands and the bracket lug face the inlet.
land = np.maximum(abs(.64*y-.768*z)-18, abs(.768*y+.64*z-53)-9)
metal = blend(metal, np.maximum(land, np.maximum(x-24, 5-x)), 2.4)
for py, pz, width in [(4, 52, 12), (-49, 42, 10)]:
    dist = np.hypot(y-py, z-pz)
    metal = blend(metal, cylinder(dist, x, width, 8, 30), 3)
    core = blend(core, cylinder(dist, x, 2.25, 7, 40), 1)
metal = blend(metal, np.maximum(abs(x+6)-11, np.hypot(y-4, z+63)-10), 4)
metal = np.maximum(metal, -24-x)
core = np.minimum(core, cylinder(r, x, 49.6, -36, -13.65))
core = np.minimum(core, cylinder(r, x, 51.6, -21.7, -18.25))
field = np.maximum(metal, -core)
write_mesh("export/compressor.raw", metal, core, field, origin+[224,302,300], pitch,
           darkness=.52, reduce=.68)
