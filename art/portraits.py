"""Procedural portrait and joint-local wardrobe for the Echoes cast.
Units 10 cm, Y up, -Z faces lens. Grid derivatives give continuous vertex normals.
Lids, lips and brows have independent topology and motion coordinates in UV0.
"""
from mesh import *
from math import sin,cos,tau,pi,exp,sqrt
from scipy.interpolate import PchipInterpolator
import random,json
R=random.Random(514)
out={}
def begin():
    global m,B,T,S
    m=Mesh();B=m.box;T=m.beam;S=m.sphere
def save(key):
    name='Echo'+key
    out[name]=m.save(name)
def grid(P,nu,nv,mat,swap=False,uv=None):
    p=np.array([[P(i/nu,j/nv) for i in range(nu+1)] for j in range(nv+1)],float)
    y,x=np.gradient(p,axis=(0,1))
    if np.max(np.linalg.norm(p[:,-1]-p[:,0],axis=-1))<.0003:
        x[:,0]=x[:,-1]=(p[:,1]-p[:,-2])*.5
    n=np.cross(x,y)*(-1 if swap else 1)
    n/=np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),.0000001)
    # The centre of a polar grid has no azimuth derivative.
    if mat=='visorGlass':
        axis=n[1,:-1].mean(axis=0)
        n[0]=axis/np.linalg.norm(axis)
    start=len(m.vertices)
    for j in range(nv+1):
        for i in range(nu+1):
            v=uv(i/nu,j/nv) if uv else (i/nu,j/nv)
            m.vertices.append((*p[j,i],*n[j,i],*v))
    idx=m.groups[mat]
    for j in range(nv):
        for i in range(nu):
            a=start+j*(nu+1)+i;b=a+nu+1
            idx.extend([a,b,a+1,b,b+1,a+1] if swap else [a,a+1,b,b,a+1,b+1])
def bez(ctrl,t):
    p=np.array(ctrl,float)
    while len(p)>1:p=(1-t)*p[:-1]+t*p[1:]
    return p[0]
def cable(ctrl,r,mat,n=12,res=8,tip=None,flat=1.0,ref=(0,0,-1)):
    def P(u,v):
        a=bez(ctrl,v);d=unit(bez(ctrl,v+.0001)-bez(ctrl,v-.0001))
        c=unit(cross(d,ref));b=cross(c,d)
        size=r if tip is None else r*(1-v)+tip*v
        return add(a,add(mul(c,size*cos(tau*u)),mul(b,size*flat*sin(tau*u))))
    grid(P,res,n,mat,True)
def profile(rows,mat,n=52,levels=24):
    s=PchipInterpolator([r[0] for r in rows],np.array(rows)[:,1:],axis=0)
    def P(u,v):
        y=rows[0][0]+(rows[-1][0]-rows[0][0])*v
        w,d,z=s(y)
        return (w*sin(tau*u),y,z-d*cos(tau*u))
    grid(P,n,levels,mat,True)
def tor(x,y,z,w,d,r,mat,H=1):
    grid(lambda u,v:(x+(w+r*cos(v*tau))*sin(u*tau),y+r*H*sin(v*tau),z-(d+r*cos(v*tau))*cos(u*tau)),56,10,mat,True)
def face(actor):
    # Cranial vault, lateral zygomatic arch, descending jaw and submental plane.
    global surf
    a=actor
    rows=[(-1.092,.018,.516,.49),(-1.055,.167,.69,.205),(-1.001,.262,.782,-.067),(-.92,.362,.794,-.317),(-.781,.506,.811,-.517),(-.631,.601,.825,-.648),(-.411,.683,.828,-.781),(-.181,.752,.835,-.863),(.011,.751,.819,-.956),(.197,.753,.836,-1.037),(.45,.777,.817,-1.067),(.689,.75,.754,-1.031),(.924,.661,.565,-.913),(1.144,.461,.31,-.732),(1.25,.253,.086,-.482),(1.286,.006,-.184,-.203)]
    shape=PchipInterpolator([r[0] for r in rows],np.array(rows)[:,1:],axis=0)
    def raw(y):
        r,f,b=shape(y)
        return r*(1+.027*a),.5*(f-b),-.5*(f+b)
    def muscle(x,y):
        X=abs(x)
        def g(cx,cy,w,h):return exp(-((X-cx)/w)**2-((y-cy)/h)**2)
        # Orbit, bridge and cartilage. Soften inner corners into the tear trough.
        v=.112*g(.328,.038,.208,.131)+.024*g(.363,-.093,.228,.066)
        v-=.056*g(.278,.164,.224,.095)+.041*g(.535,.095,.132,.13)
        v-=.042*g(.037,.136,.112,.18)
        v-=(.123+.022*a)*g(0,-.157,.103,.262)+.032*g(.07,-.226,.104,.192)
        v-=(.156-.017*a)*g(0,-.335,.107,.093)+.053*g(0,-.393,.042,.069)
        v-=.115*g(.109,-.375,.058,.063)
        v+=.043*g(.091,-.408,.036,.019)+.023*g(.166,-.398,.022,.046)
        v+=.026*g(.033,-.45,.046,.036)
        v-=.065*g(.442,-.201,.199,.157)+.048*g(.244,-.262,.141,.186)
        v+=.008*g(.437,-.456,.114,.141)+.015*a*g(.217-.39*(y+.463),-.516,.029,.114)
        # Philtrum, modiolus, chin and under-lip fold.
        v-=.062*g(0,-.604,.329,.174)+.022*g(.045,-.501,.024,.073)
        v+=.026*g(.257,-.619,.042,.043)+.034*g(.0,-.764,.179,.064)
        v-=.049*g(.031,-.928,.179,.109)+.012*g(.19,-.862,.101,.101)
        return v
    def surf(x,y):
        r,d,z=raw(y);nx=min(abs(x/r),.999999)
        return z-d*sqrt(1-nx*nx)+muscle(x,y)*(1-nx**8)
    def point(u,v):
        y=-1.092+v*2.378;ang=(u-.5)*tau;r,d,z=raw(y);x=r*sin(ang)
        return (x,y,z-d*cos(ang)+muscle(x,y)*(1-sin(ang)**8) if cos(ang)>0 else z-d*cos(ang))
    grid(point,224,172,'skin',True)
    for t in (-1,1):
        S((t*.733,-.149,.059),(.143,.281,.138),'skin',24,13)
        S((t*.092,-.409,surf(.092,-.409)-.009),(.037,.011,.016),'nostril',18,9)
        S((t*.763,-.398,-.052),(.052,.083,.043),'brass',14,9)
        # Convex cornea, nested top and bottom lids. Vertices share the blink weight.
        def eye(u,v,push=0):
            k=2*u-1; x=.321+(.167-.005*a)*k
            w=max(0,1-k*k)**.747
            y=.021*k-.007-.042*w+(.103-.006*a)*w*v+.004*sin(pi*u*2.)
            z=surf(x,y)-.008-.063*w*(.704+.296*sin(pi*v))
            return t*x,y,z-push
        grid(eye,54,16,'eye',t>0)
        for up in (0,1):
            def eyelid(u,v):
                x,y,z=eye(u,up,.003)
                w=max(0.,4*u*(1-u))**.59
                h=(.088 if up else -.071)*v*w
                zt=surf(x,y+h)+.003
                return x,y+h,z*(1-v)+zt*v-w*sin(pi*v)*(.027 if up else .018)
            grid(eyelid,52,11,'lidtop' if up else 'lidlow',t>0 if up else t<0)
            def lidmargin(u,v):
                x,y,z=eye(u,up,.008)
                return x,y+(.018 if up else -.004)*v*(.61+.79*u)*max(.0,4*u*(1-u))**.36,z-.003
            grid(lidmargin,44,3,'liner' if up else 'rim',t>0 if up else t<0,lambda u,v:(u,up))
            for j in range(24 if up else 13):
                u=.116+j/(24 if up else 13)*.887+R.uniform(-.01,.01)
                x,y,z=eye(u,up,.01)
                L=(.028+.044*u)*R.uniform(.65,1.)*(1 if up else .48)
                m.polygon([(x,y,z),(x+t*L*(u+.04),y+L*(.53 if up else -.42),z-L*.58),(x+t*.006,y+.002,z-.002)],'liner',[(u,up)]*3)
        def brow(u,v):
            x=.132+.428*u
            y=.127+.064*sin(pi*u*.886)-.017*u+.01*a+.049*v*(1-u*u)**.72*(1.-.86*exp(-u*21.))
            return t*x,y,surf(x,y)-.016
        grid(brow,44,6,'brows',t>0)
        for j in range(74):
            u=R.uniform(.02,.94);v=R.uniform(-.065,.81)
            p=brow(u,v);b=brow(min(.999,u+.048+.051*u),v+.49-u*.17)
            m.polygon([p,b,add(p,(.004*t,-.002,-.003))],'brows',[(u,v),(min(.999,u+.053),1),(u,v)])
    def mouth(u,v,kind):
        k=u*2-1;x=k*(.233+.009*a)
        w=max(0,1-k*k)**.76
        y=-.613-.006*k*k-.006*exp(-k*k*34.)+.004*sin(k*pi)
        cupid=.042+.019*exp(-((abs(k)-.263)/.237)**2)
        if kind==0:y+=(v-.5)*.022*w
        if kind==1:y+=(.006+cupid*v)*w
        if kind==-1:y+=(-.008-.071*(1-v))*w
        z=surf(x,y)-.009-w*(.023+(.023*sin(pi*v)+.006 if kind else 0))
        return x,y,z
    for kind,mat in [(0,'mouth'),(1,'lip'),(-1,'lip')]:
        grid(lambda u,v:mouth(u,v,kind),60,12,mat,True,lambda u,v:(u,v if kind==0 else (1. if kind>0 else 0.)))
    if not a:
        for j in range(69):
            x=R.uniform(-.573,.573);y=R.uniform(-.306,-.164)+.026*sin(x*16)
            if abs(x)<.14 and j%2:continue
            r=R.uniform(.0021,.0078)
            S((x,y,surf(x,y)-.002),(r,r*.841,r*.53),'freckle',6,4)
    else:
        S((.452,-.227,surf(.452,-.227)-.004),(.012,.011,.008),'freckle',10,7)
        # An adhesive strip worn on the brow after the evacuation.
        def tape(u,v):
            x=-.61+u*.184;y=.278+v*.049-u*.056
            return x,y,surf(x,y)-.007
        grid(tape,16,3,'patch',True)
def hair(a):
    # A swept crown of layered ribbons, underlocks and windblown wisps.
    def scalp(u,v):
        t=(u-.5)*tau
        h=1.966-.817*cos(t)+.033*sin(3*t)+.014*sin(11*t)
        q=.008+v*h
        return (.839*sin(q)*sin(t),.143+1.218*cos(q),.089-1.035*sin(q)*cos(t))
    grid(scalp,116,36,'hair',False)
    def lock(ctrl,r,thick,mat='hair',fibres=4,n=22):
        samples=np.asarray([bez(ctrl,j/n) for j in range(n+1)])
        d=np.gradient(samples,axis=0); d/=np.maximum(.0001,np.linalg.norm(d,axis=1,keepdims=True))
        outward=samples-np.array([0,.187,.195])
        c=np.cross(d,outward)
        c/=np.maximum(.0001,np.linalg.norm(c,axis=1,keepdims=True))
        b=np.cross(c,d)
        def strand(u,v):
            i=round(v*n)
            taper=.016+(1-v)**.671*(.75+.38*sin(pi*v))
            return samples[i]+(c[i]*r*cos(tau*u)+b[i]*thick*sin(tau*u))*taper
        grid(strand,10,n,mat,True)
        for f in range(fibres):
            lateral=R.uniform(-.89,.89);stray=R.uniform(.012,.077)
            offset=R.uniform(-.6,.6);w=R.uniform(.0012,.0042)
            def filament(u,v):
                i=round(v*n)
                f=(1-v)**.68
                k=.72+.39*sin(pi*v)
                return samples[i]+c[i]*(r*(lateral*k*f+v*offset)+(u-.5)*w*2*f)+b[i]*(thick*sqrt(1-lateral*lateral)*k*f+.006+stray*sin(pi*v))
            grid(filament,1,n,'hair2' if R.random()<.32 else mat,True)
    t=-1 if a else 1
    # Directional part at one temple. Shape the forehead with one broad S curve.
    for i in range(19):
        u=i/18
        x=.47+.445*u
        hang=.156-.76*u+.129*sin(11*u)+R.uniform(-.09,.135)
        pts=[(-.403*t,1.062,-.508),((-.216+.238*u)*t,1.246+.35*u,-1.062+.16*u),
            ((.283+.693*u)*t,.671+.56*u,-1.196+.208*u),((x-.12+.131*sin(u*4))*t,.293+.298*u,-.894+.384*u),
            (x*t,hang,-.839+.65*u)]
        lock(pts,.107+u*.117,.083+.06*u,'hair' if i%5 else 'hair2',7)
    for i in range(11):
        u=i/10
        pts=[(-.391*t,1.074,-.463),(-.769*t,1.08+.15*u,-.667),(-.87*t,.649,-.903+.336*u),((-.622-.186*u)*t,.21-.416*u+.133*sin(i*3),-.642+.49*u)]
        lock(pts,.151,.105,'hair' if i%4 else 'hair2',6)
    for side in [-1,1]:
        for i in range(17):
            f=i/16;ang=side*(1.05+f*2.119)
            pts=[(-.269*t,1.244,-.293),(.959*side,1.388,-.444+f*1.174),(.993*sin(ang),.712,.152-1.061*cos(ang)),
                 (.929*sin(ang),.037,.164-1.023*cos(ang)),(.844*sin(ang)+.09*t,-.733-.277*sin(4*f)-.119*sin(13*i)-a*.31,.164-1.031*cos(ang))]
            lock(pts,.192,.127,'hair' if i%5 else 'hair2',6)
        for i in range(6):
            u=i/5.
            x=(.704+.12*u)*side
            pts=[(-.266*t,1.03,-.64),(.923*side,.957,-.916+u*.212),(.69*side,.107,-.478-u*.08),(.69*side,-.277,-.562+.184*u),(x,-.809+.51*u+.11*sin(i*3),-.481+.203*u)]
            lock(pts,.061,.052,'hair' if i%4 else 'hair2',4)
        for i in range(7):
            u=i/6
            pts=[(.785*side,.168,.113),(.859*side,-.261,.237),(1.222*side,-.62+u*.16,.412),((1.019+u*.311)*side,-.982+a*.254+.162*sin(i*2),.588)]
            lock(pts,.094,.056,'hair',5,15)
    # Loose slivers at the part, with a few fine hairs crossing the temple.
    for j in range(12):
        f=j/11
        pts=[(-.399*t,1.075,-.509),(-.196*t,1.405,-1.067),(.037*t,.42+.21*f,-1.329),((.166+f*.596)*t,.249+.119*cos(f*9),-.906+.266*f)]
        lock(pts,.012+.02*f,.016,'hair' if j%3 else 'hair2',3)
    for j in range(20):
        u=j/19
        x=(.156+.519*u)*t
        low=.292+.156*u+.124*sin(9*u)+R.uniform(-.076,.04)
        pts=[(-.437*t,1.052,-.449),(-.056*t,1.361,-1.287),(-.138*t,.606,-1.146),((.081+.39*u)*t,.596,-.976), (x,low,-.891+.267*u)]
        lock(pts,.074,.037,'hair' if j%5 else 'hair2',3)
    for j in range(19):
        u=j/18
        pts=[(-.463*t,1.038,-.466),(-.692*t,1.018,-1.114),(-.284*t,.59,-1.059),(-(.392+.297*u)*t,.292+.233*cos(6*u)+.007*j,-.899+.273*u)]
        lock(pts,.024 if j%3 else .057,.032,'hair2' if j%5==1 else 'hair',4)
    if a:
        # Eight loops gather the operator's hair into a loose knot.
        S((-.37,1.056,.751),(.624,.59,.634),'hair',34,19)
        for i in range(17):
            p=tau*i/17
            lock([(-.36,.727,.579),(-.359+1.07*cos(p),1.042,.704+1.26*sin(p)),(-.33+.56*cos(p),1.91,.781+.594*sin(p)),(-.353,1.567,.72)],.199,.154,'hair2' if i%4==0 else 'hair',4)
        tor(-.346,.937,.735,.527,.527,.064,'brass')
    else:
        # Twin brass clips hold the short side off the headset.
        for j in range(2):
            cable([(-.55,.566+j*.075,-.784),(-.681,.505+j*.079,-.714),(-.785,.485+j*.063,-.555)],.016,'brass',12,6)
def goggles():
    # Twin curved anti-glare visors with cast surrounds, articulated nose bridge.
    def band(u,v):
        t=(u-.5)*tau
        return (1.005*sin(t),.618+.237*v+.12*cos(t),.081-1.119*cos(t))
    grid(band,76,7,'seal',True)
    for t in (-1,1):
        def lens(r,u,d):
            x=.375+.339*r*cos(tau*u)
            y=.802+.224*r*sin(tau*u)+.086*(x-.327)
            return (x*t,y,-1.315+.602*x*x+.466*(y-.787)+d+.056*r*r)
        grid(lambda u,v:lens(v,u,0),50,9,'visorGlass',t<0)
        for rad,dep,thick,mat in [(1.17,.047,.098,'seal'),(1.103,-.006,.046,'steel'),(.988,-.018,.026,'seal'),(1.21,.005,.019,'brass')]:
            grid(lambda u,v:lens(rad+thick*3.1*cos(v*tau),u,dep+thick*sin(v*tau)),58,12,mat,t>0)
        for k in range(5):
            S(lens(1.125,k/5+.024,-.058),(.018,.018,.019),'trim',8,6)
        cable([(t*.068,.812,-1.248),(0,.891,-1.263),(-t*.068,.807,-1.251)],.035,'steel',8,7)
        B(.814*t,.742,-.78,.096,.196,.258,'seal')
        for y in [.78,.85]:B(t*.812,y,-.919,.128,.032,.022,'trim')
def headset(a):
    if not a:goggles()
    else:
        # Ivory ceramic service badge on the hair.
        for j in [0,1]:
            cable([(.562,.529+.081*j,-.73),(.695,.481+.071*j,-.711),(.796,.431+.076*j,-.579)],.022,'trim',12,6)
        B(.69,.383,-.764,.037,.21,.033,'shell')

    for t in [-1,1]:
        for x,r,mat,length in [(.788,.347,'seal',.211),(.961,.321,'shell',.105),(1.055,.29,'steel',.072),(1.104,.251,'seal',.057),(1.157,.194,'shell',.028),(1.186,.132,'trim',.016)]:
            T((x*t,-.093,.049),((x+length)*t,-.093,.049),r,mat,36)
        for j in range(12):
            a1=tau*j/12
            S((1.143*t,-.093+cos(a1)*.269,.049+sin(a1)*.269),(.022,.022,.022),'seal',8,6)
        B(1.201*t,-.121,.049,.016,.048,.16,'led')
        if not a:
            cable([(1.034*t,.129,.135),(.999*t,1.211,.22),(.53*t,1.453,.34),(0,1.407,.417)],.071,'seal',18,10,flat=1.7)
            cable([(1.064*t,.132,.149),(1.043*t,1.274,.275),(.571*t,1.436,.365),(0,1.473,.417)],.032,'shell',18,10)
    t=1 if a else -1
    cable([(t*1.029,-.238,-.038),(t*1.128,-.527,-.694),(t*.856,-.79,-.953),(t*.465,-.714,-1.063)],.026,'steel',22,8)
    S((t*.411,-.713,-1.066),(.124,.053,.061),'seal',24,13)
    S((t*.353,-.703,-1.141),(.035,.016,.008),'led',12,6)
def jacket(a):
    # pivot at sternum, clavicle at y=0, neck pivot y=1.08
    profile([(-5.924,.412,.503,0),(-5.475,1.46,1.01,0),(-4.21,1.341,.943,0),(-3.262,1.392,.911,0),(-1.346,1.762,1.169,-.092),(-.462,1.928,.981,0),(-.22,1.966,.932,0),(.155,1.51,.854,.067),(.39,.67,.55,.079)],'cloth')
    profile([(.011,.499,.471,.065),(.458,.448,.46,.058),(1.207,.387,.397,.061),(1.613,.474,.433,.057)],'neck')
    for i in range(5):tor(0,.246+i*.087,0,.672-i*.026,.658-i*.026,.117,'seal',.51)
    tor(0,.469,0,1.132,1.041,.138,'seal')
    tor(0,.354,0,1.11,1.016,.153,'steel',.63)
    tor(0,.2,0,1.144,1.041,.147,'shell')
    tor(0,.146,0,1.171,1.067,.144,'trim',.46)
    for t in [-1,1]:
        cable([(t*1.54,-4.598,-.251),(t*1.34,-2.848,-1.231),(t*1.029,-.707,-1.235),(t*1.409,.591,.046),(t*1.26,.072,.747)],.472,'shell',29,20,flat=.81,ref=(1,0,0))
        cable([(t*1.468,-4.462,-.559),(t*1.22,-1.841,-1.717),(t*1.159,-.214,-1.281),(t*1.41,.477,-.286)],.154,'seal',26,14,flat=.28)
        for j in range(4):
            B(t*1.198,-1.411+j*.156,-1.258,.359,.038,.152,'trim' if j!=2 else 'shell')
        for k in range(2):tor(0,-3.66-k*.173,0,1.531,.986,.074,'seal')
        B(t*.573,-2.167,-1.173,.853,.674,.282,'trim' if a else 'seal')
        B(t*.573,-2.081,-1.331,.743,.526,.072,'cloth')
        for j in range(3): B(t*.575,-1.951+j*.105,-1.388,.541-.122*j,.033,.038,'led' if j==2 else 'steel')
        cable([(t*1.12,.357,.697),(t*1.617,.868,.987),(t*2.127,-1.774,1.481),(t*1.327,-2.949,.241)],.157,'seal')
        S((t*1.291,-.119,.336),(.618,.622,.515),'shell',24,16)
    # Folded sailcloth storm hood with separate piping and a raised padded lining.
    for k in range(4):
        def hood(u,v):
            t=tau*(u-.5)
            x=sin(t);z=-cos(t)
            front=exp(-abs(t)**1.41*2.4)
            y=.333-.083*k+.948*(1-front)-.512*front
            y+=.08*sin(5*t+.62*k)+.038*sin(11*t+1.31*k)+.071*x
            lift=sin(pi*v)*.072
            w=(1.282+.069*k+.106*sin(2*t)+.084*sin(4*t))*(1-.106*v)+lift
            return (x*w,y+v*.273,z*(w*.902+.142*front)+.263)
        grid(hood,90,7,'fabric' if k else 'lining',False)
        for j in [0,1]:
            def hem(u,v):
                x,y,z=hood(u,.884+j*.069)
                return x*1.013,y+v*.011,z*1.013
            grid(hem,104,1,'thread' if k!=1 else 'seal',True)
    for side in [-1,1]:
        # Reflective shoulder tapes, body harness with a brass buckle and cable fittings.
        for j in range(2):
            cable([(side*(1.298+.114*j),.58,-.385),(side*(1.456+.071*j),.347,-1.176),(side*(1.182+.149*j),-.822,-1.481),(side*(1.025+.136*j),-2.08,-1.392)],.058,'thread' if j else 'seal',20,9,flat=.42)
        for j in range(3):
            B(side*1.281,-.511+.108*j,-1.28,.322, .073,.163,'trim' if j%2 else 'brass')
    # Gathered neck gaiter, terraced folds and bright topstitch.
    def gaiter(u,v):
        t=(u-.5)*tau;cut=.19*sin(t*2-.6)+.131*sin(4*t+.39)
        y=.284+.549*v+cut*(.616*v+.3)-.128*cos(t)+.032*sin(12*t+v)
        fold=sin(v*19.2+2.4*sin(3*t)+t*2.0)
        r=1.079-.384*v+.058*fold+.053*sin(t*6+v*3)+.024*sin(8*t-7*v)
        return (sin(t)*r,y,-cos(t)*r+.044)
    grid(gaiter,105,36,'fabric',True)
    for j in range(3):
        def seam(u,v):
            x,y,z=gaiter(u,.897+j*.043+v*.019)
            return x*1.012,y,z*1.012
        grid(seam,108,1,'thread' if j==1 else 'lining',True)
    for s in [-1,1]:
        cable([(s*1.146,.665,-.916),(s*.881,.238,-1.071),(s*.645,-.433,-1.248),(s*.668,-.832,-1.28)],.043,'seal',20)
        for j in range(3):
            T((s*.67,-.75+j*.063,-1.284),(s*.67,-.695+j*.063,-1.28),.073,'brass' if j==0 else 'steel',11)
    # Harness, zipper and survival ID at centre front
    B(0,-2.944,-1.102,.154,2.828,.137,'steel')
    for i in range(14):B(.024*(-1)**i,-2.728+i*.171,-1.227,.115,.045,.101,'seal')
    B(0,-.412,-1.195,.549,.69,.19,'seal')
    B(0,-.215,-1.302,.373,.391,.068,'shell')
    B(0,-.114,-1.351,.263,.081,.03,'led')
def limb(part):
    if part=='Sleeve':
        profile([(-2.93,.386,.366,0),(-2.64,.484,.462,0),(-2.391,.44,.446,0),(-2.134,.532,.503,0),(-1.912,.462,.478,0),(-.85,.569,.551,0),(-.613,.601,.599,0),(.042,.555,.541,0),(.464,.171,.177,0)],'cloth')
        S((0,-.19,0),(.647,.699,.641),'shell',24,16)
        for y in [-.769,-.946,-1.06]: tor(0,y,0,.566,.551,.061,'trim' if y==-.946 else 'seal')
        B(0,-1.773,-.52,.56,.496,.105,'seal')
        B(0,-1.611,-.601,.368,.119,.088,'trim')
        B(0,-1.73,-.601,.119,.367,.088,'trim')
        S((0,-2.686,0),(.472,.474,.473),'seal')
    elif part=='Cuff':
        profile([(-2.479,.301,.278,0),(-2.053,.38,.37,0),(-1.754,.351,.362,0),(-1.522,.411,.431,0),(-1.33,.434,.439,0),(-.825,.493,.491,0),(-.591,.468,.466,0),(-.282,.503,.501,0),(0,.392,.398,0),(.222,.129,.133,0)],'cloth')
        for i,width in enumerate([.342,.346,.35,.386,.426]):
            tor(0,-2.318+i*.139,0,width,width,.078,'trim' if i==2 else 'seal')
        B(0,-2.257,-.447,.426,.671,.151,'steel')
        B(0,-2.18,-.528,.339,.537,.051,'seal')
        for i in range(3):B(0,-2.089+i*.143,-.563,.183,.041,.045,'led')
        tor(0,-.538,0,.477,.461,.094,'shell')
def hand(t):
    S((0,-.277,.014),(.336,.468,.197),'seal',32,16)
    S((0,-.296,-.106),(.274,.289,.161),'cloth',24,12)
    for i in range(4):
        x=(i-1.5)*.144*t;length=[.599,.699,.618,.503][i]
        end=(x*1.208,-.616-length,.135)
        cable([(x,-.464,0),(x*1.267,-.739,-.084),(x*1.239,-.57-length,.007),end],.083,'seal',10,10,.062)
        S(end,(.064,.073,.066),'seal',10,6)
        S((x,-.558,-.12),(.067,.102,.062),'shell',12,8)
    cable([(-.204*t,-.172,.029),(-.431*t,-.293,0),(-.457*t,-.661,.146)],.131,'seal',10,10,.092)
    S((-.457*t,-.661,.146),(.088,.093,.091),'seal',10,6)
def bench():
    # Windowed chart house and medical relay. A coherent layered backdrop even on reverse angles.
    B(0,-6.18,4.04,4.441,6.641,.823,'seal')
    for t in [-1,1]:
        S((t*1.761,-3.034,3.191),(.672,3.328,.982),'cloth')
        S((t*1.69,-.116,3.172),(.394,.731,.561),'shell')
        for i in range(3):
            x=t*(4.18+i*3.876)
            T((x,-5.12,5.19),(x*1.158,6.44,7.81),.242,'steel',8)
            T((x+t*.202,-5.12,5.137),(x*1.158+t*.21,6.44,7.759),.091,'seal')
            B(x,-3.66,5.172,2.58,1.051,.75,'seal')
            for j in range(8):B(x-1.046+.298*j,-3.217,4.746,.187,.071+.311*R.random(),.14,'led' if j%4 else 'warm')
        for y in [-3.23,-1.976,3.71,4.56]:
            B(t*8.46,y,6.867,17.023,.246,.302,'steel')
            if y==3.71:B(t*7,y-.109,6.614,9.412,.093,.157,'trim')
        B(t*8.371,-6.16,2,.681,12.708,4.175,'seal')
        for i in range(7):
            B(t*7.84,2.104-i*1.302,1.48,.246,.31,.363,'warm' if i%4==0 else 'led')
        for j in range(5):
            cable([(t*(3.167+j*.261),4.417,6),(t*3.9,2.7,5.73),(t*8.36,-.395+1.12*j,3.258)],.036+.023*(j%2),'seal')
    B(0,-7.211,-4.233,15.31,3.441,3.91,'seal')
    B(0,-3.804,-4.243,15.351,.236,3.966,'steel')
    for t in [-1,1]:
        for i in range(9):
            x=t*(.381+i*.441)
            B(x,-3.59,-4.34,.32,.171,.354,'led' if i%4 else 'warm')
            B(x,-3.59,-4.891,.332,.253,.391,'seal')
        for j in range(3):
            B(t*3.531,-3.56+j*.212,-3.042,1.213,.162,.842,'seal')
            B(t*3.531,-3.555+j*.212,-2.611,.731,.063,.043,'led')
    for j in range(5):
        T((0,-3.56,-3.17),(0,-3.51+j*.037,-3.17),.537-j*.059,['seal','steel','shell','seal','warm'][j],24)
if __name__=='__main__':
    for a in [0,1]:
        begin();face(a);hair(a);headset(a);save('Face'+str(a))
        begin();jacket(a);save('Jacket'+str(a))
    for p in ['Sleeve','Cuff']:begin();limb(p);save(p)
    for t in [-1,1]:begin();hand(t);save('Left' if t<0 else 'Right')
    begin();bench();save('Cabin')
    (ROOT/'scripts/portraits.lua').write_text('return {\n'+''.join('  '+k+'={'+','.join(map(repr,v))+'},\n' for k,v in out.items())+'}\n',encoding='utf8')
