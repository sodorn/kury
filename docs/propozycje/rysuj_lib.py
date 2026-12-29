INK="#6B4A2E"; W=3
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
    def door_coop(s,f="#8A5A3B"):
        s.path("M196 404 L196 318 Q218 290 240 318 L240 404 Z",f)
        s.line(218,302,218,404); s.rect(188,394,60,10,"#D9B27C",2,2)
