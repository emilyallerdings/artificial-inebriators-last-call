import com.displee.cache.CacheLibrary;
public class Defs{ public static void main(String[] a)throws Exception{ var ar=new CacheLibrary(a[0]+"/cache",false,null).index(2).archive(6); var o=new java.io.PrintWriter(a[1]); for(int id:ar.fileIds()){byte[] d=ar.file(id).getData(); if(d==null)continue; o.println("D\t"+id+"\t1\t"+java.util.HexFormat.of().formatHex(d));} o.close(); System.exit(0);} }
