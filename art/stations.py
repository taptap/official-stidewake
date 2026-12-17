"""The hydrophone, tidal alternator and the nursery launch. +Z into the bay."""
from shipyard import *
import shipyard as kit
def start():
    global B,T,S,m
    begin();B,T,S,m=kit.B,kit.T,kit.S,kit.m
def ring(x,y,z,r,width,c,count=40):
    def p(a):return (x+r*cos(a),y+r*sin(a),z)
    for j in range(count):T(p(j*tau/count),p((j+1)*tau/count),width,c,8)
def bell():
    start()
    for y,r,h,c in [(-2,3.9,2.35,'tar'),(.35,4.13,.46,'rust'),(.81,4.04,.18,'ochre'),(.99,3.71,.25,'ash'),(1.24,2.71,.39,'iron'),(1.63,1.84,2.11,'rust'),(3.74,2.03,.32,'bone'),(4.06,1.99,.13,'warm'),(4.19,1.72,.57,'iron'),(4.76,.457,5.868,'nickel')]:
        drum(0,y,0,r,h,c,32)
    for j in range(12):
        a=j*tau/12;X=cos(a);Z=sin(a)
        T((X*3.3,1.167,Z*3.3),(X*2.14,3.831,Z*2.14),.163,'iron')
        if j%2==0:
            S((X*3.92,.43,Z*3.92),(.408,.53,.406),'tar',12,6)
            drum(X*2.97,1.267,Z*2.97,.087,1.94,'ochre',7)
            drum(X*2.97,3.19,Z*2.97,.128,.26,'amber',7)
    for j in range(7):
        drum(0,5+j*.51,0,1.014-.064*j,.186,'tar',16)
    for r,w,c in [(3.19,.21,'iron'),(2.89,.064,'ochre'),(2.46,.12,'ash'),(2.22,.073,'aqua'),(.83,.146,'iron')]:
        ring(0,10,-.88,r,w,c)
    for j in range(8):
        a=tau*j/8
        T((0,10,-.62),(3.21*cos(a),10+3.21*sin(a),-.88),.086,'nickel')
    S((0,10,-1.03),(.716,.71,.733),'ochre',16,10)
    for t in [-1,1]:
        T((t*2.28,1.17,0),(t*1.57,7.611,-.87),.142,'ash')
        line((t*3.08,1.33,0),(t*3.1,10,-.88),.051,'tar',.82)
    save('Receiver')
def dynamo():
    start()
    for y,r,h,c in [(-5,10.17,5.68,'iron'),(.68,10.357,.66,'rust'),(1.34,10.58,.39,'ochre'),(1.73,10.1,.33,'tar'),(2.06,9.85,.74,'ash'),(2.8,7.36,.49,'iron')]:
        drum(0,y,0,r,h,c,36)
    for j in range(22):
        a=tau*j/22;X=9.42*cos(a);Z=9.42*sin(a)
        drum(X,2.774,Z,.083,1.31,'nickel',6)
        T((X,4.085,Z),(9.42*cos(a+tau/22),4.085,9.42*sin(a+tau/22)),.074,'bone')
        if j%3==0:drum(X,4.085,Z,.115,.229,'amber')
    for z in [-2.31,2.31]:
        ring(0,19,z,15.65,.508,'ash',60)
        ring(0,19,z,14.55,.256,'iron',60)
    for t in [-1,1]:
        for z in [-2.31,2.31]:
            T((t*6.132,2.81,z),(0,20.32,z),.927,'iron',8)
            T((t*6.13,2.81,z-.83),(0,20.32,z-.82),.183,'ochre',6)
            T((t*5.37,2.9,z),(t*11.46,9.934,z),.426,'nickel')
            line((t*15,17,z),(t*7.96,2.83,z),.095,'tar',1.)
        B(t*4.6,4.51,-3.67,3.23,2.415,1.75,'rust')
        B(t*4.6,5.68,-4.55,2.646,.71,.21,'glass')
        for i in range(6):B(t*4.6-1.+i*.4,5.65,-4.74,.131,.812,.241,'iron')
        T((t*4.22,3.19,0),(t*4.22,39,0),.104,'iron')
        drum(t*4.22,39,0,.183,.467,'red',8)
        line((t*4.22,39,0),(t*14.63,24,1.06),.067,'tar',1.66)
    for i in range(48):
        a=i*tau/48;c=i%6==0
        def p(a,r,z):return (cos(a)*r,19+sin(a)*r,z)
        T(p(a,15.62,-2.43),p(a,15.62,2.43),.249,'iron')
        T(p(a,14.58,-2.412),p(a+.112,15.64,-2.415),.162,'rust')
        if c:
            T(p(a,16.094,-2.89),p(a,16.094,2.89),1.483,'rust',8)
            T(p(a,16.094,-2.937),p(a,16.094,2.944),1.08,'tar',8)
            T(p(a,16.094,-3.),p(a,16.094,2.99),.682,'ochre',8)
    T((0,19,4),(0,19,-3),2.844,'iron',24)
    save('Dynamo')
    start()
    for j in range(11):
        a=j*tau/11
        for k in range(9):
            def p(u,v):
                A=a+u*.414+v*(.48-u*.241)
                r=2.45+11.31*u
                return (cos(A)*r,sin(A)*r,v*1.546-.695)
            lo=k/9;hi=(k+1)/9
            fin(p(lo,0),p(hi,0),p(hi,1),p(lo,1),'ochre' if k==7 else 'bone' if k>=8 else 'ash')
            T(p(lo,0),p(hi,0),.14,'iron')
        T(p(0,0),p(1,0),.088,'nickel')
    ring(0,0,0,13.95,.348,'iron',52)
    ring(0,0,-.37,13.95,.098,'aqua',52)
    T((0,0,-4),(0,0,-2.81),2.65,'ochre',20)
    T((0,0,-4.06),(0,0,-4),2.19,'tar',20)
    ring(0,0,-4.15,1.873,.122,'warm')
    for i in range(7):
        a=i*tau/7
        T((0,0,-4.23),(1.54*cos(a),1.54*sin(a),-4.23),.12,'nickel')
    save('Impeller')
def launch():
    start()
    for t in [-1,1]:
        T((t*1.39,.05,-2.37),(t*1.39,.05,2.37),.522,'tar',14)
        for z in [-2.37,2.37]:S((t*1.39,.05,z),(.52,.52,.612),'rust',12,9)
        for z in [-1.98,0,1.98]:
            T((t*1.39,.05,z-.161),(t*1.39,.05,z+.161),.555,'ochre',14)
            T((t*1.41,.435,z),(t*.61,1.526,z*.65),.089,'ash')
    T((0,.739,-1.51),(0,.739,1.51),1.235,'bone',28)
    for t in [-1,1]:
        S((0,.739,t*1.51),(1.237,1.237,.94),'ochre',24,12)
        T((0,.739,t*1.141),(0,.739,t*1.44),1.267,'rust',28)
        T((0,.739,t*2.21),(0,.739,t*2.37),.729,'iron',20)
        ring(0,.739,t*2.396,.56,.067,'warm')
        for k in [-1,0,1]:
            T((t*1.145,1.076,k*.703),(t*1.246,1.075,k*.703),.267,'glass',14)
    B(0,1.926,0,1.142,.39,1.35,'iron')
    drum(0,2.31,0,.362,.261,'aqua')
    save('Tender')
def garden():
    start()
    # Tree rooted in a former freshwater tank on the pier
    for y,r,h,c in [(0,1.9,.281,'tar'),(.281,1.7,1.71,'rust'),(1.991,1.857,.361,'ash'),(2.352,1.789,.141,'ochre')]:
        drum(0,y,0,r,h,c,16)
    def branch(p,dir,thick,level):
        q=add(p,dir)
        T(p,q,thick,'bark',7,thick*.748)
        if level>0:
            for j in range(3):
                a=rand(0,tau);l=rand(1.17,2.34)*level*.41
                branch(q,(dir[0]*.47+l*cos(a),rand(.47,1.07)*level*.69,dir[2]*.46+l*sin(a)),thick*.57,level-1)
        else:
            # Silhouettes of folded waxy leaves, arranged on short alternate stems.
            for side in range(6):
                a=(side+rand(-.32,.32))*tau/6
                length=rand(.74,1.54)
                v=(length*cos(a),rand(-.48,1.13),length*sin(a))
                T(q,add(q,v),.043,'bark',5,.012)
                for j in range(11):
                    u=(j+.51)/11
                    phi=a+(1 if j%2 else -1)*rand(.59,1.6)
                    L=rand(.42,.91)*(1.09-u*.38);w=L*rand(.17,.293)
                    along=(cos(phi)*L,rand(-.09,.414),sin(phi)*L)
                    perp=(-sin(phi)*w,rand(-.045,.045),cos(phi)*w)
                    p=add(q,mul(v,u))
                    tip=add(p,along)
                    mid=add(add(p,mul(along,.537)),(0,.088,0))
                    m1=add(add(p,mul(along,.308)),(0,.014,0))
                    m2=add(add(p,mul(along,.755)),(0,.042,0))
                    mat='sprout' if u>.672 and rand(0,1)<.44 else 'leaf'
                    for s in [-1,1]:
                        l=add(m1,mul(perp,s));r=add(m2,mul(perp,s*.743))
                        fin(p,l,r,mid,mat)
                        fin(mid,r,tip,add(mid,(0,.008,0)),mat)
    branch((0,2.411,0),(.243,2.24,.408),.301,3)
    for j in range(174):
        a=rand(0,tau);r=rand(.33,1.54);p=(r*cos(a),2.428,r*sin(a))
        b=add(p,(.274*cos(a),rand(.261,.64),.331*sin(a)))
        u=(-.081*sin(a),0,.081*cos(a))
        fin(p,add(b,u),add(b,(.224*cos(a),rand(-.09,.38),.183*sin(a))),minus(b,u),'leaf')
    for j in range(12):
        a=j*tau/12
        T((1.695*cos(a),.364,1.695*sin(a)),(1.695*cos(a),2.171,1.695*sin(a)),.067,'nickel',7)
    save('Orchard')
bell();dynamo();launch();garden()
with (ROOT/'scripts/props.lua').open('w') as f:
    f.write('return {\n'+''.join(k+'={'+','.join(map(repr,v))+'},\n' for k,v in catalog.items())+'}\n')
