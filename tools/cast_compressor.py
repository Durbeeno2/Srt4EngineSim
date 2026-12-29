"""Cold casting. Run from the project root, then pack_cast.gd -- compressor.
TD04LR cover with the three-bolt bypass. The backplate ring, inlet, outlet, bypass
seat, bracket bosses, fitting bosses and label pad are measured in five photos of the
loose turbocharger (cameras solved on the manifold flange, about 2-3 mm).
Coordinates relative to the compressor wheel datum in mm. The unseen diffuser
and scroll section are illustrative. Use the same port axes as turbo.gd.
"""
from cast_mesh import write_mesh
import numpy as np

pitch = .84
origin = np.array([-37.37, -114.32, -86.47], dtype="f")
shape = (114, 232, 202)
x, y, z = np.ix_(*(a + np.arange(n, dtype='f') * pitch for a, n in zip(origin, shape)))
r = np.hypot(y, z)


def blend(a, b, k):
    return np.minimum(a, b) - np.maximum(k - np.abs(a-b), 0)**2 / (4*k)


def cylinder(radial, axial, radius, start, end):
    return np.maximum(radial-radius, np.maximum(start-axial, axial-end))


def rod(p, d, radius, start, end):
    d = np.array(d, float); d /= np.linalg.norm(d)
    s = (x-p[0])*d[0]+(y-p[1])*d[1]+(z-p[2])*d[2]
    q = np.sqrt(np.maximum((x-p[0])**2+(y-p[1])**2+(z-p[2])**2-s*s, 0))
    return cylinder(q, s, radius, start, end)


# The scroll starts below the rear, turns over the top toward the engine and grows
# into the discharge at the lower front. Outer section from the photo silhouettes.
turn = np.degrees(np.arctan2(z, y))                      # 0 up, +90 toward the firewall
at = [-180., -158., -135., -90., -45., 0., 45., 90., 135., 158., 180.]
section = np.interp(turn, at, [11., 17., 18.5, 15.6, 13.2, 11.2, 9.8, 8.6, 7.6, 7.4, 11.])
centre = np.interp(turn, at, [51., 53., 53., 52.6, 52.4, 52., 51.4, 50.4, 49.2, 49., 51.])
middle = 1+.3*(section-11)
metal = np.hypot(x-middle, r-centre) - section
metal = blend(metal, cylinder(r, x, 51.3, -31.7, -9), 5)
metal = blend(metal, cylinder(r, x, 47, -12, 11), 6)
metal = blend(metal, cylinder(r, x, 34.7, 5, 35.3), 7)
metal = np.minimum(metal, cylinder(r, x, 30.2, 30, 33.6))
core = np.hypot(x-middle, r-centre) - np.maximum(section-3.6, 3)
core = blend(core, cylinder(r, x, 44, -13, -5.5), 2)
# The compressor tips interpolate from r29 at x=-7.5 to r22.8 at x=14.
core = blend(core, r-np.maximum(24.6, 29.9-.288*(x+7.5)), 2)

# Discharge down and to the rear at 44 degrees, on its own tangent.
OUT = np.array([-5.6, -99., 13.9]); AX = np.array([0, -.72, .694])
u = AX[1]*(y-OUT[1])+AX[2]*(z-OUT[2])
v = -AX[2]*(y-OUT[1])+AX[1]*(z-OUT[2])
d = np.hypot(x-OUT[0], v)
metal = blend(metal, cylinder(d, u, 22.4+np.clip((-u-26)*.10, 0, 5), -66, -14), 9)
metal = np.minimum(metal, cylinder(d, u, 24.9, -20, -14))
core = blend(core, cylinder(d, u, 19.2, -58, 10), 5)

# Bypass chest between the discharge and the inlet, square to its valve seat.
SEAT = np.array([15.7, -56.4, -49.7]); N = np.array([-.055, -.6313, -.7736]); N /= np.linalg.norm(N)
a = (x-SEAT[0])*N[0]+(y-SEAT[1])*N[1]+(z-SEAT[2])*N[2]
E = np.array([1, 0, 0])-N*N[0]; E /= np.linalg.norm(E); H = np.cross(N, E)
p = (x-SEAT[0])*E[0]+(y-SEAT[1])*E[1]+(z-SEAT[2])*E[2]
q = (x-SEAT[0])*H[0]+(y-SEAT[1])*H[1]+(z-SEAT[2])*H[2]
# Cast flange: a 31 mm rim with an ear at each of the three screws.
rim = np.hypot(p, q)-31
for deg in (41.5, 167., 255.):
    c, t = np.cos(np.radians(deg)), np.sin(np.radians(deg))
    along, wide = p*c+q*t, abs(-p*t+q*c)
    lean = (31-7.4)/41.2; side = np.sqrt(1-lean**2)
    near, far = np.hypot(p, q)-31, np.hypot(along-41.2, wide)-7.4
    k = -lean*wide+side*along
    ear = np.where(k < 0, near, np.where(k > side*41.2, far, side*wide+lean*along-31))
    rim = np.minimum(rim, ear)
taper = np.clip((-a-9)/45, 0, 1)
chest = np.hypot(np.maximum(abs(p+2*(1-taper))-17+4*taper, 0), np.maximum(abs(q-1)-13, 0))-11
metal = blend(metal, np.maximum(chest, np.maximum(a+3, -a-54)), 8)
metal = blend(metal, np.maximum(rim, np.maximum(a+3, -11.5-a)), 3)
core = blend(core, cylinder(np.hypot(p, q), a, 17, -40, 10), 4)
metal = np.maximum(metal, a+3)

# Label pad over the scroll, facing up and toward the inlet.
PAD = np.array([-.5, 27.6, 47.7]); PN = np.array([.54, .84, -.06]); PN /= np.linalg.norm(PN)
P1 = np.array([25.5, -16.2, 1.8]); P1 -= PN*(P1@PN); P1 /= np.linalg.norm(P1); P2 = np.cross(PN, P1)
g = [(x-PAD[0])*w[0]+(y-PAD[1])*w[1]+(z-PAD[2])*w[2] for w in (P1, P2, PN)]
land = np.maximum(np.maximum(abs(g[0])-15.1, abs(g[1])-13.4), np.maximum(g[2], -g[2]-26))
metal = blend(metal, land, 2.4)
# Bosses: pressure tap beside the discharge, tap on the pad, both bracket lugs.
metal = blend(metal, rod((33.8, -65.2, -6.8), (1, 0, 0), 9.0, -29, -2.4), 4)
core = blend(core, rod((33.8, -65.2, -6.8), (1, 0, 0), 2.25, -37, 8), 1)
metal = blend(metal, rod((17.1, 6.4, 47.4), (1, 0, 0), 7.0, -20, -1.0), 4)
core = blend(core, rod((17.1, 6.4, 47.4), (1, 0, 0), 1.8, -20, 6), 1)
for at, length in (((-32.3, 52.0, -53.5), 26.5), ((-33.2, -13.3, -72.4), 20)):
    lug = rod(at, (1, 0, 0), 9.2, 0, length)
    metal = blend(metal, lug, 3)
    inward = np.array([0, -at[1], -at[2]])/np.hypot(at[1], at[2])
    rib = np.maximum(np.maximum(abs((y-at[1])*inward[2]-(z-at[2])*inward[1])-4.5, np.maximum(at[0]+4-x, x-at[0]-length+1)),
                     np.maximum(-((y-at[1])*inward[1]+(z-at[2])*inward[2]), (y-at[1])*inward[1]+(z-at[2])*inward[2]-22))
    metal = blend(metal, rib, 3)
    core = np.minimum(core, rod(at, (1, 0, 0), 3.3, -4, 15))
metal = np.maximum(metal, -34.7-x)
core = np.minimum(core, cylinder(r, x, 43.2, -46, -13.65))
core = np.minimum(core, cylinder(r, x, 45.4, -21.7, -18.25))
metal = np.maximum(metal, np.where(r < 53, -31.7-x, -99))
from scipy.ndimage import gaussian_filter
metal, core = gaussian_filter(metal, .75), gaussian_filter(core, .6)
field = np.maximum(metal, -core)
write_mesh("export/compressor.raw", metal, core, field, origin+[224,302,300], pitch,
           darkness=.52, reduce=.73)
