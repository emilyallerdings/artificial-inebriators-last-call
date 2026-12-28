import cache.*; import cache.definitions.*; import cache.definitions.converters.ObjectToModelConverter; import cache.loaders.*;
import com.displee.cache.CacheLibrary; import controllers.worldRenderer.entities.*; import models.DebugOptionsModel; import models.scene.*;
import java.io.*; import java.nio.*; import java.util.*;
public class Dump {
  static DataOutputStream faces; static PrintWriter ents; static long n=0; static TreeSet<Integer> ids=new TreeSet<>();
  static ByteBuffer b=ByteBuffer.allocate(76).order(ByteOrder.LITTLE_ENDIAN);
  static void face(int[] p,int c1,int c2,int c3,int alpha,int tex,float[] uv,int u) throws IOException {
    b.clear(); for(int v:p)b.putInt(v); b.putShort((short)c1).putShort((short)c2).putShort((short)c3).putShort((short)tex).putInt(alpha);
    for(int i=0;i<6;i++)b.putFloat(uv==null?0f:uv[u+i]); b.putInt(0); faces.write(b.array(),0,76); n++; }
  static void ent(Entity e,int z,int X,int Y,int slot) throws IOException {
    if(!(e instanceof StaticObject))return; StaticObject s=(StaticObject)e; Model m=s.getModel(); ModelDefinition d=m.getModelDefinition();
    int ox=X*128+m.getRenderOffsetX(), oz=Y*128+m.getRenderOffsetZ(), h=s.getHeight(); long a=n;
    int[] vx=m.getVertexPositionsX(),vy=m.getVertexPositionsY(),vz=m.getVertexPositionsZ();
    int[] A=d.getFaceVertexIndices1(),B=d.getFaceVertexIndices2(),C=d.getFaceVertexIndices3(); byte[] al=d.getFaceAlphas(); short[] ft=d.getFaceTextures(); float[] uv=d.getFaceTextureUVCoordinates();
    for(int i=0;i<d.getFaceCount();i++){ int c1=m.getFaceColors1()[i],c2=m.getFaceColors2()[i],c3=m.getFaceColors3()[i]; if(c3==-2)continue; if(c3==-1){c2=c1;c3=c1;}
      int t=ft==null?-1:ft[i]; int alpha=(al!=null&&t==-1)?al[i]&255:0;
      face(new int[]{vx[A[i]]+ox,vy[A[i]]+h,vz[A[i]]+oz,vx[B[i]]+ox,vy[B[i]]+h,vz[B[i]]+oz,vx[C[i]]+ox,vy[C[i]]+h,vz[C[i]]+oz},c1,c2,c3,alpha,t,uv,uv==null?0:i*6); }
    int id=s.getObjectDefinition().getId(); ids.add(id);
    ents.println("o\t"+z+"\t"+X+"\t"+Y+"\t"+slot+"\t"+id+"\t"+s.getType()+"\t"+ox+"\t"+h+"\t"+oz+"\t"+a+"\t"+(n-a)); }
  public static void main(String[] a) throws Exception {
    String dir=a[0]; CacheLibrary lib=new CacheLibrary(dir+"/cache",false,null); XteaManager x=new XteaManager(dir); ParamsManager pm=new ParamsManager(); pm.loadFromPath(dir);
    RegionLoader rl=new RegionLoader(lib,pm); LocationsLoader ll=new LocationsLoader(lib,x); ObjectLoader ol=new ObjectLoader(lib); 
    java.lang.reflect.Field cf=null; for(var f:ThreadsafeLazyLoader.class.getDeclaredFields())if(Map.class.isAssignableFrom(f.getType()))cf=f; cf.setAccessible(true); @SuppressWarnings("unchecked") Map<Object,Object> cm=(Map<Object,Object>)cf.get(ol);
    for(String l:java.nio.file.Files.readAllLines(java.nio.file.Path.of(a[6]))){String[] q=l.split("\t"); int id=Integer.parseInt(q[0]); cm.put(id,ol.load(id,HexFormat.of().parseHex(q[1])));}
    DebugOptionsModel dm=new DebugOptionsModel();
    SceneRegionBuilder sb=new SceneRegionBuilder(rl,ll,ol,new UnderlayLoader(lib),new OverlayLoader(lib),new ObjectToModelConverter(new ModelLoader(lib),dm));
    faces=new DataOutputStream(new BufferedOutputStream(new FileOutputStream(a[1]+"/faces.bin"),1<<20)); ents=new PrintWriter(new BufferedWriter(new FileWriter(a[1]+"/ents.tsv"))); PrintWriter tl=new PrintWriter(new BufferedWriter(new FileWriter(a[1]+"/tiles.tsv")));
    int X0=Integer.parseInt(a[2]),X1=Integer.parseInt(a[3]),Y0=Integer.parseInt(a[4]),Y1=Integer.parseInt(a[5]);
    for(int rx=X0;rx<=X1;rx++)for(int ry=Y0;ry<=Y1;ry++){ SceneRegion r=sb.loadRegion(rx<<8|ry); if(r==null){System.out.println("none "+rx+" "+ry);continue;} RegionDefinition rd=rl.get(rx<<8|ry); System.out.println(rx+" "+ry+" "+r.getLocationsDefinition().getLocations().size());
      for(int z=0;z<4;z++)for(int i=0;i<64;i++)for(int j=0;j<64;j++){ int X=(rx-X0)*64+i,Y=(ry-Y0)*64+j; RegionDefinition.Tile q=rd.getTiles()[z][i][j]; tl.println(z+"\t"+X+"\t"+Y+"\t"+q.getHeight()+"\t"+q.getSettings()+"\t"+q.getOverlayId()+"\t"+q.getUnderlayId());
        SceneTile t=r.getTiles()[z][i][j]; if(t==null)continue; long s=n; int bx=X*128,by=Y*128; TilePaint p=t.getTilePaint(); int ot=t.getOverlayDefinition()==null?-1:t.getOverlayDefinition().getTexture(), rgb=t.getOverlayDefinition()==null?-1:t.getOverlayDefinition().getRgbColor();
        if(p!=null&&p.getNeColor()!=12345678){ int A=p.getSwHeight(),B=p.getSeHeight(),C=p.getNeHeight(),D=p.getNwHeight();
          face(new int[]{bx+128,C,by+128,bx,D,by+128,bx+128,B,by},p.getNeColor(),p.getNwColor(),p.getSeColor(),0,p.getTexture(),new float[]{1,1,0,1,1,0},0);
          face(new int[]{bx,A,by,bx+128,B,by,bx,D,by+128},p.getSwColor(),p.getSeColor(),p.getNwColor(),0,p.getTexture(),new float[]{0,0,1,0,0,1},0);} 
        TileModel m=t.getTileModel(); if(m!=null){ int[] P=m.getVertexX(),Q=m.getVertexY(),R=m.getVertexZ(); for(int f=0;f<m.getFaceX().length;f++){ if(m.getTriangleColorA()[f]==12345678)continue; int k=m.getFaceX()[f],l=m.getFaceY()[f],o=m.getFaceZ()[f];
          face(new int[]{P[k]+bx,Q[k],R[k]+by,P[l]+bx,Q[l],R[l]+by,P[o]+bx,Q[o],R[o]+by},m.getTriangleColorA()[f],m.getTriangleColorB()[f],m.getTriangleColorC()[f],0,m.getTriangleTextureId()==null?-1:m.getTriangleTextureId()[f],new float[]{P[k]/128f,R[k]/128f,P[l]/128f,R[l]/128f,P[o]/128f,R[o]/128f},0);} }
        if(n>s)ents.println("t\t"+z+"\t"+X+"\t"+Y+"\t0\t"+ot+"\t"+rgb+"\t"+bx+"\t0\t"+by+"\t"+s+"\t"+(n-s));
        WallObject w=t.getWall(); if(w!=null){ent(w.getEntity(),z,X,Y,1);ent(w.getEntity2(),z,X,Y,2);} if(t.getFloorDecoration()!=null)ent(t.getFloorDecoration().getEntity(),z,X,Y,3);
        if(t.getWallDecoration()!=null){ent(t.getWallDecoration().getEntity(),z,X,Y,4);ent(t.getWallDecoration().getEntity2(),z,X,Y,5);} for(GameObject g:t.getGameObjects())ent(g.getEntity(),z,X,Y,6); } }
    PrintWriter o=new PrintWriter(new FileWriter(a[1]+"/objects.tsv")); for(int id:ids){ObjectDefinition d=ol.get(id); o.println(id+"\t"+d.getName()+"\t"+d.getInteractType()+"\t"+d.getSizeX()+"\t"+d.getSizeY()+"\t"+d.getContouredGround()+"\t"+d.getMergeNormals()+"\t"+d.getAnimationID()+"\t"+d.getBlocksProjectile()+"\t"+d.isHollow()+"\t"+Arrays.toString(d.getActions()));} 
    PrintWriter pw=new PrintWriter(new FileWriter(a[1]+"/palette.txt")); for(int c:new cache.utils.ColorPalette(1.0).getColorPalette())pw.println(c&0xffffff);
    TextureLoader tx=new TextureLoader(lib); PrintWriter q=new PrintWriter(new FileWriter(a[1]+"/textures.tsv")); for(TextureDefinition d:tx.getAll())if(d!=null)q.println(d.getId()+"\t"+d.getField1777()+"\t"+d.getField1778()+"\t"+d.getField1782()+"\t"+d.getField1783());
    for(Closeable c:new Closeable[]{faces,ents,tl,o,pw,q})c.close(); System.out.println(n+" faces"); System.exit(0); } }
