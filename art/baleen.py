"""Articulated humpback, longitudinal neutral axis along +Z, metres."""
import littoral as l
from littoral import *
from scipy.interpolate import PchipInterpolator
l.start(7718)
m=l.m
# Width, dorsal height, ventral depth and lateral mouth seam from tailstock to rostrum.
profile=np.array([(-7.11,.061,.05,.03,.034),(-6.64,.297,.294,.192,.019),(-6,.275,.413,.35,.0),(-4.6,.44,.721,.61,-.09),(-3.24,.678,1.032,.866,-.112),(-2.51,.884,.921,1.04,-.117),(-.657,1.188,1.167,1.268,-.081),(1.82,1.432,1.128,1.27,0.),(2.54,1.452,1.067,1.171,.046),(3.5,1.38,.811,1.028,.116),(4.5,1.191,.539,.953,.187),(5.5,.923,.38,.668,.224),(6.23,.627,.211,.416,.249),(6.502,.253,.119,.177,.243),(6.55,.006,.008,.01,.237)])
f=PchipInterpolator(profile[:,0],profile[:,1:],axis=0)
def surface(z,u):
    w,d,v,h=f(z)
    a=sin(u)
    ventral=1+.018*cos(49*u)*min(1,max(0,z+1.326)) if a<0 else 1
    chin=1+.057*exp(-((a+.218)/.22)**2)*min(1,max(0,z-2.04))
    return (cos(u)*w*ventral*chin,h+a*(d if a>0 else v)*ventral,z)
ribbon([[surface(z,u*tau/128) for u in range(129)] for z in np.linspace(-7.11,6.55,132)],25,True,True)
for side in (-1,1):
    # Rostral tubercles and lateral jaw line.
    for j in range(18):
        z=3.18+j*.19
        s=surface(z,.156+.047*sin(j*2.71))
        p=(side*s[0],s[1],z)
        m.sphere(p,(.066,.058,.092),26 if j%3 else 27,8,6)
    for j in range(10):
        z=3.85+j*.274
        x,y,z=surface(z,1.04+.139*sin(j*1.99));m.sphere((side*x,y-.012,z),(.082,.091,.124),25,9,6)
    pts=[surface(z,-.029) for z in np.linspace(2.014,6.521,31)]
    tube([(side*x,y,z) for x,y,z in pts],[.036]*31,26,7)
    for j in range(12):
        u=-.201-j*.102
        row=[surface(z,u) for z in np.linspace(-.514+.321*cos(j*.481),6.323,38)]
        tube([(side*x,y,z) for x,y,z in row],[.011+.016*sin(i*pi/37) for i in range(38)],27,5)
    m.sphere((1.417*side,-.12,2.47),(.132,.147,.258),25,16,9)
    m.sphere((1.523*side,-.133,2.48),(.069,.073,.124),26,14,8)
    m.sphere((1.585*side,-.119,2.51),(.027,.027,.031),27,9,6)
    # Swept long pectorals and scalloped leading edge.
    for top in [-1,1]:
        rows=[]
        for k in range(38):
            a=k/37
            w=(.622+.075*sin(a*58))*(1-a**2.4)**.57+.009
            rows.append([(side*(.912+3.72*a+.09*sin(a*pi)), 
                -.221-2.231*a+1.4*a**4+top*.226*w*sin(pi*j/14),
                2.02-2.745*a-.82*a**3+w*(1-2*j/14)) for j in range(15)])
        ribbon(rows,27 if top<0 else 28,top!=side)
        rows=[]
        for k in range(37):
            a=k/36
            edge=-6.14-1.32*a*a
            back=-7.34-.94*sin(a*pi*.961)+.162*cos(a*5.4)
            rows.append([(side*(.012+a*2.456),.028+.631*a*a+top*.19*sin(pi*j/14)*(1-a**2),edge+(back-edge)*j/14) for j in range(15)])
        ribbon(rows,27 if top<0 else 25,top!=side)
    ribbon([[(side*.117*(1-j/11),.838+j*.058,-2.26-1.33*i/12-.785*j/11*(1-i/12)+.468*j/11*i/12) for i in range(13)] for j in range(12)],25)
    m.sphere((.163*side,1.111,2.722),(.122,.044,.296),26,15,8)
l.finish('Whale','Whale')
