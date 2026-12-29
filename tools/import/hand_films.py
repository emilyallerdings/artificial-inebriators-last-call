"""The hands on the 360 noscoper's screen: cuts them out of their green screens and packs the pictures of each clip into one sheet, nine in a row.
  python hand_films.py <salute | smonk> <the clip> <out.webp>        (needs ffmpeg)
How much of the backdrop's green is missing in a pixel is how much of the hand (or its smoke) is there, and the rest of the green is taken out of its colour."""
import subprocess,sys
# backdrop, pictures a second, from when, how many, the part that is used (w:h:x:y), size of a picture, mirrored, the least that counts as something
FILMS={'salute':((0,255,0),15,0.06,54,'660:720:0:0','440:480',False,.1),
       'smonk':((53,253,0),20,0.2,50,'504:360:136:0','504:360',True,.07)} # Mirrored, so that the arm comes in from the edge of the screen.
(r0,g0,b0),FPS,FROM,N,CROP,SIZE,FLIP,LEAST=FILMS[sys.argv[1]]
A=f'clip(1-(g(X,Y)-max(r(X,Y),b(X,Y)))/{g0-max(r0,b0)},0,1)' # The hand's share.
def c(p,back): return f"clip(({p}(X,Y)-(1-{A})*{back})/max({A},0.15),0,255)"
R,B=c('r',r0),c('b',b0); G=f"min({c('g',g0)},max({R},{B}))" # Never greener than anything else.
SOFT='*clip(Y/18,0,1)' if FLIP else '' # What leaves the picture at the top fades instead of being cut off.
geq=f"geq=r='{R}':g='{G}':b='{B}':a='255*clip(({A}-{LEAST})/{.92-LEAST:.2f},0,1){SOFT}'"
subprocess.run(['ffmpeg','-v','error','-y','-ss',str(FROM),'-i',sys.argv[2],'-an','-vf',
    f"fps={FPS},crop={CROP},format=gbrap,{geq},premultiply=inplace=1,scale={SIZE}:flags=area,unpremultiply=inplace=1,{'hflip,' if FLIP else ''}format=rgba,tile=9x{-(-N//9)}:nb_frames={N}:color=black@0",
    '-frames:v','1','-c:v','libwebp','-quality','90','-pix_fmt','yuva420p',sys.argv[3]],check=True)
