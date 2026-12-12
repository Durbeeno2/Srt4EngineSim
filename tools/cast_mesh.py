"""Offline indexed surface nets for the ported castings. Units in mm."""
from pathlib import Path
import numpy as np


def write_mesh(filename,metal,core,field,origin,pitch,darkness=1.0,reduce=0):
    shape=field.shape
    # Resolve saddles at the voxel scale, closing sub-grid gaps in the metal.
    for _ in range(5):
        for i in range(3):
            j=(i+1)%3
            a=field<0
            b=np.roll(a,1,i)
            c=np.roll(a,1,j)
            saddle=(a==np.roll(b,1,j)) & (a!=b) & (a!=c)
            mask=saddle|np.roll(saddle,-1,i)|np.roll(saddle,-1,j)|np.roll(np.roll(saddle,-1,i),-1,j)
            field[mask]=np.minimum(field[mask],-0.35)
    assert not any((edge < 0).any() for a in range(3) for edge in np.take(field,[0,-1],axis=a))

    # Place one vertex per mixed cell at the centroid of its signed edge cuts.
    sums=np.zeros(shape+(3,),dtype='f')
    cnt=np.zeros(shape,dtype=np.uint8)
    quads=[]
    for a in range(3):
        b,c=(a+1)%3,(a+2)%3
        v=field
        w=np.roll(v,-1,axis=a)
        ix=np.array(np.where((v<0)!=(w<0))).T
        sel=tuple(ix.T)
        p=ix.astype('f')
        p[:,a]+=v[sel]/(v[sel]-w[sel])
        corners=[]
        for db,dc in [(0,0),(1,0),(1,1),(0,1)]:
            q=ix.copy()
            q[:,b]-=db
            q[:,c]-=dc
            k=tuple(q.T)
            sums[k]+=p
            cnt[k]+=1
            corners.append(np.ravel_multi_index(k,shape))
        q=np.array(corners).T
        # Clockwise front faces in Godot.
        q[v[sel]<0]=q[v[sel]<0,::-1]
        quads.append(q)
    used=cnt>0
    verts=sums[used]/cnt[used,None]*pitch+origin
    faces=(used.ravel().cumsum()-1)[np.vstack(quads)][:,[0,1,2,0,2,3]].reshape(-1,3)
    shade=(np.abs(core[used])<np.abs(metal[used])).astype('f')
    if reduce:
        import fast_simplification
        v2,f2=fast_simplification.simplify(verts,faces,target_reduction=reduce,agg=5)
        # Transfer the cavity mask in field coordinates after simplification.
        sample=tuple(np.rint((v2-origin)/pitch).astype(int).T)
        shade=(np.abs(core[sample])<np.abs(metal[sample])).astype('f')
        verts,faces=v2,f2.astype('i8')
    edges=np.sort(np.concatenate([faces[:,[0,1]],faces[:,[1,2]],faces[:,[2,0]]]),axis=1)
    counts=np.unique(edges[:,0]*len(verts)+edges[:,1],return_counts=True)[1]
    assert np.all(counts==2),np.unique(counts,return_counts=True)

    with Path(filename).open('wb') as f:
        np.array([len(verts),faces.size],'<u4').tofile(f)
        (verts/1000).astype('<f4').tofile(f)
        faces.astype('<i4').tofile(f)
        (shade*darkness).astype('<f4').tofile(f)
    print(len(verts),'vertices',len(faces),'triangles, closed edges')
