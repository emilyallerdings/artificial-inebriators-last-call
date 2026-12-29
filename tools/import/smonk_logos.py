"""The three pictures one of which bounces about on the 360 noscoper's screen during Smonk: takes away the white around them, not the white in them.
  python smonk_logos.py <folder with af.png, cat.png, cod420.png>        (needs ffmpeg; run it in the project's folder)
What can be reached from the edge is the backdrop. Both drawings have a black outline, so how light its soft edge is says how much of it is missing."""
import subprocess,sys
def look(p):
    w,h=map(int,subprocess.run(['ffprobe','-v','error','-show_entries','stream=width,height','-of','csv=p=0',p],capture_output=True,text=True,check=True).stdout.strip().split(','))
    return w,h,bytearray(subprocess.run(['ffmpeg','-nostdin','-v','error','-i',p,'-pix_fmt','rgba','-f','rawvideo','-'],capture_output=True,check=True).stdout)
def cut(name,soft):
    w,h,b=look(f'{sys.argv[1]}/{name}.png')
    def back(i):
        c=b[i*4:i*4+3]
        return min(c)==255 if not soft else min(c)>8 and max(c)-min(c)<14
    todo=[i for i in range(w*h) if (i%w in (0,w-1) or i//w in (0,h-1)) and back(i)]; seen=set(todo)
    while todo:
        i=todo.pop(); x=i%w
        for n in ([i-1] if x else [])+([i+1] if x<w-1 else [])+([i-w] if i>=w else [])+([i+w] if i<w*(h-1) else []):
            if n not in seen and back(n): seen.add(n); todo.append(n)
    for i in seen: b[i*4:i*4+4]=bytes((0,0,0,255-min(b[i*4:i*4+3])))
    on=[i for i in range(w*h) if b[i*4+3]>8]; x0,x1=min(i%w for i in on),max(i%w for i in on); y0,y1=on[0]//w,on[-1]//w
    subprocess.run(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgba','-s',f'{w}x{h}','-i','-','-vf',f'crop={x1-x0+1}:{y1-y0+1}:{x0}:{y0}','-frames:v','1',f'assets/ui/smonk_{name}.png'],input=bytes(b),check=True)
    print(name,x1-x0+1,y1-y0+1)
cut('af',True); cut('cat',False)
subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-i',f'{sys.argv[1]}/cod420.png','-vf','scale=480:-2:flags=lanczos','-frames:v','1','-c:v','libwebp','-quality','92','assets/ui/smonk_cod420.webp'],check=True)
