import com.displee.cache.CacheLibrary; import cache.loaders.*; import cache.definitions.*; import java.io.*; import java.nio.*; import java.util.*;
/** The animation of an object: Moves <cache> <fixed.txt> <object, or s and an effect> <sequence> <out>, one model only.
    Lines: ticks of 20 ms per frame; corners of the faces; their colours as numbers in the palette; then for the model at rest and every frame a line with the places of its points and one with the transparency (0-255) of its faces. */
public class Moves {
  static int smart(ByteBuffer b){ int p=b.get(b.position())&255; return p<128?(b.get()&255)-64:(b.getShort()&0xffff)-49152; }
  static int[][] v; static int[] alpha; static int ox,oy,oz;
  static void move(int type,int[] labels,int[][] pg,int[][] fg,int x,int y,int z){
    if(type==5){ for(int k:labels)if(k<fg.length&&fg[k]!=null)for(int f:fg[k])alpha[f]=Math.max(0,Math.min(255,alpha[f]+x*8)); return; }
    if(type==0){ int n=0; ox=oy=oz=0; for(int k:labels)if(k<pg.length&&pg[k]!=null)for(int p:pg[k]){ox+=v[0][p];oy+=v[1][p];oz+=v[2][p];n++;} if(n>0){ox=ox/n+x;oy=oy/n+y;oz=oz/n+z;}else{ox=x;oy=y;oz=z;} return; }
    if(type>3)throw new RuntimeException("moves in a way of type "+type);
    for(int k:labels)if(k<pg.length&&pg[k]!=null)for(int p:pg[k]){ int a=v[0][p],b=v[1][p],c=v[2][p];
      if(type==1){a+=x;b+=y;c+=z;} else { a-=ox;b-=oy;c-=oz;
        if(type==3){a=a*x/128;b=b*y/128;c=c*z/128;} else { int s,o,t; 
          t=(z&255)*8; if(t!=0){s=sin(t);o=cos(t);int q=(b*s+a*o)>>16;b=(b*o-a*s)>>16;a=q;}
          t=(x&255)*8; if(t!=0){s=sin(t);o=cos(t);int q=(b*o-c*s)>>16;c=(b*s+c*o)>>16;b=q;}
          t=(y&255)*8; if(t!=0){s=sin(t);o=cos(t);int q=(c*s+a*o)>>16;c=(c*o-a*s)>>16;a=q;} }
        a+=ox;b+=oy;c+=oz; }
      v[0][p]=a;v[1][p]=b;v[2][p]=c; } }
  static int sin(int t){return (int)(65536*Math.sin(t*Math.PI/1024));} static int cos(int t){return (int)(65536*Math.cos(t*Math.PI/1024));}
  static int[][] groups(int[] of){ int n=Arrays.stream(of).max().getAsInt()+1; int[][] g=new int[n][]; for(int k=0;k<n;k++){int q=k;g[k]=java.util.stream.IntStream.range(0,of.length).filter(i->of[i]==q).toArray();} return g; }
  public static void main(String[] a) throws Exception { CacheLibrary l=new CacheLibrary(a[0]+"/cache",false,null); boolean spot=a[2].startsWith("s"); int id=Integer.parseInt(spot?a[2].substring(1):a[2]);
    ByteBuffer s=ByteBuffer.wrap(l.data(2,12,Integer.parseInt(a[3]))); int[] time=null,frame=null;
    for(int op;(op=s.get()&255)!=0;){ if(op==2)s.getShort(); else if(op==1){int n=s.getShort();time=new int[n];frame=new int[n];for(int i=0;i<n;i++)time[i]=s.getShort();for(int i=0;i<n;i++)frame[i]=s.getShort()&0xffff;for(int i=0;i<n;i++)frame[i]|=(s.getShort()&0xffff)<<16;} else throw new Exception("sequence has "+op); }
    int model=-1; int[] by={128,128,128}; short[] find={},put={};
    if(spot){ ByteBuffer q=ByteBuffer.wrap(l.data(2,13,id)); for(int op;(op=q.get()&255)!=0;){ if(op==1)model=q.getShort()&0xffff; else if(op==2)q.getShort(); else if(op==4)by[0]=by[2]=q.getShort(); else if(op==5)by[1]=q.getShort(); else if(op==7||op==8)q.get(); else if(op==40){int n=q.get();find=new short[n];put=new short[n];for(int i=0;i<n;i++){find[i]=q.getShort();put[i]=q.getShort();}} else throw new Exception("effect has "+op); } }
    else { ObjectDefinition d=null; ObjectLoader ol=new ObjectLoader(l); for(String q:java.nio.file.Files.readAllLines(java.nio.file.Path.of(a[1])))if(q.startsWith(id+"\t"))d=ol.load(id,HexFormat.of().parseHex(q.split("\t")[1])); model=d.getModelIds()[0]; by=new int[]{d.getModelSizeX(),d.getModelSizeHeight(),d.getModelSizeY()}; if(d.getRecolorToFind()!=null){find=d.getRecolorToFind();put=d.getRecolorToReplace();} }
    ModelDefinition m=new ModelLoader(l).get(model); var vg=ModelDefinition.class.getDeclaredField("vertexGroups"); vg.setAccessible(true); int[][] pg=(int[][])vg.get(m); if(pg==null&&m.getVertexSkins()!=null)pg=groups(m.getVertexSkins()); System.out.println("point groups "+(pg==null?"none":""+pg.length)); if(pg==null)pg=new int[0][];
    int[][] fg=m.getFaceSkins()==null?new int[0][]:groups(m.getFaceSkins()); int nf=m.getFaceCount();
    int[][] rest={m.getVertexPositionsX().clone(),m.getVertexPositionsY().clone(),m.getVertexPositionsZ().clone()}; for(int i=0;i<3;i++)for(int k=0;k<rest[i].length;k++)rest[i][k]=rest[i][k]*by[i]/128;
    int[] ra=new int[nf]; if(m.getFaceAlphas()!=null)for(int i=0;i<nf;i++)ra[i]=m.getFaceAlphas()[i]&255;
    PrintWriter o=new PrintWriter(a[4]); o.println(join(time)); int[] c=new int[nf*3]; for(int i=0;i<nf;i++){c[i*3]=m.getFaceVertexIndices1()[i];c[i*3+1]=m.getFaceVertexIndices2()[i];c[i*3+2]=m.getFaceVertexIndices3()[i];} o.println(join(c)); int[] paint=new int[nf]; for(int i=0;i<nf;i++){short p=m.getFaceColors()[i]; for(int k=0;k<find.length;k++)if(p==find[k]){p=put[k];break;} paint[i]=p&0xffff;} o.println(join(paint));
    v=rest; alpha=ra; out(o); TreeSet<Integer> seen=new TreeSet<>();
    for(int f:frame){ v=new int[][]{rest[0].clone(),rest[1].clone(),rest[2].clone()}; alpha=ra.clone();
      ByteBuffer b=ByteBuffer.wrap(l.data(0,f>>>16,f&0xffff)); int map=b.getShort()&0xffff, n=b.get()&255; ByteBuffer q=ByteBuffer.wrap(l.data(1,map,0)); int k=q.get()&255; int[] type=new int[k]; for(int i=0;i<k;i++)type[i]=q.get()&255; int[][] g=new int[k][]; for(int i=0;i<k;i++)g[i]=new int[q.get()&255]; for(int[] x:g)for(int i=0;i<x.length;i++)x[i]=q.get()&255;
      byte[] flags=new byte[n]; b.get(flags); int last=-1; ox=oy=oz=0;
      for(int i=0;i<n;i++){ int t=type[i], w=flags[i]; if(w==0)continue; if(t!=0)for(int j=i-1;j>last;j--)if(type[j]==0){move(0,g[j],pg,fg,0,0,0);break;}
        int e=t==3?128:0, x=(w&1)!=0?smart(b):e, y=(w&2)!=0?smart(b):e, z=(w&4)!=0?smart(b):e; seen.add(t); move(t,g[i],pg,fg,x,y,z); last=i; }
      if(b.hasRemaining())throw new Exception("left over "+b.remaining()); out(o); }
    o.close(); System.out.println(frame.length+" frames, "+nf+" faces, kinds of moves "+seen); System.exit(0); }
  static void out(PrintWriter o){ int[] p=new int[v[0].length*3]; for(int i=0;i<v[0].length;i++)for(int k=0;k<3;k++)p[i*3+k]=v[k][i]; o.println(join(p)); o.println(join(alpha)); }
  static String join(int[] v){ StringJoiner j=new StringJoiner("\t"); for(int x:v)j.add(""+x); return j.toString(); } }
