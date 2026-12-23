"""Sea Petrel 09. Reverse chines, two annular pump-jets and an enclosed survivor capsule.
All offsets are in metres. +Z to the bow. UV0 packed with accessibility and lip mask."""
from mesh import *
from occlusion import bake
from math import sin,cos,pi
import json

m=Mesh()
o='rescue';d='ceramic';b='carbon';w='enamel';g='visor';s='titanium';h='brass';l='aqua';y='amber';u='canary'
tube=m.beam
def rail(points,r,mat,n=8):
    for a,c in zip(points,points[1:]):tube(a,c,r,mat,n)
    for p in points[1:-1]:m.sphere(p,(r,r,r),mat,8,5)
def face(points,mat,wear=.0):
    if mat==g and len(points)>4:
        # Project the hatch pane across its whole cap, with the seal only at the rim.
        x0,y0,_=np.min(points,axis=0)
        x1,y1,_=np.max(points,axis=0)
        m.polygon(points,mat,[((x-x0)/(x1-x0),(y1-y_)/(y1-y0)) for x,y_,_ in points])
    elif len(points)==4 and mat in (g,l,'red','warm',y):
        m.polygon(points,mat)
    else:
        m.polygon(points,mat,[(.5,wear)]*len(points))
def panel(levels,materials,caps=None):
    for j,(a,c) in enumerate(zip(levels,levels[1:])):
        for i in range(len(a)):
            f=materials(j,i) if callable(materials) else materials
            if f: face([a[i-1],c[i-1],c[i],a[i]],f,float(i%2==0))
    if caps:
        face(levels[0],caps[0]);face(levels[-1][::-1],caps[1])
def section(x,yy,z,W,H,r):
    a=x-W/2;c=x+W/2;e=yy-H/2;f=yy+H/2
    return [(a+r,e,z),(a,e+r,z),(a,f-r,z),(a+r,f,z),(c-r,f,z),(c,f-r,z),(c,e+r,z),(c-r,e,z)]
def block(x,yy,z,W,H,D,r,mat,cap=None,opening=None):
    r=min(r,min(W,H,D)*.42)
    layers=[section(x,yy,z+ix*(D/2-cut),W-1.15*cut,H-1.15*cut,max(.001,r-cut*.77)) for ix,cut in [(-1,r),(-1,0),(1,0),(1,r)]]
    if opening:
        cy,width,height,radius=opening
        aft,fore=[section(x,cy,z+dz,width,height,radius) for dz in (-D/2,D/2)]
        panel([aft,*layers,fore,aft],mat)
    else:
        panel(layers,mat,[cap or mat]*2)
def deckloop(yy,x,z,W,D,r):
    return [(X,yy,Z) for X,Z,_ in section(x,z,0,W,D,r)[::-1]]
def housing(rows,mat,top):
    q=[deckloop(*v) for v in rows]
    panel(q,mat,[d,top])
def disc(x,yy,z,r,dr,mat,N=24,r1=None):
    tube((x,yy,z),(x,yy,z+dr),r,mat,N,r1)
def collar(x,yy,z,R,r,mat,steps=48):
    for j in range(steps):
        a=j*2*pi/steps; c=(j+1)*2*pi/steps
        q=lambda A,B:(x+cos(A)*(R+cos(B)*r),yy+sin(A)*(R+cos(B)*r),z+sin(B)*r)
        for k in range(8):
            t=k*pi/4; e=(k+1)*pi/4
            face([q(a,t),q(c,t),q(c,e),q(a,e)],mat)
def jet(t):
    x=t*1.82;Y=.57
    def p(a,r,z):return (x+cos(a)*r,Y+sin(a)*r,z)
    profile=[(.01,-4.63,d),(.33,-4.64,b),(.354,-4.67,l),(.36,-4.77,s),(.378,-4.79,b),(.412,-4.92,b),(.423,-4.93,s),(.46,-4.93,d),(.47,-4.89,l),(.475,-4.84,d),(.503,-4.78,d),(.52,-4.56,s),(.526,-4.54,b),(.54,-4.4,b),(.55,-4.38,d),(.55,-3.91,d)]
    for i in range(48):
        a=i*pi/24;c=a+pi/24
        for (r,z,mat),(r1,z1,_) in zip(profile,profile[1:]):
            face([p(a,r,z),p(c,r,z),p(c,r1,z1),p(a,r1,z1)],mat)
        if i%3==0:
            face([p(a,.124,-4.78),p(a+.18,.33,-4.71),p(a+.35,.33,-4.72),p(a+.13,.124,-4.75)],s)
            tube(p(a,.44,-4.952),p(a,.44,-4.923),.015,s)
            C=a+.32
            face([p(a,.51,-4.8),p(C,.51,-4.8),p(C,.547,-4.59),p(a,.547,-4.59)],o if i>0 and i<24 else d)
    collar(x,Y,-4.94,.39,.019,l)
    disc(x,Y,-4.823,.131,.23,d,32,.168)
    disc(x,Y,-4.84,.097,.02,s);disc(x,Y,-4.855,.077,.02,l)
    disc(x,Y,-4.88,.045,.05,b)
def glyph(origin,A,B,spec,mat):
    for stroke in spec:
        points=[add(origin,add(mul(A,i),mul(B,j))) for i,j in stroke]
        face(points,mat);face(points[::-1],mat)
def digits(p,A,B,mat):
    digit=[[(0,0),(0,1),(.14,1),(.14,0)],[(0,1),(.58,1),(.58,.85),(0,.85)],[(.44,0),(.44,1),(.58,1),(.58,0)],[(0,.15),(.58,.15),(.58,0),(0,0)]]
    glyph(p,A,B,digit,mat)
    glyph(add(p,mul(A,.7)),A,B,digit[1:]+[[(0,.45),(0,1),(.14,1),(.14,.45)],[(0,.43),(.58,.43),(.58,.56),(0,.56)]],mat)

def print_on(surface,rect,cols=1,rows=1,mat='transfers'):
    x,y,w,h=rect
    for j in range(rows):
        for i in range(cols):
            uv=[((i+a)/cols,(j+c)/rows) for a,c in [(0,1),(0,0),(1,0),(1,1)]]
            m.polygon([surface(u,v) for u,v in uv],mat,
                      [((x+3+u*(w-6))/2048,(y+3+v*(h-6))/1024) for u,v in uv])

def keel(t):
    rows=[(-4.22,1.82,1.16,1.22),(-4.02,1.82,1.39,1.35),(-1.83,1.82,1.38,1.31),(-1.74,1.82,1.34,1.28),(.48,1.8,1.24,1.3),(1.93,1.76,1.17,1.38),(2.04,1.752,1.16,1.39),(2.24,1.74,1.14,1.405),(2.36,1.72,1.13,1.415),(3.9,1.47,.96,1.57),(4.55,1.28,.72,1.58),(5.16,1.01,.37,1.47),(5.23,.98,.29,1.36)]
    # Rake the stems into the keel. A constant offset from the dipping
    # gunwale used to leave two downward-facing points below the forefoot.
    # Station -> (keel y,z, lower chine y,z, setback under the rubbing strake).
    forefoot={3.9:(-.52,3.90,-.09,3.90,0.),
              4.55:(-.48,4.34,-.04,4.46,.025),
              5.16:(-.37,4.62,.045,4.93,.10),
              5.23:(-.26,4.74,.11,5.025,.115)}
    hull=[]
    for z,c,width,H in rows:
        x=t*c;R=width*.5
        coords=[(-.29,H-1.93),(-.64,H-1.54),(-1,H-.74),(-1.015,H-.66),(-1.015,H-.55),(-.96,H-.53),(-.93,H-.17),(-.65,H-.018),(-.51,H),(.51,H),(.65,H-.018),(.93,H-.17),(.96,H-.53),(1.015,H-.55),(1.015,H-.66),(1,H-.74),(.64,H-1.54),(.29,H-1.93)]
        ring=[(x+dx*R,yy,z) for dx,yy in coords]
        if z in forefoot:
            ky,kz,cy,cz,rake=forefoot[z]
            for i,(px,py,pz) in enumerate(ring):
                j=min(i,len(ring)-1-i)
                if j==0: ring[i]=(px,ky,kz)
                elif j==1: ring[i]=(px,cy,cz)
                else: ring[i]=(px,py,pz-rake*max(0.,(H-py)/.74))
        hull.append(ring)
    def paint(j,i):
        if i<=2 or i>=16:return b if i==1 or i==17 else d
        if i in (3,15):return w
        if i in (4,5,13,14):return b
        if j in (0,3-1,11):return d
        if j in (5,7):return w
        if i==9 and j<3:return d
        return o
    panel(hull,paint)
    face(hull[0],d)
    # Follow the turn of the stem in strips; a fan would bridge the curve.
    tip=hull[-1]
    for i in range(len(tip)//2-1):
        face([tip[i],tip[-1-i],tip[-2-i],tip[i+1]],b if i>=2 else d)
    # inlaid waterjet channels, cooling louvres and service rail
    jet(t)
    block(t*1.82,1.16,-4.25,1.09,.215,.235,.07,b)
    block(t*1.82,1.183,-4.38,.84,.081,.032,.01,'red')
    block(t*1.82,1.26,-3.33,.87,.16,1.81,.06,o)
    block(t*1.82,1.355,-3.34,.686,.054,1.55,.017,b)
    for k in range(13):
        block(t*1.82,1.398,-3.985+k*.105,.59,.049,.063,.014,d if k%5 else s)
    for sd in [-1,1]:
        X=t*(1.82+sd*.437)
        rail([(X,1.31,-4.05),(X,1.5,-3.85),(X,1.5,-2.12),(X,1.33,-1.93)],.033,s)
        for Z in (-4.05,-3.02,-1.93):
            tube((X,1.27,Z),(X,1.36 if Z!=-3.02 else 1.5,Z),.049,b)
    # protective rubbing strake
    for k in (1,3,4,8,9):
        p0,p1=hull[k][4 if t<0 else 14],hull[k+1][4 if t<0 else 14]
        tube(p0,p1,.065,b,10)
    # A stencil conforms to both the taper and the tumblehome.
    def stencil(i,lo,hi,rect):
        A,B=hull[i],hull[i+1]
        bot,top=(5,6) if t<0 else (12,11)
        a,c=A[bot],B[bot]
        e,f=A[top],B[top]
        def at(u,v):
            u=lo+(hi-lo)*(u if t>0 else 1-u)
            bottom=add(a,mul(minus(c,a),u))
            upper=add(e,mul(minus(f,e),u))
            return add(add(bottom,mul(minus(upper,bottom),.98-.96*v)),(t*.008,0,0))
        print_on(at,rect,6)
    stencil(1,.019,.553,(1024,0,1024,256))
    stencil(3,.084,.855,(0,0,1024,256))
    stencil(8,.055,.94,(1024,768,1024,256))
    for j in range(4):
        Z=-2.73+j*.158
        tube((t*2.462,.819,Z),(t*2.439,1.13,Z+.15),.033,b,6)
    block(t*1.78,1.317,.57,.5,.12,1.59,.051,d)
    for Z in (.01,.23,.45,.67,.89,1.11):
        block(t*1.78,1.39,Z,.39,.037,.076,.01,s if Z==.01 else b)
    rail([(t*2.12,1.26,-.57),(t*2.11,1.63,-.28),(t*2,1.69,1.59),(t*1.77,1.8,3.01),(t*1.56,1.52,3.58)],.036,s)
    for Z in [.23,1.59,3.01]:
        X=t*(2.08 if Z<1 else 2 if Z<2 else 1.77)
        tube((X,1.21,Z),(X,1.68 if Z<2 else 1.8,Z),.026,d)
    # Tanks with strap fasteners, pipe unions, pressurised hoses.
    X=1.78*t
    disc(X,1.58,-2.36,.245,1.86,w,32)
    def cylinder(a,c):
        angle=.86-1.022*c
        return (X+t*.248*cos(angle),1.58+.248*sin(angle),-1.38+t*(a-.5)*.917)
    print_on(cylinder,(1024,512,1024,256),1,10)
    for Z in [-2.36,-.5]:
        m.sphere((X,1.58,Z),(.246,.246,.178),s,24,12)
    for Z in [-2.24,-2.155,-1.946,-.887,-.62]:
        disc(X,1.58,Z,.259,.072,d if Z!=-2.155 else o)
        if Z in [-1.946,-.887]:
            block(X,1.355,Z,.62,.18,.165,.035,b)
            block(X+t*.256,1.51,Z,.081,.228,.12,.016,d)
    disc(X,1.58,-2.6,.117,.14,d)
    disc(X,1.58,-2.65,.083,.09,h,8)
    rail([(X,1.58,-2.638),(X,1.64,-2.73),(X-t*.18,1.73,-2.82),(t*1.25,1.65,-2.78),(t*1.123,1.47,-2.46)],.042,b)
    rail([(t*1.21,1.3,-2.32),(t*1.19,1.55,-2.71),(t*1.19,1.55,-3.83),(t*1.36,1.27,-4.17)],.059,s)
    for Z in [-3.54,-3.39,-3.24]:
        disc(t*1.19,1.55,Z,.069,.08,u)

def cushion(x,yy,z,width,height,depth,radius):
    # Marine reserves negative wear for dry upholstery in the enamel slot.
    start=len(m.vertices)
    block(x,yy,z,width,height,depth,radius,w)
    for i in range(start,len(m.vertices)):
        m.vertices[i]=(*m.vertices[i][:-1],-1.)

def bridge():
    # Leave the view through the opposite windows open between the mullions.
    block(0,1.826,.85,1.95,.332,.722,.069,d)
    block(0,2.01,.94,1.76,.113,.463,.035,d)
    block(0,2.078,.87,.39,.154,.251,.03,b)
    for t in (-1,1):
        x=t*.504
        block(x,2.048,-.417,.592,.783,.197,.086,d)
        for row in range(3):
            cushion(x,1.963+.166*row,-.308,.418,.163,.092,.035)
        block(x,2.426,-.419,.42,.046,.174,.016,o)
        cushion(x,2.53,-.413,.367,.195,.16,.041)
        block(x,2.115,.76,.457,.28,.153,.041,b)
        block(x,2.115,.678,.367,.201,.016,.006,l)
        for j in range(4):
            block(x+(j-1.5)*.093,2.042,1.18,.061,.015,.029,.006,l if j<3 else y)
        tube((t*.94,2.763,-1.14),(t*.94,2.763,.414),.034,b)
        tube((t*.939,2.741,-1.071),(t*.939,2.741,-.493),.015,'warm')

def cabin():
    # Recessed windscreen, automotive window posts and independent brow.
    housing([(.63,0,.24,2.87,4.68,.37),(1.28,0,.26,2.96,4.6,.45),(1.43,0,.24,2.851,4.29,.4),(1.76,0,.05,2.65,3.47,.404)],lambda j,i:[d,w,o][j],b)
    housing([(1.73,0,.04,2.635,3.474,.4),(1.83,0,.032,2.611,3.443,.4),(2.81,0,-.32,2.236,2.295,.27),(2.91,0,-.32,2.246,2.26,.255)],lambda j,i:b if j!=1 else g,b)
    bridge()
    for t in [-1,1]:
        for start,end in [((.911,1.773),( .858,.838)),((1.311,1.38),(1.128,.57)),((1.31,-1.322),(1.128,-1.212)),((.912,-1.695),(.847,-1.486)),((1.307,-.26),(1.135,-.46))]:
            tube((t*start[0],1.767,start[1]),(t*end[0],2.88,end[1]),.052,b)
        # Angular overhead roll cage and rescue handles.
        rail([(1.401*t,1.39,-2.01),(1.37*t,1.72,-1.95),(1.19*t,3.025,-1.604),(.75*t,3.172,-1.53),(0,3.17,-1.53)],.072,d)
        tube((1.39*t,1.8,-1.95),(1.28*t,2.44,-1.797),.083,o)
        rail([(1.39*t,1.75,-1.96),(1.48*t,1.86,-2.19),(1.389*t,2.32,-2.064),(1.308*t,2.38,-1.83)],.027,s)
        # Chassis reinforcement, navigation lamps, bridge wing mirror
        block(t*1.284,1.51,-1.86,.231,.45,.421,.075,d)
        tube((t*1.151,2.77,.45),(t*1.516,2.72,.291),.034,d)
        block(t*1.531,2.703,.25,.117,.247,.267,.042,d)
        block(t*1.53,2.71,.39,.083,.138,.022,.01,'red' if t<0 else l)
        rail([(t*.27,1.822,1.78),(t*.346,2.062,1.56),(t*.793,2.173,1.46)],.017,d)
        tube((t*.251,2.032,1.585),(t*.846,2.18,1.438),.018,b)
    tube((0,1.773,1.78),(0,2.86,.81),.037,b)
    housing([(2.815,0,-.292,2.34,2.467,.29),(2.923,0,-.305,2.51,2.643,.35),(3.025,0,-.365,2.443,2.47,.36),(3.089,0,-.365,2.21,2.315,.34)],lambda j,i:[d,o,o][j],o)
    for t in [-1,1]:
        block(.672*t,2.891,-1.647,.61,.097,.1,.02,'red')
        block(.64*t,2.876,1.02,.623,.066,.081,.019,'warm')
        rail([(t*.951,3.024,-.921),(t*.951,3.205,-.727),(t*.951,3.205,.508),(t*.951,3.02,.635)],.024,d)
        for i in range(4):
            block(.743*t,3.094,-.66+.22*i,.174,.019,.086,.009,b)
    digits((-.415,3.093,-.387),(.651,0,0),(0,0,.68),w)
    # Stepped reveal through the door, painted surround and rubber seal.
    block(0,2.196,-1.685,1.09,1.47,.466,.141,d,opening=(2.394,.79,.66,.086))
    block(0,2.166,-1.916,.961,1.395,.125,.104,w,opening=(2.394,.755,.619,.077))
    block(0,2.375,-1.979,.81,.714,.083,.096,b,opening=(2.394,.697,.572,.063))
    face(section(0,2.394,-2.014,.71,.585,.067),g)
    block(0,1.8,-1.984,.697,.096,.057,.017,d)
    block(.197,1.8,-2.019,.11,.037,.019,.007,l)
    for t in [-1,1]:
        rail([(.619*t,1.59,-1.74),(.619*t,1.771,-1.996),(.619*t,2.43,-1.996),(.619*t,2.531,-1.692)],.034,s)
    # Radar pod, Doppler crossbar, aerials
    block(0,3.199,-1.042,.955,.175,.667,.068,d)
    for t in [-1,1]:
        tube((.39*t,3.214,-.84),(.127*t,3.827,-1.43),.058,s)
        tube((.39*t,3.214,-1.228),(.127*t,3.827,-1.43),.058,d)
        tube((.398*t,3.264,-1.25),(.533*t,4.87 if t<0 else 4.38,-1.543),.014,b,8,.006)
        tube((.398*t,3.214,-1.25),(.432*t,3.531,-1.306),.033,d)
    block(0,3.699,-1.365,.34,.35,.29,.05,d)
    block(0,3.815,-1.467,1.69,.169,.296,.05,w)
    block(0,3.811,-1.611,1.386,.082,.025,.01,b)
    for t in [-1,1]:block(.718*t,3.809,-1.619,.148,.085,.025,.01,'red' if t<0 else l)
    for yy,r,mat in [(3.889,.157,d),(3.966,.121,y),(4.067,.125,d)]:
        tube((0,yy,-1.45),(0,yy+.116,-1.45),r,mat,16)
def deck():
    # Tapered floating bridge between the two hulls
    panel([section(0,yy,z,W,H,r) for z,yy,W,H,r in [(-4.021,.61,2.76,.552,.15),(-3.576,.661,3.31,.868,.197),(-1.366,.63,3.367,.921,.157),(1.67,.69,3.267,1.018,.202),(3.61,.87,2.962,.894,.238),(4.543,1.061,2.031,.719,.187),(5.037,1.157,1.473,.47,.134)]],lambda j,i:w if i in(3,4,5) and j>=3 else d,[b,o])
    for t in [-1,1]:
        block(t*.666,.71,-4.03,1.022,.092,.032,.012,'red')
        rail([(.955*t,1.25,2.589),(1.001*t,1.73,2.682),(.79*t,1.859,4.146),(.51*t,1.83,4.65),(.51*t,1.345,4.86)],.034,s)
        tube((.907*t,1.247,3.409),(.907*t,1.801,3.409),.026,d)
        block(.579*t,1.371,3.51,.218,.168,.416,.057,b)
        disc(t*.579,1.389,3.712,.075,.041,'warm')
    block(0,1.253,2.88,1.659,.237,1.566,.098,w)
    block(0,1.387,2.748,1.19,.077,1.101,.038,b)
    block(0,1.44,2.734,1.017,.054,.937,.025,o)
    for i in [-1,1]:block(0,1.482,2.753,.51 if i==1 else .158,.016,.158 if i==1 else .51,.005,w)
    tube((0,1.373,4.285),(0,1.54,4.285),.201,d,20)
    tube((0,1.54,4.285),(0,1.566,4.285),.139,h,20)
    # Folding stern swim step and a grated dry deck
    for i in range(14):block(0,1.092,-3.722+i*.119,2.299,.049,.079,.012,d if i%5 else s)
    for i in range(5):block(0,.622,-4.094-i*.136,2.042,.092,.089,.016,d)
    for t in [-1,1]:
        tube((t*.918,.545,-4.776),(t*.918,.545,-3.811),.064,s)
        tube((t*.918,.553,-4.662),(t*.918,.24,-3.761),.038,b)
        rail([(t*1.042,.579,-4.68),(t*1.042,.986,-4.355),(t*1.042,1.066,-3.776)],.027,s)
        block(t*.61,1.183,-2.94,.943,.126,1.257,.049,d)
        # Gasketed trauma containers with corner battens and buckles
        X=t*.61
        block(X,1.484,-2.93,.883,.506,1.156,.09,u if t<0 else o)
        block(X,1.682,-2.93,.896,.07,1.171,.026,b)
        block(X,1.773,-2.93,.913,.143,1.188,.052,u if t<0 else o)
        block(X,1.851,-2.93,.5,.04,.659,.013,d)
        block(X,1.493,-3.522,.347,.126,.041,.013,d)
        block(X,1.487,-3.548,.221,.033,.031,.009,s)
        print_on(lambda a,c:(X+(a-.5)*.493,1.649-.237*c,-3.571),
                 (1024 if t<0 else 1536,256,512,256))
        for side in [-1,1]:
            xx=X+side*.299
            block(xx,1.529,-2.93,.076,.658,1.203,.03,b)
            block(xx,1.687,-3.54,.124,.204,.047,.018,s)
            block(xx,1.672,-3.572,.083,.132,.017,.006,d)
            block(xx,1.81,-2.258,.094,.077,.151,.026,h)
            block(X,1.887,-2.931,.079 if side<0 else .297,.023,.297 if side<0 else .079,.01,w)
        for j in range(4):
            if j==0:tube((t*.108,.694,-4.108),(t*.108,1.109,-3.62),.032,s)
            if t<0:block(.0,.694+.11*j,-4.106+j*.126,.509,.054,.089,.018,u if j==0 else s)

def outfitting():
    # Rubber cradle, reflective tape at the four rope anchors, slack grab line.
    def ring(a,r,z):return (r*cos(a),2.364+r*sin(a),z)
    collar(0,2.364,-2.062,.352,.05,b,64)
    for i in range(96):
        a=i*pi/48;aa=(i+1)*pi/48
        tape=abs(i%24-11.5)<3
        radius=.078 if tape else .074
        def point(theta,phi):return ring(theta,.356+radius*cos(phi),-2.141+radius*sin(phi))
        for j in range(16):
            p=j*pi/8;q=(j+1)*pi/8
            face([point(a,p),point(aa,p),point(aa,q),point(a,q)],w if tape else o)
        def cord(theta):return ring(theta,.424+.067*cos(2*theta)**2,-2.163)
        tube(cord(a),cord(aa),.0125,w,6)
        if i%24==12:
            tube(ring(a,.34,-2.06),ring(a,.449,-2.152),.024,d,9)
            m.sphere(cord(a),(.026,.026,.026),h,10,6)
    # Fairleads and bollards just inboard of the bow rails.
    for t in (-1,1):
        block(t*.847,1.408,4.068,.181,.069,.418,.027,b)
        for z in (3.968,4.168):tube((t*.847,1.41,z),(t*.847,1.526,z),.039,s,12)
        tube((t*.847,1.504,3.825),(t*.847,1.504,4.316),.043,s,12)
        # Reflector tapes and ties on both stern rails.
        for z in (-3.78,-3.65,-2.554,-2.424):
            disc(t*2.257,1.5,z,.039,.094,u,14)
        for z in (-3.27,-3.18,-3.09,-3.):disc(t*2.257,1.5,z,.038,.084,b,12)
    block(0,1.304,-3.739,1.28,.31,.089,.032,d)
    print_on(lambda a,c:((a-.5)*1.216,1.454-.289*c,-3.791),(0,768,1024,256))
    # Attach the hoist to the actual port aerial; cut a V out of the fly.
    def flag(a,c):
        f=.973-.379*c
        x=-.398-.135*f;z=-1.25-.293*f
        u=a*(1.-.294*(1.-abs(2*c-1)))
        return (x-1.04*u,3.264+1.606*f-.083*u*u,z-.64*u+.099*sin(u*8)*u)
    for v in (0,1):
        p=flag(0,v)
        m.sphere(p,(.029,.029,.029),h,12,6)
    print_on(flag,(0,256,1024,512),24,8,'pennant')

if __name__=='__main__':
    for side in [-1,1]:keel(side)
    deck()
    cabin()
    outfitting()
    mapped=[i for mat in ['transfers','pennant',g,l,'red','warm',y] for i in m.groups[mat]]
    uv=np.asarray(m.vertices)[mapped,6:8]
    bake(m,transparent={g})
    m.vertices[mapped,6:8]=uv
    slots=m.save("Kestrel")
    (ROOT/'scripts/kestrel.lua').write_text("return {"+",".join(json.dumps(k) for k in slots)+"}\n",encoding="utf8")
