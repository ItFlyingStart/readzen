# Makes assets/retreats/*_mask.webp: which parts of each scene move. Needs Pillow; run from the project folder.
# Hand-placed masks: red = rippling water, green = falling water or leaves, blue = mist, light or stars.
from PIL import Image,ImageDraw,ImageFilter,ImageChops
W,H=360,640
K=W/400
def poly(shapes,blur,minus=()):
    m=Image.new('L',(W,H),0); d=ImageDraw.Draw(m)
    for v,p in shapes: d.polygon([(x*K,y*K) for x,y in p],fill=v)
    for p in minus: d.polygon([(x*K,y*K) for x,y in p],fill=0)
    return m.filter(ImageFilter.GaussianBlur(blur))
def ramp(m,y0,y1,a=0,b=1):  # strength changes from a to b between two heights
    r=Image.new('L',(1,H)); r.putdata([int(255*(a+(b-a)*min(1,max(0,(y/K-y0)/(y1-y0))))) for y in range(H)])
    return ImageChops.multiply(m,r.resize((W,H)))
def bright(name,lo,hi):
    im=Image.open(f'assets/retreats/{name}.webp').convert('L').resize((W,H)).filter(ImageFilter.GaussianBlur(2))
    return im.point([int(255*min(1,max(0,(i-lo)/(hi-lo)))) for i in range(256)])
none=Image.new('L',(W,H),0)
full=lambda a,b:[(0,a),(400,a),(400,b),(0,b)]
M={
 'garden':(ramp(poly([(255,[(0,448),(130,440),(205,442),(290,415),(312,385),(400,352),(400,720),(0,720)])],4),360,560,.35),
           poly([(255,[(40,-20),(420,-20),(420,80),(330,95),(255,212),(212,238),(140,232),(60,190),(30,120)])],8),
           poly([(255,[(255,110),(400,150),(400,350),(320,370),(300,340),(255,335)]),(200,[(120,200),(160,200),(150,300),(120,300)])],14)),
 'beach':(ramp(poly([(255,[(175,345),(250,328),(400,328),(400,558),(330,535),(260,510),(200,480),(130,442),(60,412),(0,400),(0,350)])],3),325,430,.3),
          poly([(255,[(35,15),(225,15),(225,195),(150,225),(100,225),(35,185)])],12),none),
 'lake':(ramp(poly([(255,full(290,720))],3,[[(138,364),(252,364),(268,398),(306,470),(300,480),(362,580),(404,720),(16,720),(36,580),(100,480),(94,470),(130,398)]]),290,520,.3),none,
         poly([(255,full(262,325))],12)),
 'waterfall':(ramp(poly([(255,full(436,610))],8),425,480,.4),ImageChops.multiply(poly([(255,[(112,80),(245,92),(272,300),(280,415),(105,415),(125,250)])],4),bright('waterfall',60,130)),
         poly([(255,[(70,350),(330,350),(330,425),(70,425)]),(200,[(120,0),(300,0),(250,60),(130,60)])],16)),
 'forest':(none,poly([(255,[(-20,335),(80,332),(148,398),(145,480),(110,500),(110,600),(-20,650)]),(255,[(325,300),(420,295),(420,690),(330,690),(275,480),(305,370)])],12),poly([(255,[(118,90),(180,70),(300,270),(262,330),(150,325),(105,200)])],18)),
 'observatory':(none,poly([(255,full(655,730))],9),poly([(255,full(-5,300))],7,[[(135,254),(272,254),(272,400),(135,400)]])),
}
for k,(r,g,b) in M.items(): Image.merge('RGB',(r,g,b)).save(f'assets/retreats/{k}_mask.webp',lossless=True,method=6)
