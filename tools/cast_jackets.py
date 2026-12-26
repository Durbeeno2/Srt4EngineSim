"""Front and rear of the 2.4 turbo block. Owner bare long-block photos, Mopar
PL 2.4 turbo cylinder-block/bedplate plate and Group 11 rear connections.
Centres of accessories, rail and ports constrained by the installed model.
Draft, rib sections, drill depths and indicator angle estimated. MM, in the
factory build frame. Requires numpy and fast-simplification 0.2 for offline
decimation. Run from root then tools/pack_cast.gd -- jackets.
"""
import numpy as np
from cast_mesh import write_mesh

pitch = 1.45


def smooth(t):
    t = np.clip(t,0,1)
    return t*t*(3-2*t)


def span(y):
    return 103-20*smooth((y-19)/81)


def join(a,b,k):
    a[:] = np.minimum(a,b)-np.maximum(k-np.abs(a-b),0)**2/(4*k)


for front in (True,False):
    # Keep the original sample phase on the jacket. Include the inboard
    # end of the transfer pocket and the outside of the inlet casting.
    shape = (307,165,99 if front else 68)
    origin = np.array([-221.6,-6.8,-152.45 if front else 48.4])
    X,Y,Z = np.ix_(*[origin[i]+np.arange(n,dtype='f')*pitch for i,n in enumerate(shape)])
    D = -Z if front else Z
    base = span(Y)
    jacket = smooth((Y-29)/70)*smooth((227-Y)/18)
    lobe = np.sin(X*np.pi/96)**2
    wall = base+8.4+(6.3*lobe-1.9)*jacket
    wall = wall + 1.9*np.cos(X*np.pi/96)**12*smooth((72-Y)/48)
    if not front:
        # Registered bare EDV block. The two rear core plugs stand on
        # wide depressed bays. Retain the deck, end webs, and the ribs
        # between cylinders. The centre of each bay is at Z 64-68,
        # compared to Z 80-88 at the ribs. Fitting pads below use the
        # same scan and PL 9-148 Fig. 103, 11-12/13 Figs. 21 and 24.
        recess = smooth((46-np.minimum(abs(X-144),abs(X+48)))/18)
        recess = recess*smooth((Y-46)/34)*smooth((219-Y)/20)
        base = base+(54.5-base)*recess
        wall = wall+(65.0-wall)*recess
    metal = np.maximum(D-wall,base-D)
    core = np.full(shape,99,dtype='f')
    # Continuous deck and split rails. Cast ledges above the jacket pockets.
    for y,depth,h in [(4,13,4),(218,13,6)]:
        join(metal,np.maximum(abs(Y-y)-h,np.abs(D-base-depth*.5)-depth*.5),3)
    join(metal,np.hypot(Y-13,D-base-9)-3.1,2)
    for x in [-201,-97,0,96,201]:
        fade = smooth((Y-20)/68)
        width = 4.4+3*fade+4*smooth((Y-198)/23)
        dx = abs(X-x+(1-fade)*(6 if x>0 else -6))
        rib = np.maximum(dx-width+0.23*(D-base-10),D-base-6-12*fade)
        join(metal,np.maximum(np.maximum(rib,base+2-D),10-Y),5)
    # Measured cup centres and face depths in the registered block.
    # Keep the final machined counterbores in BlockHead so the ring
    # thickness and shoulder are independent of the casting LOD.
    plugs = [(-144.4,140,84.2),(144,140,83.8)] if front else [(-48,140,78),(144,140,74)]
    # The upper and lower halves of the side wall have different draft.
    # Shallow shelves frame the paired recessed areas by the centre web.
    for x in [-145,-48,48,145]:
        dx = X-x
        ledge = np.maximum(np.abs(dx)-39,np.abs(Y-208+dx**2*.003)-4)
        join(metal,np.maximum(ledge,abs(D-92)-5),4)
        dx = X-x+np.clip(50-Y,0,45)*.1
        toe = np.hypot(dx/1.12,np.maximum(Y-31,0))-10
        join(metal,np.maximum(toe,abs(D-base-8)-5),4)
    if front:
        # Pump inlet, steering bracket, indicator stay, manifold support and
        # accessory lands. The 155 mm station receives the stamped retainer.
        bosses = [(-183,199,103),(-159,79,span(79)+20),(-108,149,111),
                  (-123,204,106),(-2,195,106),(0,96,105),(173,209,108),
                  (190,157,108),(-89,89,106),(179,42,119)]
        # PL 14-30/31 Figs 14,17,19. A through socket below the starter,
        # on the axis of the eighth counterweight, with a blind lug above.
        ckp = np.hypot(X-179,Y-19)
        land = np.hypot(X-179,np.maximum(0,np.maximum(19-Y,Y-42)))
        join(metal,np.maximum(land-13.0+(D-119)*.14,abs(D-112)-7),2.5)
        core[:] = np.minimum(core,ckp-9.87-np.maximum(D-117.8,0)*.46)
        # The return tube seats in the cast boss, behind the machined
        # pump face. Its bore turns into the chamber ahead of the tube tip.
        socket = np.hypot(Y-125,D-123)
        join(metal,np.maximum(abs(X+194)-12,np.hypot(Y-125,D-106)-22),6)
        join(metal,np.maximum(abs(X+195)-11,socket-24.5),4)
        core[:] = np.minimum(core,np.maximum(socket-15.55,np.maximum(-201.1-X,X+179)))
        core[:] = np.minimum(core,np.maximum(socket-20.55-(X+200)*.12,np.maximum(-199.9-X,X+179)))
        throat = np.hypot(Y-125+(123-D)*.94,D-np.clip(D,108,123))
        core[:] = np.minimum(core,np.maximum(throat-10,abs(X+202.3)-2.5))
        join(metal,np.maximum(np.abs(D-base-8)-7,np.maximum(
            abs(X-183-(Y-75)*.22)-6,abs(Y-80)-55)),5)
        # VIN S Group 7 Figs. 24-25 and PL turbo Fig. 50. The first
        # 9 mm are machined into the end web by BlockHead. The back of
        # the impeller bowl and the crankward tongue cross the jacket's
        # inner surface. Keep them intact when trimming the skirt below.
        cavity = np.hypot(Y-92,D-90)
        t = np.clip((90-D)/51,0,1)
        tongue = np.hypot(D-90+51*t,Y-92+6*t)
        bowl = np.minimum(cavity-41.5,tongue-17)
        for depth,y in [(133,102),(129,74),(87,49),(33,68)]:
            boss = np.hypot(Y-y,D-depth)
            bowl = np.minimum(bowl,boss-8.3)
            core[:] = np.minimum(core,np.maximum(boss-3.85,X+198.7))
        support = np.maximum(abs(X+200.9)-5.3,bowl)
        join(metal,support,3)
        # Estimated draft and fillet. Leave a back wall between the vanes
        # and #1 liner. The side throat above is the only inlet.
        pocket = np.minimum(cavity-31.85,tongue-6.0-6*(1-t))
        core[:] = np.minimum(core,np.maximum(pocket,X+199.8+.32*np.maximum(pocket+3,0)))
        # Diagonal guide bed. Its centreline is continuous down into the
        # crankcase. The bottom of the guide is above the crank parting line.
        slope=.42
        along=(Y+slope*(D-92))/np.hypot(1,slope)
        radial=np.hypot(X+13,(D-92-Y*slope)/np.hypot(1,slope))
        boss = np.maximum(radial-10.5+0.10*(along-65),np.abs(along-42.54)-22.54)
        join(metal,boss,4)
        core[:]=np.minimum(core,radial-5.45)
    else:
        bosses = [(-178,207,103),(-128,199,103),(-194,87,span(87)+16),
                  (-136,87,span(87)+16),(-194,25,span(25)+10)]
        # Registered EDV block, three spotfaces on the crankcase split
        # rail. Preserve the blind backs. PL 3-8 Fig. 17 and 11-8 Fig. 11
        # locate the carrier and feed stay here. See MANIFOLD_SUPPORTS.md.
        for x,y,depth in [(-8.8,15.3,125.7),(73,14.8,129),(134.4,15.3,129)]:
            r=np.hypot(X-x,Y-y)
            root=np.maximum(r-12.1+.11*(D-depth),np.maximum(D-depth,104-D))
            join(metal,root,3)
            drill=np.maximum(r-5.65-np.maximum(D-depth+1.1,0)*.62,
                             depth-20.6-D+.36*r)
            core[:]=np.minimum(core,drill)
        # Triangular webs along the bellhousing edge and alternator mount.
        for x,y,rate in [(172,58,.37),(-163,60,-.97)]:
            dx=abs(X-x-rate*(Y-y))
            join(metal,np.maximum(np.maximum(dx-5,abs(Y-y)-32),abs(D-base-10)-5),5)
    for x,y,depth in bosses:
        r = np.hypot(X-x,Y-y)
        back = span(y)+0.5
        root = np.maximum(r-10.7+0.18*(D-depth),np.maximum(D-depth,back-D))
        join(metal,root,4.2)
        # Lead-in chamfer, straight tap and drill point. Do not punch through
        # the inside of the jacket for accessory holes.
        drill = np.maximum(r-4.6-np.maximum(D-depth+1.9,0)*.82,
                           max(back+2,depth-18)-D+.44*r)
        core[:] = np.minimum(core,drill)
    metal[:] = np.maximum(metal,np.maximum(abs(X)-215,np.maximum(-Y,Y-224.15)))
    if front:
        # Mill the two joined lands after blending the reinforcing ribs.
        metal[:] = np.maximum(metal,np.minimum(D-119,14-land))
        metal[:] = np.maximum(metal,np.minimum(base-D,support))
        # Seat the procedural timing web without a second coplanar skin.
        metal[:] = np.maximum(metal,np.minimum(-206.15-X, np.minimum(bowl-4,socket-26)))
    else:
        metal[:] = np.maximum(metal,base-D)
    for x,y,seat in plugs:
        r = np.hypot(X-x,Y-y)
        # Blend the depressed shell into the existing webs. Retain a
        # closed back behind the cups and a neck for the turned rings.
        weight = smooth((r-23)/17)
        depth = (seat-7)*(1-weight)+(base+11)*weight
        pocket = np.maximum(D-depth,depth-11-D)
        join(metal,np.maximum(pocket,r-39),2.3)
        # Keep the adjacent upper accessory tap outside the cutting tool.
        # A concentric 33 mm spotface would break through the boss wall.
        clearance = np.hypot(X+108,Y-149)-11.9 if front and x<0 else 99
        metal[:] = np.maximum(metal, np.minimum(D-depth,np.minimum(33-r,clearance)))
        core[:] = np.minimum(core,np.maximum(r-16.1,seat-11-D))
    if not front:
        # PL 3 Fig. 17. Upper carrier seat and the installed stud below
        # the turbo oil port. Include metal behind both blind sockets.
        for x,depth,drill in [(-113,102.5,16.5),(-17,110.7,27.5)]:
            radial=np.hypot(X-x,Y-57)
            pad=np.maximum(radial-11.9+.12*(D-depth),np.maximum(D-depth,depth-drill-5-D))
            join(metal,pad,3)
            metal[:]=np.maximum(metal,np.minimum(D-depth,12.3-radial))
            core[:]=np.minimum(core,np.maximum(radial-5.65-.5*np.maximum(D-depth+1,0),
                                               depth-drill-D+.28*radial))
        # Recessed faces for turbo oil feed, turbo water supply, oil
        # pressure switch and oil cooler coolant fitting. Preserve their
        # bores behind the cast edge of the neighbouring core plug.
        for x,y,depth,r,seat,feed in [(-24,92.5,81,9.15,12.5,3.6),(144,180.5,73,9.15,12.5,5.1),
                                      (163,92,82,9.15,15.1,3.6),(-73.4,112,84,9.15,13.7,5.5)]:
            radial=np.hypot(X-x,Y-y)
            pad=np.maximum(radial-seat+.10*(D-depth),np.maximum(D-depth,base+.7-D))
            join(metal,pad,3)
            metal[:]=np.maximum(metal,np.minimum(D-depth,seat+.45-radial))
            # Keep the smaller fluid passage behind the fitting seat.
            # Hidden shoulder depths are fitted, not drilling dimensions.
            socket=np.maximum(radial-r-.5*np.maximum(D-depth+1,0),depth-14.5-D)
            passage=radial-feed
            if feed==3.6:  # stop the gallery tappings inside the iron
                passage=np.maximum(passage,depth-22-D)
            core[:]=np.minimum(core,np.minimum(socket,passage))
        # Oil drain nipple slopes up and aft out of the crankcase.
        # The fitted axis through the exposed stub is 41.5 deg from Y.
        tilt=np.deg2rad(41.5)
        c,s=np.cos(tilt),np.sin(tilt)
        along=(Y-48)*c+(D-113.3)*s
        radial=np.hypot(X-114,(D-113.3)*c-(Y-48)*s)
        foot=np.maximum(radial-16.5+.1*along,np.maximum(along,base+.25-D))
        join(metal,foot,3)
        metal[:]=np.maximum(metal,np.minimum(along,16.5-radial))
        core[:]=np.minimum(core,radial-8.95)
    key = 'intake_wall' if front else 'exhaust_wall'
    write_mesh('export/'+key+'.raw',metal,core,np.maximum(metal,-core),origin,pitch,.78,.84)
