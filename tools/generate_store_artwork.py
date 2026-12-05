"""Generate original store artwork (not screenshots) using Pillow."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
root=Path("store/generated")
root.mkdir(parents=True,exist_ok=True)
def font(size,bold=False):
    name="DejaVuSans-Bold.ttf" if bold else "DejaVuSans.ttf"
    return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/"+name,size)
def background(w,h):
    im=Image.new("RGB",(w,h))
    p=im.load()
    for y in range(h):
        for x in range(w):
            t=(x/w+y/h)/2
            p[x,y]=(int(29+71*t),int(26+50*t),int(71+120*t))
    return im
def logo(draw,x,y,s):
    def q(a,b):return (int(x+a*s),int(y+b*s))
    def rect(a,b,c,d):return (*q(a,b),*q(c,d))
    draw.rounded_rectangle(rect(0,0,1,1),radius=int(s*.22),fill="#7463ee")
    draw.rounded_rectangle(rect(.12,.12,.39,.37),radius=int(s*.06),fill="#a79aff")
    draw.rounded_rectangle(rect(.69,.10,.91,.35),radius=int(s*.06),fill="#ffd16a")
    draw.polygon([q(.18,.35),q(.33,.30),q(.5,.39),q(.67,.30),q(.82,.35),q(.82,.72),q(.67,.67),q(.5,.77),q(.33,.67),q(.18,.72)],fill="#ffffff")
    draw.line([q(.5,.39),q(.5,.77)],fill="#7463ee",width=max(2,int(s*.028)))
    for yy in (.44,.54):
        draw.line([q(.27,yy),q(.38,yy),q(.45,yy+.025)],fill="#7463ee",width=max(2,int(s*.022)))
        draw.line([q(.55,yy+.025),q(.62,yy),q(.73,yy)],fill="#7463ee",width=max(2,int(s*.022)))
im=background(512,512);logo(ImageDraw.Draw(im),56,56,400);im.save(root/"icon-512.png")
im=background(1024,500);d=ImageDraw.Draw(im);logo(d,60,102,296)
d.text((405,132),"WordMaster",font=font(66,True),fill="white")
d.text((410,220),"Learn. Practice. Master.",font=font(34),fill="#e3dfff")
d.text((410,294),"Vocabulary  |  Quizzes  |  Daily goals",font=font(22),fill="#ffe09a")
im.save(root/"feature-graphic-1024x500.png")
