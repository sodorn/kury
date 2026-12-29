INK="#6B4A2E"; W=3
def svg(body, title):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="480" height="440" viewBox="0 0 480 440"><!-- {title} -->{body}</svg>'
def shadow(w=440): return f'<ellipse cx="240" cy="408" rx="{w/2}" ry="16" fill="#000" fill-opacity="0.12"/>'
def rect(x,y,w,h,fill,rx=0): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" stroke="{INK}" stroke-width="{W}"/>'
def poly(pts,fill): return f'<polygon points="{" ".join(f"{a},{b}" for a,b in pts)}" fill="{fill}" stroke="{INK}" stroke-width="{W}" stroke-linejoin="round"/>'
def egg(cx,cy,rx,ry,fill): return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="{fill}" stroke="{INK}" stroke-width="{W}"/>'
def sign(x,y,w,text,fill="#FFF1C2",size=13):
    return rect(x,y,w,24,fill,6)+f'<text x="{x+w/2}" y="{y+17}" font-family="sans-serif" font-weight="700" font-size="{size}" text-anchor="middle" fill="{INK}">{text}</text>'
def window(x,y,w=22,h=30,arch=True):
    s=rect(x,y,w,h,"#BFE3F2",4)
    s+=f'<line x1="{x+w/2}" y1="{y}" x2="{x+w/2}" y2="{y+h}" stroke="{INK}" stroke-width="2"/>'
    return s
def flag(x,y,color="#E8574B"):
    return (f'<line x1="{x}" y1="{y}" x2="{x}" y2="{y-34}" stroke="{INK}" stroke-width="3"/>'
            +poly([(x,y-34),(x+26,y-27),(x,y-20)],color)
            +egg(x+12,y-27,3.5,4.5,"#FFF8E7"))
def crenels(x,y,w,n,fill):
    s=""; step=w/n
    for i in range(n):
        if i%2==0: s+=rect(x+i*step,y-12,step,14,fill)
    return s

# --- A: poziom 10 - Wielki Spichlerz Jajeczny (czerwona stodola-hala z wieza zegarowa)
def a():
    b=shadow()
    b+=poly([(40,404),(40,240),(240,170),(440,240),(440,404)],"#C9573F")   # sciana
    b+=poly([(28,246),(240,160),(452,246),(452,232),(240,146),(28,232)],"#7A4A36")  # dach okap
    for x in range(60,430,24): b+=f'<line x1="{x}" y1="{404}" x2="{x}" y2="{max(250, 404-160)}" stroke="#B04A35" stroke-width="2"/>'
    b+=poly([(40,404),(40,240),(240,170),(440,240),(440,404)],"none")
    b+=rect(170,300,140,104,"#F4E6C8",6)   # wrota
    b+=f'<path d="M170 300 L310 404 M310 300 L170 404" stroke="{INK}" stroke-width="3"/>'
    b+=rect(60,290,70,24,"#F4E6C8",4)+rect(350,290,70,24,"#F4E6C8",4)
    b+=window(80,250)+window(378,250)
    # wieza zegarowa
    b+=rect(205,90,70,90,"#F4E6C8")
    b+=f'<circle cx="240" cy="128" r="22" fill="#FFF8E7" stroke="{INK}" stroke-width="3"/>'
    b+=f'<line x1="240" y1="128" x2="240" y2="112" stroke="{INK}" stroke-width="3"/><line x1="240" y1="128" x2="252" y2="132" stroke="{INK}" stroke-width="3"/>'
    b+=poly([(196,92),(240,52),(284,92)],"#7A4A36")
    b+=f'<line x1="240" y1="52" x2="240" y2="30" stroke="{INK}" stroke-width="3"/>'+egg(240,22,9,12,"#F2C14E")
    b+=sign(160,196,160,"WIELKI SPICHLERZ")
    return svg(b,"propozycja poziom 10")

# --- B: poziom 11 - Jajeczne Zamczysko
def tower(cx,top,w,h,roof="#5B7DB8",fill="#E9DCC3",fl=True,color="#E8574B"):
    s=rect(cx-w/2,top,w,404-top,fill)
    s+=window(cx-9,top+40,18,26)
    s+=poly([(cx-w/2-8,top+2),(cx,top-60),(cx+w/2+8,top+2)],roof)
    if fl: s+=flag(cx,top-60,color)
    return s
def b_():
    b=shadow(460)
    b+=tower(240,110,96,0,"#C9573F",color="#F2C14E")
    b+=rect(80,250,320,154,"#E9DCC3")+crenels(80,250,320,16,"#E9DCC3")
    for y in range(272,404,22):
        for x in range(92 if (y//22)%2 else 112,390,40): b+=f'<line x1="{x}" y1="{y}" x2="{x+20}" y2="{y}" stroke="#CDBFA4" stroke-width="2"/>'
    b+=f'<path d="M196 404 L196 330 Q240 288 284 330 L284 404 Z" fill="#8A5A3B" stroke="{INK}" stroke-width="3"/>'
    for x in (210,225,240,255,270): b+=f'<line x1="{x}" y1="318" x2="{x}" y2="404" stroke="{INK}" stroke-width="2"/>'
    b+=tower(70,200,64,0)+tower(410,200,64,0)
    b+=egg(240,165,15,20,"#F7E9C6")
    b+=sign(150,256,180,"JAJECZNE ZAMCZYSKO",size=13)
    return svg(b,"propozycja poziom 11")

# --- C: poziom 12 - Zlota Cytadela Jaj
def c():
    b=shadow(470)
    b+=poly([(10,404),(60,360),(420,360),(470,404)],"#9CC77A")  # wzgorze
    b+=rect(60,270,360,100,"#F2E8D5")+crenels(60,270,360,18,"#F2E8D5")
    b+=f'<path d="M205 370 L205 315 Q240 280 275 315 L275 370 Z" fill="#B8862E" stroke="{INK}" stroke-width="3"/>'
    gold="#E8B83A"
    b+=tower(60,215,58,0,gold)+tower(420,215,58,0,gold)
    b+=tower(150,175,60,0,gold,color="#5B7DB8")+tower(330,175,60,0,gold,color="#5B7DB8")
    # palac srodkowy
    b+=rect(185,150,110,120,"#FFF8E7")
    b+=window(205,180)+window(253,180)
    b+=poly([(175,152),(240,92),(305,152)],gold)
    b+=egg(240,72,16,21,gold)+f'<path d="M226 60 l7 -10 l7 8 l7 -8 l7 10 z" fill="#F7D35A" stroke="{INK}" stroke-width="2"/>'
    b+=sign(145,330,190,"ZŁOTA CYTADELA JAJ",size=13)
    return svg(b,"propozycja poziom 12")

for name,f in (("a",a),("b",b_),("c",c)):
    open(f"/tmp/prop/{name}.svg","w").write(f())

def door_coop():
    # luk drzwi kurnika - stale miejsce (gen_levels: x 196..240, y 296..352)
    return f'<path d="M196 404 L196 318 Q218 290 240 318 L240 404 Z" fill="#8A5A3B" stroke="{INK}" stroke-width="3"/>'+rect(186,380,64,24,"#D9B27C",3)

def hen(cx,cy,s=1.0,fill="#FFFFFF"):
    return (egg(cx,cy,14*s,11*s,fill)+f'<circle cx="{cx+12*s}" cy="{cy-9*s}" r="{6*s}" fill="{fill}" stroke="{INK}" stroke-width="2"/>'
            +f'<path d="M{cx+11*s} {cy-15*s} l3 -5 l3 5 z" fill="#E8574B" stroke="{INK}" stroke-width="1.5"/>'
            +f'<path d="M{cx+18*s} {cy-9*s} l6 2 l-6 2 z" fill="#F2C14E" stroke="{INK}" stroke-width="1.5"/>')

# --- kurnik 11: Kurza Twierdza
def coop11():
    b=shadow(460)
    b+=rect(90,240,300,164,"#D9C29A")+crenels(90,240,300,14,"#D9C29A")
    for y in range(262,404,24): b+=f'<line x1="92" y1="{y}" x2="388" y2="{y}" stroke="#C2A97F" stroke-width="2"/>'
    b+=door_coop()
    b+=window(120,280,26,30)+window(330,280,26,30)
    b+=tower(75,190,66,0,"#C9573F",fill="#E8D7B5")+tower(405,190,66,0,"#C9573F",fill="#E8D7B5")
    b+=sign(150,250,180,"KURZA TWIERDZA",size=13)
    b+=f'<line x1="290" y1="240" x2="290" y2="200" stroke="{INK}" stroke-width="3"/>'+hen(292,190,0.9,"#F2C14E")
    return svg(b,"propozycja kurnik 11")

# --- kurnik 12: Kurze Krolestwo
def coop12():
    b=shadow(470)
    b+=poly([(10,404),(60,368),(420,368),(470,404)],"#9CC77A")
    b+=rect(70,230,340,138,"#FFF8E7")
    for x in (110,150,330,370): b+=window(x-11,262,22,32)
    b+=door_coop()
    b+=poly([(56,232),(240,150),(424,232)],"#C9573F")
    b+=tower(55,200,52,0,"#C9573F",fill="#FFF8E7",color="#F2C14E")+tower(425,200,52,0,"#C9573F",fill="#FFF8E7",color="#F2C14E")
    b+=rect(205,110,70,60,"#FFF8E7")+poly([(196,112),(240,70),(284,112)],"#E8B83A")
    b+=hen(236,58,1.2,"#E8B83A")+f'<path d="M244 34 l5 -8 l5 6 l5 -6 l5 8 z" fill="#F7D35A" stroke="{INK}" stroke-width="2"/>'
    b+=sign(150,330,180,"KURZE KRÓLESTWO",size=13)
    return svg(b,"propozycja kurnik 12")

# --- inkubator 11: Instytut Jajologii
def inc11():
    b=shadow(440)
    b+=rect(60,260,360,144,"#EEF2F5")
    b+=rect(60,250,360,16,"#7FA7C4")
    for x in (85,135,325,375): b+=window(x-12,290,24,30)
    b+=rect(214,330,52,74,"#B9C6D0",3)
    # szklana kopula z jajem
    b+=f'<path d="M140 252 Q240 110 340 252 Z" fill="#CFEAF6" fill-opacity="0.9" stroke="{INK}" stroke-width="3"/>'
    b+=f'<path d="M190 252 Q240 150 290 252 M240 140 L240 252" fill="none" stroke="#8FB8CC" stroke-width="2"/>'
    b+=egg(240,215,24,31,"#FFF3D6")
    # antena
    b+=f'<line x1="390" y1="250" x2="390" y2="190" stroke="{INK}" stroke-width="3"/>'
    b+=f'<path d="M370 196 Q390 170 412 186" fill="none" stroke="{INK}" stroke-width="3"/><circle cx="390" cy="186" r="5" fill="#E8574B" stroke="{INK}" stroke-width="2"/>'
    b+=sign(150,268,180,"INSTYTUT JAJOLOGII",size=13)
    return svg(b,"propozycja inkubator 11")

# --- inkubator 12: Jajolot - wylegarnia w rakiecie
def inc12():
    b=shadow(420)
    b+=rect(70,330,340,74,"#C7CED6")  # platforma startowa
    for x in range(90,400,40): b+=f'<line x1="{x}" y1="332" x2="{x+20}" y2="402" stroke="#A9B1BA" stroke-width="3"/>'
    # wieza serwisowa
    b+=rect(330,150,34,180,"#E8574B")
    for y in range(160,330,24): b+=f'<line x1="330" y1="{y}" x2="364" y2="{y+20}" stroke="{INK}" stroke-width="2"/>'
    # rakieta-jajo
    b+=poly([(170,330),(196,272),(196,330)],"#E8574B")+poly([(310,330),(284,272),(284,330)],"#E8574B")
    b+=f'<path d="M196 330 L196 190 Q196 70 240 40 Q284 70 284 190 L284 330 Z" fill="#FFF8E7" stroke="{INK}" stroke-width="3"/>'
    b+=f'<circle cx="240" cy="150" r="24" fill="#BFE3F2" stroke="{INK}" stroke-width="3"/>'+hen(234,156,0.8)
    b+=rect(214,232,52,8,"#F2C14E")+rect(214,252,52,8,"#F2C14E")
    b+=sign(140,350,200,"JAJOLOT – WYLĘGARNIA",size=13)
    return svg(b,"propozycja inkubator 12")

for name,f in (("coop11",coop11),("coop12",coop12),("inc11",inc11),("inc12",inc12)):
    open(f"/tmp/prop/{name}.svg","w").write(f())
