import os
from PIL import Image, ImageDraw, ImageFont
ROOT='/home/user/Nemsis'
W,H=1920,1080
GOLD=(255,206,94); GOLD_D=(170,122,32); CREAM=(255,241,206)
def fb(s):
    p='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
    return ImageFont.truetype(p,s) if os.path.exists(p) else ImageFont.load_default()
def fr(s):
    p='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
    return ImageFont.truetype(p,s) if os.path.exists(p) else ImageFont.load_default()

def stage():
    bd=Image.open(f'{ROOT}/Assets/UI/Theme/Shop_Backdrop.png').convert('RGBA')
    r=max(W/bd.width,H/bd.height)
    bd=bd.resize((int(bd.width*r)+1,int(bd.height*r)+1),Image.LANCZOS)
    x=(bd.width-W)//2; y=(bd.height-H)//2
    b=bd.crop((x,y,x+W,y+H)).convert('RGBA')
    d=ImageDraw.Draw(b,'RGBA')
    d.rectangle([0,0,W,H],fill=(12,5,20,72))
    return b,d

def rr(d,box,r,fill=None,outline=None,width=2):
    d.rounded_rectangle(box,radius=r,fill=fill,outline=outline,width=width)

CATS=[("Buildings","Icon_Cat_Buildings.png"),("Mutants","Icon_Cat_Mutants.png"),
      ("Larvae","Icon_Cat_Larvae.png"),("Decor","Icon_Cat_Decor.png"),
      ("Boosters","Icon_Cat_Boosters.png"),("Daily Deal","Icon_Cat_Daily.png")]
RX0,RX1=26,306

def top(b,d):
    d.rectangle([0,0,W,100],fill=(18,8,30,238)); d.line([0,100,W,100],fill=GOLD_D+(255,),width=3)
    rr(d,[706,16,1214,88],18,fill=(46,20,66,255),outline=GOLD+(255,),width=3)
    d.text((960,52),"EMPIRE SHOP",font=fb(42),fill=GOLD,anchor='mm')
    d.ellipse([1262,32,1300,70],fill=(255,196,60,255),outline=(150,105,12,255),width=3)
    d.text((1318,51),"24,500",font=fb(32),fill=CREAM,anchor='lm')
    rr(d,[1470,28,1520,74],12,fill=(110,190,84,255),outline=(205,255,160,255),width=2)
    d.text((1495,51),"+",font=fb(32),fill=(255,255,255),anchor='mm')
    d.polygon([(1578,28),(1598,51),(1578,74),(1558,51)],fill=(120,225,255,255),outline=(40,120,170,255))
    d.text((1614,51),"1,280",font=fb(32),fill=CREAM,anchor='lm')
    rr(d,[1762,28,1812,74],12,fill=(110,190,84,255),outline=(205,255,160,255),width=2)
    d.text((1787,51),"+",font=fb(32),fill=(255,255,255),anchor='mm')
    rr(d,[1846,20,1896,80],14,fill=(196,44,58,255),outline=(255,150,140,255),width=3)
    d.line([1858,32,1874,68],fill=(255,240,235,255),width=7)
    d.line([1874,32,1858,68],fill=(255,240,235,255),width=7)

def rail(b,d,active):
    d.rounded_rectangle([RX0,124,RX1,1006],radius=24,fill=(16,7,28,228),outline=GOLD_D+(255,),width=3)
    cy=152
    for name,icon in CATS:
        on=(name==active)
        if on: d.rounded_rectangle([RX0+9,cy-4,RX1-9,cy+128],radius=16,fill=(122,30,112,255),outline=GOLD+(255,),width=3)
        ic=Image.open(f'{ROOT}/Assets/UI/Theme/{icon}').convert('RGBA').resize((74,74),Image.LANCZOS)
        b.alpha_composite(ic,((RX0+RX1)//2-37,cy+6))
        d.text(((RX0+RX1)//2,cy+106),name,font=fb(22) if on else fr(22),
               fill=GOLD if on else (212,198,228),anchor='mm')
        cy+=140

def bottom(b,d):
    d.rectangle([0,H-70,W,H],fill=(18,8,30,238)); d.line([0,H-70,W,H-70],fill=GOLD_D+(255,),width=3)
    d.text((36,H-35),"BUILDERS",font=fb(25),fill=CREAM,anchor='lm')
    for i in range(3):
        bx=210+i*52; c=(118,216,138,255) if i<2 else (86,76,100,255)
        d.ellipse([bx-17,H-53,bx+17,H-17],fill=c,outline=(20,10,30,255),width=3)
    d.text((W-36,H-35),"Refresh in 07:24:19",font=fb(25),fill=(120,225,255),anchor='rm')

def header(d,tab,sub):
    d.text((340,150),tab,font=fb(44),fill=CREAM,anchor='lm')
    d.text((340,192),sub,font=fr(23),fill=(200,182,222),anchor='lm')

CW,CH,CY,CX,STEP=432,676,228,340,452

# ================= MUTANTS TAB =================
b,d=stage(); top(b,d); rail(b,d,"Mutants"); bottom(b,d)
header(d,"MUTANTS","Watch them flex and idle — every mutant has its own signature larva")

MUT=[("Cheester","Rare",(90,200,255),"Mechatron","Cheester/Cheester_Keyed.png","Larva_Cheester.png"),
     ("Crystalline Sovereign","Legendary",(255,186,70),"Prismatic","CrystallineSovereign/Sovereign_Keyed.png","Larva_Sovereign.png"),
     ("Wolfskin Warden","Epic",(196,120,255),"Beastkin","WolfskinWarden/WolfskinWarden_Keyed.png","Larva_WolfskinWarden.png")]
for i,(name,rar,col,fam,master,larva) in enumerate(MUT):
    cx=CX+i*STEP
    d.rounded_rectangle([cx,CY,cx+CW,CY+CH],radius=24,fill=(24,10,38,244),outline=col+(255,),width=4)
    # art well
    d.rounded_rectangle([cx+16,CY+16,cx+CW-16,CY+470],radius=18,fill=(44,20,66,255),outline=GOLD_D+(255,),width=2)
    im=Image.open(f'{ROOT}/Assets/Mutants/{master}').convert('RGBA')
    box=("fit",)
    im.thumbnail((CW-56,414),Image.LANCZOS)
    b.alpha_composite(im,(cx+(CW-im.width)//2,CY+16+(470-im.height)//2))
    # PLAY badge (animated preview)
    d.ellipse([cx+34,CY+34,cx+112,CY+112],fill=(12,6,20,220),outline=GOLD+(255,),width=3)
    d.polygon([(cx+62,CY+58),(cx+62,CY+88),(cx+92,CY+73)],fill=GOLD+(255,))
    # rarity chip
    rr(d,[cx+16,CY+432,cx+172,CY+470],12,fill=(12,6,20,255),outline=col+(255,),width=2)
    d.text((cx+94,CY+451),rar.upper(),font=fb(21),fill=col,anchor='mm')
    # LARVA MEDALLION in corner
    mcx,mcy,mr=cx+CW-72,CY+404,66
    d.ellipse([mcx-mr-9,mcy-mr-9,mcx+mr+9,mcy+mr+9],fill=(16,7,26,255),outline=GOLD+(255,),width=4)
    d.ellipse([mcx-mr-2,mcy-mr-2,mcx+mr+2,mcy+mr+2],fill=(40,16,60,255),outline=GOLD_D+(255,),width=2)
    lg=Image.open(f'{ROOT}/Assets/UI/Theme/{larva}').convert('RGBA')
    lg=lg.resize((int(mr*1.72),int(mr*1.72)),Image.LANCZOS)
    mask=Image.new('L',lg.size,0)
    ImageDraw.Draw(mask).ellipse([0,0,lg.width-1,lg.height-1],fill=255)
    b.paste(lg,(mcx-lg.width//2,mcy-lg.height//2),Image.composite(lg.split()[-1],Image.new('L',lg.size,0),mask))
    # name + fam
    d.text((cx+CW//2,CY+516),name,font=fb(33),fill=CREAM,anchor='mm')
    d.text((cx+CW//2,CY+556),fam,font=fr(23),fill=(198,180,220),anchor='mm')
    # buttons
    bw=(CW-56)//2
    for j,(lbl,fill,ol) in enumerate([("IDLE",(40,20,60,255),GOLD+(255,)),("FLEX",(196,150,30,255),(255,226,140,255))]):
        bx=cx+18+j*(bw+20)
        d.rounded_rectangle([bx,CY+598,bx+bw,CY+662],radius=14,fill=fill,outline=ol,width=3)
        d.text((bx+bw//2,CY+630),lbl,font=fb(25),fill=(46,26,6) if j else CREAM,anchor='mm')
b.convert('RGB').save('/tmp/mk/tab_mutants.jpg',quality=92)

# ================= LARVAE TAB =================
b,d=stage(); top(b,d); rail(b,d,"Larvae"); bottom(b,d)
d.text((340,150),"MUTANT LARVAE",font=fb(44),fill=CREAM,anchor='lm')
d.text((340,192),"Hatch a randomised mutant straight into your roster",font=fr(23),fill=(200,182,222),anchor='lm')
CARDS=[("Common Larva","Common",(196,204,218),"2-6 h","1,200","Item_Larva.png",False),
       ("Rare Larva","Rare",(90,200,255),"6-12 h","2,400","Larva_Cheester.png",False),
       ("Epic Larva","Epic",(196,120,255),"12-24 h","5,600","Larva_WolfskinWarden.png",True),
       ("Legendary Larva","Legendary",(255,186,70),"24-48 h","12,000","Larva_Sovereign.png",False)]
CW2,CH2=334,700
for i,(title,rar,col,t,price,art,feat) in enumerate(CARDS):
    cx=340+i*(CW2+22); lift=-12 if feat else 0
    d.rounded_rectangle([cx,CY+lift,cx+CW2,CY+CH2+lift],radius=22,fill=(26,12,40,242),
                        outline=(col if feat else GOLD_D)+(255,),width=5 if feat else 3)
    d.rounded_rectangle([cx+16,CY+16+lift,cx+CW2-16,CY+400+lift],radius=16,fill=(44,20,66,255),outline=GOLD_D+(255,),width=2)
    a=Image.open(f'{ROOT}/Assets/UI/Theme/{art}').convert('RGBA').resize((262,262),Image.LANCZOS)
    b.alpha_composite(a,(cx+(CW2-262)//2,CY+62+lift))
    rr(d,[cx+16,CY+360+lift,cx+166,CY+398+lift],12,fill=(12,6,22,255),outline=col+(255,),width=2)
    d.text((cx+91,CY+379+lift),rar.upper(),font=fb(21),fill=col,anchor='mm')
    d.text((cx+CW2//2,CY+448+lift),title,font=fb(32),fill=CREAM,anchor='mm')
    d.text((cx+CW2//2,CY+486+lift),f"Hatch time  {t}",font=fr(23),fill=(196,178,218),anchor='mm')
    bb=[cx+22,CY+540+lift,cx+CW2-22,CY+630+lift]
    d.rounded_rectangle(bb,radius=18,fill=(222,178,46,255) if feat else (196,150,30,255),outline=(255,226,140,255),width=3)
    d.ellipse([bb[0]+24,CY+565+lift,bb[0]+66,CY+607+lift],fill=(255,206,90,255),outline=(140,96,10,255),width=3)
    d.text((cx+CW2//2+22,CY+585+lift),price,font=fb(36),fill=(46,26,6),anchor='mm')
    if feat:
        rr(d,[cx+CW2-160,CY-24+lift,cx+CW2-22,CY+14+lift],10,fill=(210,40,120,255),outline=(255,190,220,255),width=2)
        d.text((cx+CW2-91,CY-5+lift),"BEST VALUE",font=fb(19),fill=(255,240,250),anchor='mm')
for ax,ch in [(320,'<'),(W-24,'>')]:
    d.ellipse([ax-25,510,ax+25,568],fill=(20,8,32,255),outline=GOLD+(255,),width=3)
    d.text((ax,538),ch,font=fb(32),fill=GOLD,anchor='mm')
for i in range(4):
    px=340+CW2//2+i*(CW2+22)
    d.ellipse([px-9,942,px+9,960],fill=(255,206,94,255) if i==2 else (88,68,108,255))
b.convert('RGB').save('/tmp/mk/tab_larvae.jpg',quality=92)
print('ok')
