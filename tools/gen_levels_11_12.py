#!/usr/bin/env python3
"""15.4 (MG1, wlasciciel 29.12): rysunki poziomow 11 i 12 kurnika, magazynu i inkubatora
(coop/storage/incubator_l10, _l11). Poziomy 1-10: tools/gen_levels.py.
Uruchom: python3 tools/gen_levels_11_12.py (zapisuje do assets/sprites/buildings)."""
INK = "#6B4A2E"
W = 3
class S:
    def __init__(s): s.d=[]; s.b=[]; s.n=0
    def grad(s,c1,c2,vert=True,stops=None):
        s.n+=1; gid=f"g{s.n}"; x2,y2=("0","1") if vert else ("1","0")
        st=stops or [(0,c1),(1,c2)]
        s.d.append(f'<linearGradient id="{gid}" x1="0" y1="0" x2="{x2}" y2="{y2}">'+"".join(f'<stop offset="{o}" stop-color="{c}"/>' for o,c in st)+'</linearGradient>')
        return f"url(#{gid})"
    def rgrad(s,c1,c2):
        s.n+=1; gid=f"g{s.n}"
        s.d.append(f'<radialGradient id="{gid}" cx="0.5" cy="0.4" r="0.6"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></radialGradient>')
        return f"url(#{gid})"
    def add(s,x): s.b.append(x)
    def svg(s,title): return f'<svg xmlns="http://www.w3.org/2000/svg" width="480" height="440" viewBox="0 0 480 440"><!-- {title} --><defs>{"".join(s.d)}</defs>{"".join(s.b)}</svg>'
    # ksztalty
    def rect(s,x,y,w,h,f,rx=0,sw=W,stroke=INK): s.add(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{f}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"/>')
    def poly(s,pts,f,sw=W): s.add(f'<polygon points="{" ".join(f"{a:.1f},{b:.1f}" for a,b in pts)}" fill="{f}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')
    def path(s,d,f="none",sw=W,stroke=INK,extra=""): s.add(f'<path d="{d}" fill="{f}" stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round" {extra}/>')
    def ell(s,cx,cy,rx,ry,f,sw=W,stroke=INK): s.add(f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{f}" stroke="{stroke}" stroke-width="{sw}"/>')
    def circ(s,cx,cy,r,f,sw=W,stroke=INK): s.ell(cx,cy,r,r,f,sw,stroke)
    def line(s,x1,y1,x2,y2,c=INK,sw=2): s.add(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="{c}" stroke-width="{sw}" stroke-linecap="round"/>')
    def text(s,x,y,t,size=13,c=INK): s.add(f'<text x="{x}" y="{y}" font-family="sans-serif" font-weight="700" font-size="{size}" text-anchor="middle" fill="{c}">{t}</text>')
    def shadow(s,w=440): s.add(f'<ellipse cx="240" cy="409" rx="{w/2}" ry="15" fill="#000" fill-opacity="0.13"/>')
    def sign(s,cx,y,w,t,f="#FFF1C2",size=13): s.rect(cx-w/2,y,w,24,f,6); s.text(cx,y+17,t,size)
    def window(s,x,y,w=22,h=30,arch=False,f="#BFE3F2"):
        if arch: s.path(f"M{x} {y+h} L{x} {y+w/2} Q{x+w/2} {y-w/4} {x+w} {y+w/2} L{x+w} {y+h} Z",f)
        else: s.rect(x,y,w,h,f,3)
        s.line(x+w/2,y+(w/3 if arch else 0),x+w/2,y+h)
    def flag(s,x,y,c="#E8574B",h=34):
        s.line(x,y,x,y-h,INK,3); s.poly([(x,y-h),(x+26,y-h+7),(x,y-h+14)],c,2)
    def bricks(s,x,y,w,h,c,step=20):
        r=0
        for yy in range(int(y)+step,int(y+h),step):
            s.line(x+3,yy,x+w-3,yy,c,2)
            off=0 if r%2 else 18
            for xx in range(int(x)+12+off,int(x+w)-8,36): s.line(xx,yy-step+3,xx,yy-3,c,2)
            r+=1
    def clip_bricks(s,pts,x,y,w,h,c,step=20):
        s.n+=1; cid=f"c{s.n}"
        s.d.append(f'<clipPath id="{cid}"><polygon points="{" ".join(f"{a},{b}" for a,b in pts)}"/></clipPath>')
        s.add(f'<g clip-path="url(#{cid})">'); s.bricks(x,y,w,h,c,step); s.add('</g>')
    def crenels(s,x,y,w,n,f):
        st=w/n
        for i in range(0,n,2): s.rect(x+i*st,y-13,st,15,f)
    def tower(s,cx,top,w,body,roof,flagc=None,roofh=62,win=True,brick=None):
        s.rect(cx-w/2,top,w,404-top,body)
        if brick: s.bricks(cx-w/2,top,w,404-top,brick)
        if win: s.window(cx-9,top+34,18,26,True)
        s.poly([(cx-w/2-9,top+3),(cx,top-roofh),(cx+w/2+9,top+3)],roof)
        s.line(cx-w/2-9,top+3,cx+w/2+9,top+3,INK,3)
        if flagc: s.flag(cx,top-roofh,flagc)
    def hen(s,cx,cy,k=1.0,f="#FFFFFF"):
        s.ell(cx,cy,13*k,10*k,f,2); s.circ(cx+11*k,cy-8*k,5.5*k,f,2)
        s.poly([(cx+9*k,cy-13*k),(cx+12*k,cy-18*k),(cx+15*k,cy-13*k)],"#E8574B",1.5)
        s.poly([(cx+16*k,cy-9*k),(cx+21*k,cy-7*k),(cx+16*k,cy-5*k)],"#F2C14E",1.5)
        s.path(f"M{cx-12*k} {cy-3*k} q-7 -9 -3 -14",f,2)
    def egg(s,cx,cy,rx,ry,f,sw=2): s.ell(cx,cy,rx,ry,f,sw)
    def crown(s,cx,y,w,f="#F7D35A"):
        h=w*0.55; s.path(f"M{cx-w/2} {y} L{cx-w/2} {y-h} L{cx-w/4} {y-h*0.45} L{cx} {y-h*1.1} L{cx+w/4} {y-h*0.45} L{cx+w/2} {y-h} L{cx+w/2} {y} Z",f,2)
        for dx in (-w/2,0,w/2): s.circ(cx+dx,y-h*(1.1 if dx==0 else 1)-3,3,"#E8574B",1.5)
    def sparkle(s,x,y,r=7,c="#FFF6C8"):
        s.path(f"M{x} {y-r} Q{x} {y} {x+r} {y} Q{x} {y} {x} {y+r} Q{x} {y} {x-r} {y} Q{x} {y} {x} {y-r} Z",c,1.5)
    def door_coop(s,frame="#976236"):
        # identycznie jak tools/gen_levels.py coop_door (farm.gd rysuje skrzydlo drzwi)
        s.add(f'<path d="M186 352v-36a32 32 0 0 1 64 0v36Z" fill="{frame}"/>')
        s.add('<path d="M196 352v-34a22 22 0 0 1 44 0v34Z" fill="#7E4F2A" stroke="none"/>')
        s.add('<path d="M190 352h56l32 52H158Z" fill="#DAAF76"/>')
        for yy,x0,x1 in ((366,182,254),(380,174,262),(394,166,270)): s.line(x0,yy,x1,yy,INK,3)

STONE="#DCCBA8"; STONE2="#C8B48C"; CREAM="#FFF8E7"; RED="#C9573F"; BLUE="#5B7DB8"; GOLD="#E8B83A"; GREEN="#9CC77A"

# KURNIK 11 - Kurza Twierdza: kamienny kurnik z basztami i wybiegiem za murem
def kurnik11():
    s=S(); s.shadow(460)
    # wybieg za murem po prawej (niski mur + kury)
    s.rect(300,330,170,74,s.grad("#B9D98F","#9CC77A"),0)
    s.rect(300,352,170,52,STONE,0); s.bricks(300,352,170,52,STONE2,17)
    s.crenels(300,352,170,10,STONE)
    s.hen(350,330,0.8); s.hen(400,326,0.8,"#E8A15C"); s.hen(445,332,0.75)
    # glowny budynek
    s.rect(70,235,250,169,s.grad("#E6D6B4","#D2BE98")); s.bricks(70,235,250,169,STONE2)
    s.crenels(70,235,250,12,STONE)
    s.window(110,270,24,32,True); s.window(268,270,24,32,True)
    s.door_coop()
    # gniazda - okienka z jajami
    for x in (112,148,256,292): s.ell(x,348,11,6,"#D9B27C",2); s.egg(x,343,5,6.5,"#FFF8E7",1.5)
    # baszty
    s.tower(70,180,62,"#E3D2AE",RED,"#F2C14E",brick=STONE2)
    s.tower(320,180,62,"#E3D2AE",RED,"#F2C14E",brick=STONE2)
    # kogut na maszcie
    s.line(195,235,195,170,INK,3); s.hen(197,160,1.0,"#F2C14E")
    s.sign(195,246,170,"KURZA TWIERDZA")
    return s.svg("Kurnik poziom 11 - Kurza Twierdza")

# KURNIK 12 - Kurze Krolestwo: palac na wzgorzu z ogrodem dla kur
def kurnik12():
    s=S(); s.shadow(470)
    s.path("M0 404 Q60 340 240 336 Q420 340 480 404 Z",s.grad("#B8DE8E","#8FBF6A"))
    # ogrod: zywoplot, kwiaty, fontanna
    for x in (30,70,410,450): s.ell(x,382,20,14,"#6FA857",2)
    for (x,y,c) in ((52,368,"#F28CB0"),(88,372,"#FFD45A"),(428,370,"#F28CB0"),(392,374,"#FFD45A"),(20,372,"#FFD45A"),(462,374,"#E8574B")): s.circ(x,y,4,c,1.5)
    s.ell(120,392,26,8,"#9FD3EA",2); s.rect(116,362,8,28,"#E9E1CF",2); s.path("M120 362 q-14 -6 -18 14 M120 362 q14 -6 18 14","none",2,"#7FBFE0")
    s.hen(360,392,0.7); s.hen(80,398,0.7,"#E8A15C")
    # skrzydla palacu
    s.rect(80,250,320,92,s.grad(CREAM,"#F1E4C8"))
    for x in (100,136,172,286,322,358): s.window(x,272,22,34,True)
    s.poly([(70,252),(240,206),(410,252)],s.grad("#D96A50","#B9503A"))
    # korpus srodkowy
    s.rect(180,190,120,152,s.grad("#FFFDF5","#F3E7CD"))
    s.door_coop("#B07A3E")
    s.window(196,206,22,30,True); s.window(262,206,22,30,True)
    # wieze narozne (niskie - widac skrzydla i ogrod)
    s.tower(62,236,44,CREAM,s.grad("#F4CF62","#D9A22E"),"#5B7DB8",roofh=48)
    s.tower(418,236,44,CREAM,s.grad("#F4CF62","#D9A22E"),"#5B7DB8",roofh=48)
    s.tower(150,196,40,CREAM,s.grad("#F4CF62","#D9A22E"),"#E8574B",roofh=56,win=False)
    s.tower(330,196,40,CREAM,s.grad("#F4CF62","#D9A22E"),"#E8574B",roofh=56,win=False)
    s.window(141,214,18,24,True); s.window(321,214,18,24,True)
    # kopula ze zlota kura w koronie
    s.path("M190 192 Q240 120 290 192 Z",s.grad("#F7D873","#D49A26"))
    s.line(240,140,240,104,INK,3)
    s.hen(236,92,1.3,s.grad("#FBE38A","#D9A22E")); s.crown(250,70,24)
    s.sparkle(200,120); s.sparkle(292,110,6)
    for x in (150,175,305,330): s.ell(x,396,16,10,"#6FA857",2)
    for (x,y,c) in ((160,388,"#F28CB0"),(318,388,"#FFD45A"),(176,390,"#FFD45A"),(330,392,"#F28CB0")): s.circ(x,y,3.5,c,1.2)
    s.sign(240,252,220,"WIELKA KURZA CYTADELA")
    return s.svg("Kurnik poziom 12 - Wielka Kurza Cytadela")

# MAGAZYN 11 - Jajeczny Fort: zamek z chlodnia w lochach
def magazyn11():
    s=S(); s.shadow(460)
    s.rect(70,230,340,174,s.grad("#E2D2B0","#CDB990")); s.bricks(70,230,340,174,STONE2)
    s.crenels(70,230,340,16,STONE)
    # brama
    s.path("M200 404 L200 318 Q240 276 280 318 L280 404 Z","#7E5236")
    for x in (212,226,240,254,268): s.line(x,306,x,404)
    s.path("M200 318 Q240 276 280 318","none",5,"#5A3E2B")
    # loch-chlodnia: krata przy ziemi z szronem
    for x0 in (96,330):
        s.rect(x0,362,54,34,s.grad("#CFEFFA","#8CC7E0"),4)
        for x in range(x0+9,x0+54,11): s.line(x,362,x,396,"#5A6B78",3)
        s.path(f"M{x0} 362 q7 8 13 0 q7 8 13 0 q7 8 14 0 q7 8 14 0","#FFFFFF",1.5,"#9BC8DC")
    s.add('<g fill="#FFFFFF" stroke="#7FB4CC" stroke-width="1.5">'+''.join(f'<path d="M{x} {y-7} L{x} {y+7} M{x-6} {y-4} L{x+6} {y+4} M{x-6} {y+4} L{x+6} {y-4}"/>' for x,y in ((123,350),(357,350)))+'</g>')
    # skrzynki z jajami na murze
    for x in (118,330):
        s.rect(x,268,40,22,"#D9A86A",2); 
        for dx in (8,20,32): s.egg(x+dx,266,5,6,"#FFF8E7",1.5)
    # baszty i wieza
    s.tower(70,175,66,"#E6D7B6",BLUE,"#E8574B",brick=STONE2)
    s.tower(410,175,66,"#E6D7B6",BLUE,"#E8574B",brick=STONE2)
    s.rect(205,140,70,92,s.grad("#E9DABA","#D3BF97")); s.bricks(205,140,70,92,STONE2)
    s.crenels(205,140,70,5,STONE)
    s.egg(240,180,15,20,s.grad("#FFF5DA","#F0D9A0")); s.flag(240,127,"#F2C14E",40)
    s.sign(240,246,170,"JAJECZNY FORT")
    return s.svg("Magazyn poziom 11 - Jajeczny Fort")

# MAGAZYN 12 - Zlota Cytadela Jaj: twierdza ze skarbcem na jaja
def magazyn12():
    s=S(); s.shadow(476)
    s.path("M0 404 Q60 352 240 350 Q420 352 480 404 Z",s.grad("#B8DE8E","#8FBF6A"))
    gold=s.grad("#FBE38A","#D49A26"); goldv=s.grad("#F7D873","#C98E1E")
    # mur zewnetrzny
    s.rect(40,280,400,82,s.grad("#F4EAD3","#E2D3B2")); s.bricks(40,280,400,82,"#D3C29E",18)
    s.crenels(40,280,400,20,"#F4EAD3")
    # skarbiec - okragle drzwi sejfu ze zlotymi jajami
    s.circ(240,330,40,s.grad("#D9DEE3","#9EA7B0"),3)
    s.circ(240,330,30,s.rgrad("#FFF3B0","#E0A82E"),3)
    for (x,y) in ((228,334),(246,326),(252,340),(236,320),(240,345)): s.egg(x,y,6,8,gold,1.5)
    for a in range(0,360,45):
        import math; r=36; s.circ(240+r*math.cos(math.radians(a)),330+r*math.sin(math.radians(a)),3,"#6E7680",1.5)
    s.rect(274,322,12,16,"#9EA7B0",2,2)
    # cytadela srodkowa
    s.rect(150,170,180,112,s.grad("#FFFDF5","#EFE2C4"))
    for x in (166,206,252,292): s.window(x,196,22,36,True,s.grad("#FFF1B8","#F2C14E"))
    s.line(150,240,330,240,"#E0CFAE",3)
    # wieze
    s.tower(48,230,50,"#F3E8D0",goldv,"#5B7DB8",roofh=54)
    s.tower(432,230,50,"#F3E8D0",goldv,"#5B7DB8",roofh=54)
    s.tower(128,180,54,"#F6ECD6",goldv,"#E8574B")
    s.tower(352,180,54,"#F6ECD6",goldv,"#E8574B")
    # glowna wieza ze zlotym jajem
    s.rect(200,104,80,72,s.grad("#FFFDF5","#EFE2C4")); s.window(230,118,20,30,True,s.grad("#FFF1B8","#F2C14E"))
    s.poly([(190,106),(240,64),(290,106)],goldv)
    s.egg(240,44,17,22,s.rgrad("#FFF6C0","#D9A22E"),3); s.crown(240,26,24)
    for (x,y,r) in ((198,40,7),(286,46,6),(110,120,6),(372,118,6),(240,300,5),(70,170,5),(412,168,5)): s.sparkle(x,y,r)
    s.sign(240,252,200,"ZŁOTA CYTADELA JAJ")
    return s.svg("Magazyn poziom 12 - Zlota Cytadela Jaj")

# INKUBATOR 11 - Wylegarnia przemyslowa: hala na 500 jaj z klimatyzacja
def inkubator11():
    s=S(); s.shadow(450)
    s.poly([(60,404),(60,250),(420,250),(420,404)],s.grad("#F4F6F8","#DCE3E9"))
    for x in range(80,420,24): s.line(x,262,x,402,"#C9D2DA",2)
    s.poly([(50,252),(240,212),(430,252)],s.grad("#8FB2CC","#6E93B0"))
    s.line(50,252,430,252,INK,3)
    # okna z regalami jaj
    for x0 in (80,300):
        s.rect(x0,282,100,62,"#BFE3F2",4)
        for r in range(3):
            s.line(x0+4,300+r*18,x0+96,300+r*18,"#7FA7C4",2)
            for c in range(7): s.egg(x0+10+c*13.5,294+r*18,4,5.5,"#FFF8E7",1.2)
    s.rect(206,320,68,84,"#B9C6D0",3); s.line(240,320,240,404)
    # klimatyzatory na dachu
    for x in (110,330):
        s.rect(x,196,48,34,s.grad("#E9EEF2","#C8D1D8"),4)
        s.circ(x+24,213,11,"#DDE4EA",2); s.line(x+15,213,x+33,213); s.line(x+24,204,x+24,222)
        s.line(x+24,230,x+24,240,INK,3)
    # rura wentylacyjna
    s.path("M410 252 L410 200 L440 200 L440 404","none",9,"#AAB4BD"); s.path("M410 252 L410 200 L440 200 L440 404","none",3,INK,"opacity=\"0.5\"")
    s.sign(240,262,200,"WYLĘGARNIA PRZEMYSŁOWA",size=12)
    s.text(240,372,"500",14,"#5A6B78")
    return s.svg("Inkubator poziom 11 - Wylegarnia przemyslowa")

# INKUBATOR 12 - Krolewska Wylegarnia: krysztalowa kopula na 700 jaj
def inkubator12():
    s=S(); s.shadow(470)
    s.path("M0 404 Q60 356 240 354 Q420 356 480 404 Z",s.grad("#B8DE8E","#8FBF6A"))
    # podstawa - marmurowy cokol z kolumnami
    s.rect(70,300,340,72,s.grad("#FFFDF5","#E9DDC2"))
    for x in (90,130,170,310,350,390): s.rect(x-7,300,14,72,"#F7F0E0",2)
    s.rect(60,292,360,14,"#EADFC8",2); s.rect(60,368,360,10,"#EADFC8",2)
    s.path("M212 372 L212 330 Q240 304 268 330 L268 372 Z","#B07A3E")
    # krysztalowa kopula (fasetki)
    dome=s.grad("#E9F7FD","#9FD3EA")
    s.path("M80 294 Q80 120 240 92 Q400 120 400 294 Z",dome)
    for d in ("M240 92 L240 294","M240 92 Q160 150 150 294","M240 92 Q320 150 330 294","M240 92 Q110 140 96 294","M240 92 Q370 140 384 294",
              "M84 240 Q240 214 396 240","M96 184 Q240 160 384 184","M128 136 Q240 116 352 136"):
        s.path(d,"none",2,"#7FB8D2")
    # jaja w kopule rzedami
    for r,(y,n,x0,dx) in enumerate(((278,13,104,22.5),(256,12,114,22.5),(226,10,138,22.5),(196,8,162,22.5),(166,6,186,22.5),(138,4,206,22.5))):
        for i in range(n): s.egg(x0+i*dx,y,6,8,"#FFF8E7" if (i+r)%4 else "#F7D873",1.3)
    # swiatlo-odblask
    s.path("M120 250 Q130 160 200 116","none",6,"#FFFFFF","opacity=\"0.7\"")
    # iglica z korona
    s.line(240,92,240,62,INK,3); s.circ(240,58,7,s.rgrad("#FFF6C0","#D9A22E"),2); s.crown(240,46,28)
    # pisklaki
    for (x,y) in ((44,392),(436,394),(300,398),(176,398)):
        s.circ(x,y,8,"#FFE16B",1.5); s.circ(x+6,y-8,5,"#FFE16B",1.5); s.poly([(x+10,y-9),(x+15,y-7),(x+10,y-5)],"#F29C38",1)
    for (x,y,r) in ((90,110,7),(390,104,7),(330,70,5),(150,76,5)): s.sparkle(x,y,r)
    s.sign(240,382,210,"KRÓLEWSKA WYLĘGARNIA",size=12)
    return s.svg("Inkubator poziom 12 - Krolewska Wylegarnia")

out={"kurnik_11":kurnik11,"kurnik_12":kurnik12,"magazyn_11":magazyn11,"magazyn_12":magazyn12,"inkubator_11":inkubator11,"inkubator_12":inkubator12}


# === POPRAWKI 29.12 23:09: magazyn bez wiez (fort / bastion), inkubator 12 = laboratorium
def magazyn11b():
    s=S(); s.shadow(470)
    # skarpy bastionowe (pochyle mury)
    s.poly([(20,404),(66,200),(414,200),(460,404)],s.grad("#DDCBA6","#C4AE84")); s.clip_bricks([(20,404),(66,200),(414,200),(460,404)],30,200,420,204,STONE2,22)
    s.poly([(20,404),(66,200),(414,200),(460,404)],"none")
    s.rect(58,182,364,22,"#CDB78E")  # gzyms
    for x in range(64,420,24): s.line(x,182,x,204,"#B59E74",2)
    # ciezka brama z okuciami
    s.path("M186 404 L186 316 Q240 272 294 316 L294 404 Z","#6E4A32")
    for y in (330,356,382): s.line(188,y,292,y,"#3E2A1C",4)
    for x in (204,222,240,258,276): s.line(x,300 if x==240 else 310,x,404,"#4A3222",2)
    s.path("M186 316 Q240 272 294 316","none",6,"#5A5F66")
    # loch-chlodnia
    for x0 in (74,350):
        s.rect(x0,360,58,36,s.grad("#D7F2FB","#8CC7E0"),4)
        for x in range(x0+9,x0+58,11): s.line(x,360,x,396,"#5A6B78",3)
        s.path(f"M{x0} 360 q7 8 14 0 q7 8 14 0 q7 8 15 0 q7 8 15 0","#FFFFFF",1.5,"#9BC8DC")
    s.add('<g fill="none" stroke="#FFFFFF" stroke-width="2.5">'+''.join(f'<path d="M{x} {y-8} L{x} {y+8} M{x-7} {y-4} L{x+7} {y+4} M{x-7} {y+4} L{x+7} {y-4}"/>' for x,y in ((103,345),(379,345)))+'</g>')
    # waskie strzelnice-okna
    for x in (110,150,330,370): s.rect(x,250,10,32,"#3E2A1C",2,2)
    for x in (130,350): s.rect(x,214,10,26,"#3E2A1C",2,2)
    # rampa ze skrzynkami jaj
    for x in (300,320): 
        s.rect(x,384,22,20,"#D9A86A",2)
        for dx in (5,11,17): s.egg(x+dx,383,3.5,4.5,"#FFF8E7",1.2)
    s.sign(240,212,180,"JAJECZNY FORT")
    return s.svg("Magazyn poziom 11 - Jajeczny Fort")

def magazyn12b():
    s=S(); s.shadow(476)
    # silosy za murem
    for (x,w,h) in ((92,60,270),(165,68,320),(315,68,320),(388,60,270)):
        top=404-h
        s.rect(x-w/2+ (0),top,w,h,s.grad("#E8E2D2","#B9B2A2",False))
        for y in range(int(top)+26,404,26): s.line(x-w/2+2,y,x+w/2-2,y,"#A39C8C",2)
        s.path(f"M{x-w/2} {top} Q{x} {top-30} {x+w/2} {top} Z",s.grad("#C9D0D6","#8E99A3"))
        s.line(x,top-22,x,top-34,INK,3)
    # glowny bastion - pochyle mury z narozami
    s.poly([(6,404),(44,210),(164,210),(174,246),(306,246),(316,210),(436,210),(474,404)],s.grad("#E2D1AE","#C3AC82"))
    s.clip_bricks([(6,404),(44,210),(164,210),(174,246),(306,246),(316,210),(436,210),(474,404)],16,214,448,190,STONE2,22)
    s.poly([(6,404),(44,210),(164,210),(174,246),(306,246),(316,210),(436,210),(474,404)],"none")
    s.rect(38,194,132,20,"#CDB78E"); s.rect(310,194,132,20,"#CDB78E"); s.rect(168,230,144,18,"#CDB78E")
    # skarbiec - drzwi sejfu z jajami
    import math
    s.circ(240,350,46,s.grad("#DDE2E7","#8F99A3"),4)
    s.circ(240,350,35,s.rgrad("#FFF3B0","#D9A22E"),3)
    for (x,y) in ((226,354),(246,344),(254,360),(234,338),(240,366),(222,340),(258,338)): s.egg(x,y,6,8,s.grad("#FBE38A","#D49A26"),1.5)
    for a in range(0,360,30):
        r=41; s.circ(240+r*math.cos(math.radians(a)),350+r*math.sin(math.radians(a)),3,"#5E666F",1.5)
    s.rect(288,342,14,18,"#9EA7B0",2,2); s.circ(295,351,3,"#5E666F",1.5)
    # strzelnice
    for x in (66,96,126,354,384,414): s.rect(x,250,10,36,"#3E2A1C",2,2)
    for x in (80,112,368,400): s.rect(x,316,10,30,"#3E2A1C",2,2)
    # zlote okucia i napis
    s.sign(240,262,210,"JAJECZNY BASTION",f=s.grad("#FFF3C8","#F2D27A"))
    for (x,y,r) in ((240,296,6),(186,318,5),(294,318,5)): s.sparkle(x,y,r)
    return s.svg("Magazyn poziom 12 - Jajeczny Bastion")

def inkubator12b():
    s=S(); s.shadow(470)
    # budynek laboratorium z cegly
    s.rect(60,240,360,164,s.grad("#B9705A","#9A5845")); s.bricks(60,240,360,164,"#8C4E3D",18)
    s.poly([(48,242),(240,190),(432,242)],s.grad("#5D6B78","#45515C"))
    s.line(48,242,432,242,INK,3)
    # komin z kolorowym dymem
    s.rect(360,170,30,56,"#8C4E3D")
    for (x,y,r,c) in ((378,150,14,"#C6F2A4"),(392,124,18,"#D9B8F2"),(370,96,15,"#C6F2A4")): s.circ(x,y,r,c,2)
    # wielkie okno z kolbami
    s.path("M86 360 L86 288 Q130 250 174 288 L174 360 Z",s.grad("#D9F7C8","#8FDB70"))
    for (x,c) in ((104,"#B06BE0"),(128,"#5FD06A"),(152,"#F2C14E")):
        s.path(f"M{x-4} 312 L{x-4} 326 L{x-12} 346 L{x+12} 346 L{x+4} 326 L{x+4} 312 Z",c,2)
    s.line(86,346,174,346,INK,3)
    # zbiornik z jajem (szklany walec ze swiecacym plynem)
    s.rect(206,262,68,142,s.grad("#E4FBE0","#9EEB8C"),12)
    for y in (300,330,360): s.circ(222,y,4,"#FFFFFF",1.2)
    s.egg(240,320,22,30,s.rgrad("#FFFCE0","#F2D27A"),3)
    s.rect(200,252,80,16,"#8E99A3",4); s.rect(200,392,80,12,"#8E99A3",4)
    s.path("M200 260 L176 260 L176 230 M280 260 L300 260 L300 226","none",6,"#8E99A3")
    # cewka Tesli z iskrami
    s.rect(318,330,30,74,"#6E7680",3)
    for y in range(336,400,8): s.line(320,y,346,y,"#C98E1E",3)
    s.circ(333,316,16,s.rgrad("#F0F4F7","#9EA7B0"),3)
    s.path("M346 306 l14 -10 l-6 10 l16 -8","none",3,"#8FE3FF"); s.path("M322 304 l-12 -12 l8 4 l-14 -12","none",3,"#8FE3FF")
    # szyld z kurzym DNA
    s.sign(240,214,250,"LABORATORIUM KURZEGO GENETYKA",size=12)
    s.path("M384 268 q10 10 0 20 q-10 10 0 20 M400 268 q-10 10 0 20 q10 10 0 20","none",3,"#F2C14E")
    for y in (273,283,293,303): s.line(386,y,398,y,"#F2C14E",2)
    return s.svg("Inkubator poziom 12 - Laboratorium szalonego kurzego genetyka")

from pathlib import Path
OUT = Path(__file__).resolve().parent.parent / "assets" / "sprites" / "buildings"
PLIKI = {"coop_l10": kurnik11, "coop_l11": kurnik12, "storage_l10": magazyn11b,
         "storage_l11": magazyn12b, "incubator_l10": inkubator11, "incubator_l11": inkubator12b}
if __name__ == "__main__":
    for name, fn in PLIKI.items():
        (OUT / f"{name}.svg").write_text(fn(), encoding="utf-8")
        print("zapisano", name)
