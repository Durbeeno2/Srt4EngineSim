// Offline voxel ray tracing. 4 mm cells in world space, padded for the longest ray.
using System;
using System.Numerics;
using System.IO;
using System.Threading.Tasks;

public class Visibility {
    const int W=240, L=W*W, N=80;
    static Vector3 Point(BinaryReader f) {
        return new Vector3(f.ReadSingle(),f.ReadSingle(),f.ReadSingle())*250f + new Vector3(120,88,168);
    }
    public static void Bake(string dir) {
        var solid=new byte[304*L];
        using(var f=new BinaryReader(File.OpenRead(Path.Combine(dir,"casters.bin")))){
            while(f.BaseStream.Position<f.BaseStream.Length){
                var a=Point(f);
                var b=Point(f);
                var c=Point(f);
                int steps=(int)(2*Math.Max(Vector3.Distance(a,b),Vector3.Distance(a,c)))+1;
                for(int i=0;i<=steps;i++){
                    var p=Vector3.Lerp(a,b,i/(float)steps);
                    var q=Vector3.Lerp(a,c,i/(float)steps);
                    int cols=(int)(2*Vector3.Distance(p,q))+1;
                    for(int j=0;j<=cols;j++){
                        var v=Vector3.Lerp(p,q,j/(float)cols);
                        int x=(int)v.X,y=(int)v.Y,z=(int)v.Z;
                        if(x>=0 && x<W && y>=0 && y<W && z>=0 && z<304) solid[x+W*y+L*z]=1;
                    }
                }
            }
        }
        // Fibonacci sphere, favour the upper hemisphere and nearby blockers.
        var offsets=new int[N*24];
        var weight=new float[N*24];
        for(int n=0;n<N;n++){
            double y=2.0*(n+.5)/N-1,r=Math.Sqrt(1-y*y),t=n*2.39996322973;
            for(int i=0;i<24;i++){
                double s=i+1;
                offsets[n*24+i]=(int)Math.Round(s*r*Math.Cos(t))+W*(int)Math.Round(s*y)+L*(int)Math.Round(s*r*Math.Sin(t));
                weight[n*24+i]=(float)((1+0.55*y)*(1-s/26.0));
            }
        }
        var field=new byte[192*192*256];
        Parallel.For(0,256,z=>{
            for(int y=0;y<192;y++)for(int x=0;x<192;x++){
                int a=x+24+(y+24)*W+(z+24)*L;
                float sum=0;
                for(int n=0;n<N*24;n+=24){
                    for(int i=n;i<n+24;i++){
                        if(solid[a+offsets[i]]!=0){sum+=weight[i];break;}
                    }
                }
                field[x+192*(y+192*z)]=(byte)Math.Round(255*(1-sum/N));
            }
        });
        File.WriteAllBytes(Path.Combine(dir,"visibility.raw"),field);
    }
}
