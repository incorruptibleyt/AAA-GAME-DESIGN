import sys; from build import *
HC=(.185,-.115,.15); HR=rot(.12,.16,-.22)      # the head's place and turn: chin on its paws, facing the room
def fur(p,f=60,a=.0022,st=(.35,1,1)): return a*(fbm(p*V(*st),f,3,2)-.5)*2
def body(p):
    d=ell(p,(-.165,.005,.11),(.135,.12,.112)); d=U(d,ell(p,(-.02,.012,.112),(.17,.105,.1)),.07)
    d=U(d,ell(p,(.12,-.005,.1),(.115,.105,.098)),.06); d=U(d,ell(p,(.17,-.05,.1),(.075,.07,.075)),.05)
    th=ell(p,(-.15,-.075,.082),(.092,.055,.08)); d=U(d,th,.018)                                   # thigh
    d=U(d,tube(p,[(-.2,-.115,.026),(-.1,-.135,.024),(-.055,-.14,.026)],[.024,.025,.031],.01),.032) # hind foot
    d=U(d,tube(p,[(.08,-.07,.05),(.1,-.135,.032),(.13,-.165,.032)],[.036,.029,.034],.01),.02)       # tucked paw
    d=U(d,tube(p,curve([(.235,-.03,.07),(.285,-.12,.045),(.3,-.185,.012),(.302,-.2,-.05),(.3,-.202,-.085)],4),list(np.linspace(.04,.027,16))+[.036],.01),.025) # dangling paw
    d=U(d,tube(p,curve([(-.26,.05,.06),(-.315,-.02,.036),(-.31,-.11,.032),(-.27,-.175,.022)],5),[.036]*4+[.031]*12,.01),.02)
    for cx,cy,cz,dy,dz in ((-.05,-.152,.022,-.012,0),(.131,-.18,.028,-.014,0),(.3,-.212,-.1,-.014,-.012)):
        for k in (-1,0,1): d=U(d,sph(p,(cx+k*.0165,cy+dy*(1.2 if k==0 else .8),cz+dz),.0135),.005)  # toes
    return d+fur(p)
TAIL=curve([(-.27,-.175,.022),(-.262,-.207,-.03),(-.275,-.212,-.12),(-.262,-.212,-.2),(-.205,-.212,-.245),(-.155,-.212,-.222)],6); TR=list(np.linspace(.031,.028,len(TAIL)-4))+[.028,.026,.021,.012]
def tail(p): return tube(p,TAIL,TR,.008)+fur(p,st=(1,1,.35))
def hl(p): return (p-V(*HC))@HR
def ear(q,s,inner=False):
    e=cap(q*V(1,1.55,1),(s*.056,.0,.05),(s*.09,.008,.138),.046,.009)*.7
    c=cap(q*V(1,1.3,1),(s*.058,-.042,.055),(s*.085,-.018,.128),.03,.004)*.75
    return S(e,c,.008)
def head(p):
    q=hl(p); d=ell(q,(0,0,0),(.106,.09,.086)); d=U(d,ell(q,(0,.0,.03),(.085,.075,.062)),.04)
    for s in (-1,1):
        d=U(d,ell(q,(s*.052,-.042,-.028),(.054,.048,.042)),.03)
        d=U(d,cap(q,(s*.085,-.02,-.03),(s*.128,-.012,-.046),.024,.003),.02); d=U(d,cap(q,(s*.085,-.015,-.005),(s*.126,-.004,-.014),.022,.003),.02)  # cheek tufts
        d=U(d,ear(q,s),.014)
        d=U(d,ell(q,(s*.043,-.072,.014),(.028,.018,.021)),.012)                   # closed lids
    for s in (-1,1): d=U(d,ell(q,(s*.0195,-.088,-.026),(.026,.024,.021)),.008)
    d=U(d,ell(q,(0,-.08,-.046),(.018,.016,.012)),.01); d=U(d,ell(q,(0,-.085,0),(.017,.022,.02)),.02)
    d=U(d,ell(q,(0,-.108,-.010),(.0115,.0075,.0075)),.004)
    d=S(d,cap(q,(0,-.112,-.018),(0,-.112,-.036),.0022),.004)
    return d+fur(p)
def eyes(p):
    q=hl(p); return np.minimum(*[ell(q,(s*.043,-.0755,.013),(.0235,.0185,.0215)) for s in (-1,1)])
def whisk(p):
    q=hl(p); d=None
    for s in (-1,1):
        for k,(z,dz) in enumerate(((-.018,.02),(-.026,-.006),(-.034,-.03))):
            e=tube(q,curve([(s*.034,-.1,z),(s*.09,-.098,z+dz*.7),(s*.15,-.07,z+dz*.9)],3),[.0026,.0026,.0024,.0022,.002,.0017,.0014]); d=e if d is None else U(d,e)
    return d
O,ST,CR,PK,IN=rgb('F0882A'),rgb('A8430F'),rgb('FFF1DC'),rgb('EE8E88'),rgb('3A1A12')
def coat(p,s,m): 
    b=mix(rgb('D96A1C'),rgb('FFA544'),sm(.3,.7,fbm(p*V(.4,1,1),45,9,2))); return mix(b,ST,s*m)
def body_col(p,N,A,cv):
    x,y,z=p.T; w=(fbm(p,14,2,2)-.5)
    s=sm(.28,.5,np.sin((x+.18*(z-.1)*np.sign(x+.02)+w*.06)*2*np.pi/.074)-.1+w*.5); m=sm(.06,.1,z+w*.04)*sm(-.02,.25,N[:,2]+.35+w)
    c=coat(p,s,m)
    leg=sm(-.1,-.13,y)*sm(.055,.03,z); 
    cream=np.maximum(sm(.055,.035,ln((p-V(.125,-.168,.03)))),sm(.062,.045,ln(p-V(.3,-.205,-.088)))); cream=np.maximum(cream,sm(.052,.036,ln(p-V(-.05,-.145,.026))))
    cream=np.maximum(cream,sm(.075,.045,ln((p-V(.17,-.11,.055))*V(.8,1,1)))*sm(.262,.235,x)); cream=np.maximum(cream,sm(.02,.008,z)*(x>-.24)*(x<.24)*(y<0)*sm(-.02,0,z+.02))
    c=mix(c,CR,cream); return c,c*0
def tail_col(p,N,A,cv):
    T=np.array(TAIL,np.float32); i=np.argmin(((p[:,None]-T[None])**2).sum(-1),1); u=i/len(T); z=p[:,2]
    s=sm(.1,.4,np.sin((np.where(u<.62,z,p[:,0]*-1-.45))*2*np.pi/.062)+(fbm(p,30,2,2)-.5)); c=mix(coat(p,s,1),CR,sm(-.205,-.19,p[:,0])*(p[:,2]<-.15)); return c,c*0
def head_col(p,N,A,cv):
    q=hl(p); x,y,z=q.T; ax=abs(x); w=(fbm(p,30,4,2)-.5)*.012; front=sm(-.02,-.04,y)
    m=np.maximum.reduce([sm(.0065,.003,abs(ax-.0-w))*sm(.045,.055,z), sm(.007,.0035,abs(ax-.026-(z-.05)*.25-w))*sm(.036,.045,z), sm(.007,.003,abs(z+.002-ax*.12-w))*sm(.074,.086,ax), sm(.007,.003,abs(z+.028-ax*.1-w))*sm(.08,.092,ax)])*sm(.05,.03,y)
    c=coat(p,m,1)
    inner=np.maximum(*[sm(.034,.02,ln((q-V(s*.066,-.02,.082))*V(1.35,1,.62))) for s in (-1,1)])*sm(-.0,-.3,N@HR[:,1])*(z>.05); c=mix(c,PK,inner*.9)
    muz=np.maximum(sm(.05,.036,ln((q-V(0,-.09,-.034))*V(.85,.6,1.15))),sm(.014,.008,ax+np.maximum(0,z-.01)*.35)*sm(.05,.03,z)*front*.9*(y<-.06)); c=mix(c,CR,muz)
    e=ax-.043; zl=.004+ (e/.026)**2*.0105; ink=sm(.0046,.0026,abs(z-zl))*sm(.0285,.026,abs(e))*(y<-.045); c=mix(c,IN,ink)
    nose=sm(.0145,.011,ln((q-V(0,-.112,-.009))*V(1,1,1.35))); c=mix(c,PK*.95,nose)
    mouth=sm(.0032,.0018,np.where(z>-.034,ax,9))*sm(-.014,-.018,z)*(y<-.09)+sm(.0028,.0016,abs(z+.0365-.01*np.sin(np.clip(ax/.02,0,1)*np.pi)*-.4-(ax*.25)))*(ax<.02)*(y<-.085); c=mix(c,IN,np.clip(mouth,0,1)*.85)
    return c,c*0
def eye_col(p,N,A,cv):
    q=hl(p); x,y,z=q.T; e=(abs(x)-.043); r=np.sqrt(e*e+((z-.013)*1.05)**2); c=mix(rgb('D6F06A'),rgb('4E9A2A'),sm(.004,.019,r)); c=mix(c,rgb('140B08'),np.maximum(sm(.0068,.005,abs(e)+abs(z-.013)*.18),sm(.0185,.0205,r)))
    c=mix(c,rgb('FFFFFF'),sm(.0055,.004,ln(np.stack([e+.007,z-.022],-1)))); return c,c*.25
def wh_col(p,N,A,cv): c=np.tile(rgb('FFF6E8'),(len(p),1)); return c,c*.1
P={'Body':dict(f=body,lo=(-.36,-.26,-.14),hi=(.37,.15,.26),h=.0032,tris=3600,col=body_col,cage=.012),
 'Tail':dict(f=tail,lo=(-.32,-.26,-.29),hi=(-.12,-.13,.07),h=.0028,tris=700,col=tail_col,cage=.01),
 'Head':dict(f=head,lo=(.02,-.28,.02),hi=(.36,.02,.33),h=.0022,tris=4200,res=1.5,col=head_col,cage=.008,edge=.007),
 'EyesOpen':dict(f=eyes,lo=(.08,-.26,.1),hi=(.29,-.1,.24),h=.002,tris=400,res=1.6,col=eye_col,cage=.004),
 'Whiskers':dict(f=whisk,lo=(-.03,-.3,.04),hi=(.4,-.05,.24),h=.0011,tris=500,res=.4,col=wh_col,cage=.002)}
if __name__=='__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True); T=1024
    lo,maps,nrm=make(P,T); files=paint({k:P[k] for k in P},maps,T,nrm,'cat','out'); material(lo.values(),files,'cat')
    bpy.ops.wm.save_as_mainfile(filepath='out/cat.blend')
    lo['EyesOpen'].hide_render=True
    for o in lo.values(): o.hide_render=o.name=='EyesOpen'
    shot('out/cat_a.png',(.02,-.05,.05),1.9,0,12,(900,640),85); shot('out/cat_b.png',(.02,-.05,.05),1.9,25,30,(900,640),85)

    bpy.ops.object.select_all(action='DESELECT')
    from mathutils import Vector
    for n,c in (('Head',(.15,-.06,.12)),('Tail',(-.265,-.19,.01))):      # the points they turn about
        for o in ([lo[n]]+([lo['EyesOpen'],lo['Whiskers']] if n=='Head' else [])):
            o.data.transform(__import__('mathutils').Matrix.Translation(-Vector(c))); o.location=c
    for o in lo.values(): o.hide_render=False; o.select_set(True)
    bpy.ops.export_scene.gltf(filepath='out/tavern_cat.glb',export_format='GLB',use_selection=True,export_animations=False,export_image_format='WEBP',export_image_quality=90,export_tangents=True)
