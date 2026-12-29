"""Estilo estilizado: repinta un modelo y agranda sus huesos. Desde esta carpeta: python3 pinta.py mantis ..  (numpy, scipy, pillow)"""
import sys,numpy as np
from glb import *
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt
N=1024
H=lambda s:np.array([int(s[i:i+2],16) for i in(0,2,4)],np.float32)/255
# luz, medio, sombra de cada zona; filo; junta; ojos
PAL=dict(
 mantis=dict(img='color_1024',caja=('78a02f','2a5c24','0a2e2c'),filo='e2d98a',junta=('5a3f78','2c1f45'),ojo=('f0439c','7d0f4e'),
   punta=[(('blade.L','blade.R'),('efd489','d97c2c','8f3318'),.9)],
   zonas=[(('gaster','gaster2','gaster3'),('98a038','3d6322','0d352e'))]),
 escorpion=dict(img='escorpion_color',caja=('5f5078','2f2747','120e22'),filo='ff9b45',junta=('4a2540','1f0f22'),ojo=('ffd84a','ff8a1f'),
   punta=[(('hand.L','hand.R','pinza_fija.L','pinza_fija.R','pinza_movil.L','pinza_movil.R'),('f0913f','c23f22','5a142a'),1.),
          (('tail09','tail10','aguijon'),('f5a544','d14a22','641630'),1.)],zonas=[]),
 hormiga_obrera=dict(bando=('gaster',),img='hormiga_color',caja=('cf4a2c','8c1a20','3f0a28'),filo='ffd08a',junta=('4a2a4a','24142e'),ojo=('35304a','14121f'),
   punta=[(('hand.R',),('f5dda0','e08a3c','8f2c22'),.9)],
   zonas=[(('gaster',),('d0652f','741824','300826'))]),
 avispa=dict(img='avispa_color',caja=('5b5470','2b2740','110d20'),filo='e8b83a',junta=('3a3048','17111f'),ojo=('c23a4a','4a0f24'),
   patron=('ffd23f','e09a16','8a4a12'),anillos=('ab1','ab2','ab3','ab4'),punta=[],zonas=[]),
 libelula=dict(img='libelula_color',caja=('3a9a6e','15604e','0b2744'),filo='c8f0b8',junta=('3a3f68','161a38'),ojo=('b8ff5a','1f9a5a'),
   punta=[],zonas=[(('abdomen2','abdomen3','abdomen4','abdomen5'),('c4c4cc','8c8c98','3c3c48'))],bando=('abdomen2','abdomen3','abdomen4','abdomen5')),
 saltamontes=dict(img='saltamontes_color',caja=('a8bc48','667f24','2c451c'),filo='fff2b0',junta=('5a4a50','2a2030'),ojo=('ffb03a','9a4a14'),
   punta=[],zonas=[(('shin.L','shin.R','tarsus.L','tarsus.R','forearm.L','forearm.R','forearm2.L','forearm2.R'),('e8863a','b04a24','541c28'))]),
 arana_tejedora=dict(img='arana_color',caja=('626a88','30364e','121526'),filo='c9b8a0',junta=('4a2434','1c0d1a'),ojo=('ff5a4a','c01830'),
   punta=[(('quelicero.L','quelicero.R'),('f0704a','b8283a','4a1028'),1.)],zonas=[(('abdomen',),('c4c4cc','8c8c98','3c3c48'))],bando=('abdomen',)),
 ciempies=dict(img='ciempies_color',caja=('983c26','5c1c1a','240c1c'),filo='f0a860',junta=('43273a','1c0f1e'),ojo=('ffe05a','f09a1f'),
   punta=[],zonas=[(('forcipula.L','forcipula.R','ant1.L','ant1.R','ant2.L','ant2.R','PATAS'),('ffc257','e07f28','8a3018'))]),
 milpies=dict(img='milpies_color',caja=('8c8f40','4f5a24','1f331c'),filo='f0d08a',junta=('4a3a44','1f1822'),ojo=('ffd05a','d0761f'),
   punta=[],zonas=[(('capucha','cola1','cola2','cola3','cola4','cola5','cola6','cola7','cola8'),('8a5c3a','53321f','23141e')),(('PATAS',),('e0a45a','a85f30','4a2428'))]),
 escarabajo_rinoceronte=dict(img='escarabajo_color',caja=('56657f','2a3346','0f121e'),filo='e6c890',junta=('3a3450','151224'),ojo=('ffcf5a','e07a1f'),
   punta=[(('head',),('e0c48e','a06c3c','42283a'),1.)],zonas=[(('elytron.L','elytron.R'),('8a5a78','4a2c5c','1a1234'))]))
OJO=dict(
 avispa=lambda m,l,t,c:(m[:,0]>2.2*m[:,1])&(t>.12)&(np.abs(c[:,0])>.07),
 libelula=lambda m,l,t,c:(m[:,1]>1.9*m[:,0])&(t>.2),
 saltamontes=lambda m,l,t,c:(np.abs(np.abs(c[:,0])-.075)<.012)&(c[:,1]>2.19)&(t>.15),
 arana_tejedora=lambda m,l,t,c:(m[:,2]>1.3*m[:,1])&(l<.06)&(t<.13),
 ciempies=lambda m,l,t,c:(np.abs(c[:,0])>.08)&(c[:,1]>2.08)&(l<.05)&(t<.065),
 milpies=lambda m,l,t,c:(np.abs(c[:,0])>.1)&(l<.06)&(t<.1),
 escarabajo_rinoceronte=lambda m,l,t,c:(np.abs(np.abs(c[:,0])-.11)<.02)&(l<.03)&(np.abs(c[:,1]-1.63)<.02))
def pinta(tipo,sal):
    K=PAL[tipo];g=Glb(f'../../{tipo}.glb');p=g.j['meshes'][0]['primitives'][0];A=p['attributes']
    P=g.acc(A['POSITION']);Nn=g.acc(A['NORMAL']);F=g.acc(p['indices']).reshape(-1,3).astype(int);UV=g.acc(A['TEXCOORD_0']);J=g.acc(A['JOINTS_0']);W=g.acc(A['WEIGHTS_0'])
    _,w=np.unique(np.round(P,5),axis=0,return_inverse=True);w=w.ravel();n=w.max()+1;f=w[F]
    e=np.r_[f[:,:2],f[:,1:]];k,c=connected_components(coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)),False);fc=c[f[:,0]]
    names,M=g.joints();names=np.array(names);jp=M[:,:3,3];bv=J[np.arange(len(J)),W.argmax(1)]
    # texel -> triangulo y punto
    tid=np.full((N,N),-1,np.int32);X=np.zeros((N,N,3),np.float32);Q=np.zeros((N,N,3),np.float32)
    uv=UV*N-.5
    for t in range(len(F)):
        a,b,d=uv[F[t]];x0,y0=np.floor(np.minimum(np.minimum(a,b),d)).astype(int);x1,y1=np.ceil(np.maximum(np.maximum(a,b),d)).astype(int)
        x0,y0=max(x0,0),max(y0,0);x1,y1=min(x1,N-1),min(y1,N-1)
        det=(b[0]-a[0])*(d[1]-a[1])-(d[0]-a[0])*(b[1]-a[1])
        if abs(det)<1e-9 or x1<x0 or y1<y0: continue
        xx=np.arange(x0,x1+1)[None];yy=np.arange(y0,y1+1)[:,None]
        u=((xx-a[0])*(d[1]-a[1])-(d[0]-a[0])*(yy-a[1]))/det;v=((b[0]-a[0])*(yy-a[1])-(xx-a[0])*(b[1]-a[1]))/det
        m=(u>-.02)&(v>-.02)&(u+v<1.02)
        s=np.s_[y0:y1+1,x0:x1+1];tid[s][m]=t
        B=np.stack([1-u-v,u,v],-1)[m]
        X[s][m]=B@P[F[t]];Q[s][m]=B@Nn[F[t]]
    ok=tid>=0;T=tid[ok];X=X[ok];Q=Q[ok];Q/=np.linalg.norm(Q,axis=1,keepdims=True)+1e-9;C=fc[T]
    O=np.asarray(g.img(K['img']).convert('RGB')).astype(np.float32)/255;O=O[ok]
    # clase por placa
    kk=k;cn=np.bincount(C,minlength=kk).clip(1)
    med=np.stack([np.bincount(C,O[:,i],kk)/cn for i in range(3)],1);lum=med@[.3,.5,.2]
    bone=np.zeros(kk,int);bb=bv[F].ravel();cc=np.repeat(fc,3)
    H2=np.zeros((kk,len(names)));np.add.at(H2,(cc,bb),1);bone=H2.argmax(1);bn=names[bone]
    lo=np.full((kk,3),9.);hi=-lo;np.minimum.at(lo,C,X);np.maximum.at(hi,C,X);ctr=(lo+hi)/2;tam=np.linalg.norm(hi-lo,axis=1)
    if tipo in OJO: ojo=(bn=='head')&OJO[tipo](med,lum,tam,ctr)
    elif tipo=='mantis': ojo=(med[:,0]>1.35*med[:,1])&(med[:,2]>med[:,1]*1.1)&(bn=='head')
    elif tipo=='hormiga_obrera': ojo=(bn=='head')&(lum<.09)&(np.abs(ctr[:,0])>.07)&(tam>.08)
    else: ojo=(bn=='head')&(tam<.075)&(ctr[:,1]>jp[list(names).index('head')][1]+.05)&(lum<.12)
    for i in np.where(ojo)[0]:  # los ojos van a pares
        ojo|=(np.linalg.norm(ctr-ctr[i]*[-1,1,1],axis=1)<.025)&(np.abs(tam-tam[i])<.03)
    junta=(lum<dict(mantis=.085,hormiga_obrera=.085,escorpion=.065,libelula=.045,saltamontes=.05,ciempies=.04).get(tipo,.055))&~ojo
    if tipo=='milpies': junta=(np.ptp(med,axis=1)<.03)&(lum<.17)&~ojo
    print(tipo,'placas',kk,'juntas',junta.sum(),'ojos',ojo.sum(),[(i,bn[i],ctr[i].round(2).tolist(),round(tam[i],3)) for i in np.where(ojo)[0]][:12])
    # oclusion: mapas de profundidad desde 48 direcciones
    i=np.arange(48)+.5;ph=np.arccos(1-2*i/48);th=np.pi*(1+5**.5)*i;D=np.stack([np.cos(th)*np.sin(ph),np.cos(ph),np.sin(th)*np.sin(ph)],1)
    vis=np.zeros(len(X),np.float32);pes=np.zeros(len(X),np.float32);R=160
    for d in D:
        a=np.cross(d,[0,0,1.]);a/=np.linalg.norm(a);b=np.cross(d,a)
        q=np.c_[X@a,X@b];z=X@d;ix=((q+1.9)/3.8*R).astype(int).clip(0,R-1);id=ix[:,0]*R+ix[:,1]
        top=np.full(R*R,-9.,np.float32);np.maximum.at(top,id,z.astype(np.float32))
        co=(Q@d).clip(0);vis+=co*(z>top[id]-.05);pes+=co
    ao=(vis/pes.clip(1e-3))
    # filos: aristas vivas o de borde de cada placa
    E=np.sort(np.r_[f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]],1);fi=np.tile(np.arange(len(f)),3)
    fn=np.cross(P[F[:,1]]-P[F[:,0]],P[F[:,2]]-P[F[:,0]]);fn/=np.linalg.norm(fn,axis=1,keepdims=True)+1e-12;fce=P[F].mean(1)
    o=np.lexsort((E[:,1],E[:,0]));E=E[o];fi=fi[o];same=(E[1:]==E[:-1]).all(1);s=np.where(same)[0]
    f1,f2=fi[s],fi[s+1];an=np.einsum('ij,ij->i',fn[f1],fn[f2]);conv=np.einsum('ij,ij->i',fn[f1],fce[f2]-fce[f1])<0
    viv=(an<np.cos(np.radians(38)))&conv
    WP=np.zeros((n,3));WP[w]=P
    eg=E[s][viv];pc=c[eg[:,0]];sel=~junta[pc]&~ojo[pc]&(tam[pc]>.09);eg=eg[sel]
    L=np.linalg.norm(WP[eg[:,0]]-WP[eg[:,1]],axis=1);S=[];
    for t in np.linspace(0,1,9): S.append(np.c_[WP[eg[:,0]]*(1-t)+WP[eg[:,1]]*t,c[eg[:,0]]*5.])
    dist,_=cKDTree(np.concatenate(S)).query(np.c_[X,C*5.],workers=-1)
    # ruido de pincel, suave
    r=np.random.default_rng(3)
    ru=sum(np.sin(X@(r.normal(size=3)*fr)+r.uniform(0,6)) for fr in [9,9,14,14,22,22,30])/7
    # rampa por texel: luz de arriba + por donde cae en su placa + oclusion
    rel=((X[:,1]-lo[C,1])/(hi-lo)[C,1].clip(1e-3)).clip(0,1)
    glob=((X[:,1]-P[:,1].min())/np.ptp(P[:,1])).clip(0,1)
    v=.16+.24*(Q[:,1]*.5+.5)+.24*rel+.16*glob+.26*(ao-.45)/.5+.07*ru
    lo_=O@np.float32([.3,.5,.2]);det=np.clip((lo_/lum[C].clip(.03))-1,-1,1.);v=v-.13+(.34 if tipo=='mantis' else .2)*det  # algo del dibujo de su imagen
    v=v.clip(0,1);v=v*.75+.25*(np.round(v*3)/3)   # algo de escalon, como capas de pintura
    def rampa(cs,x):
        a,m,b=[H(q) for q in cs];x=x[:,None];return np.where(x<.5,b+(m-b)*x*2,m+(a-m)*(x*2-1))
    col=rampa(K['caja'],v)
    for bs,cs in K['zonas']:
        m=np.isin(bn[C],bs)|(('PATAS' in bs)&np.array([x.startswith(('pata','pc')) for x in bn])[C]);col[m]=rampa(cs,v[m])
    if 'patron' in K:  # amarillo donde lo es su imagen; en el abdomen, anillos limpios
        am=np.clip((O[:,0]-O[:,2]*1.6-.08)/.08,0,1)*np.clip((lo_-.13)/.08,0,1)
        for b in K['anillos']:
            m=bn[C]==b;pl=C[m];z=rel[m];eje=(hi-lo)[pl];q=(X[m]-lo[pl])/eje.clip(1e-3)
            am[m]=np.clip((.5+.06*np.sin(np.arctan2(X[m][:,0],X[m][:,2]+.3)*9)-q[:,1])/.06,0,1)
        col+=(rampa(K['patron'],(v+.12).clip(0,1))-col)*am[:,None]
    for bs,cs,fu in K['punta']:
        m=np.isin(bn[C],bs)
        for lado in ('.L','.R','') if any(b.endswith('.L') for b in bs) or len(bs)<5 else ('todo',):
            ms=m if lado=='todo' else m&np.array([x.endswith(lado) if lado else not x.endswith(('.L','.R')) for x in bn])[C]
            if not ms.any(): continue
            base=jp[list(names).index(bs[0] if lado=='todo' else [b for b in bs if b.endswith(lado) and (lado or '.' not in b)][0])]
            d=np.linalg.norm(X[ms]-base,axis=1);t=(d/np.percentile(d,97)).clip(0,1)
            t=np.clip((t-.12)/.55,0,1)[:,None]*fu;col[ms]=col[ms]*(1-t)+rampa(cs,v[ms])*t
    a1=np.exp(-(dist/.008)**2)*(.1+.75*(Q[:,1]*.5+.5))*.5;col+=(H(K['filo'])-col)*a1[:,None]
    j=junta[C];jt=v[:,None];col[j]=(H(K['junta'][1])+(H(K['junta'][0])-H(K['junta'][1]))*jt)[j]
    o_=ojo[C];col[o_]=(H(K['ojo'][1])+(H(K['ojo'][0])-H(K['ojo'][1]))*rel[:,None])[o_]
    im=np.zeros((N,N,4),np.float32);ban=np.isin(bn[C],K.get('bando',()))&~j&~o_
    im[ok]=np.c_[col,np.where(o_,1.,np.where(j,.1,np.where(ban,.7,.4)))]  # alfa: ojos 1, color de bando .7, caparazon .4, junta .1
    _,ix=distance_transform_edt(~ok,return_indices=True);im=im[ix[0],ix[1]]
    Image.fromarray((im.clip(0,1)*255).astype(np.uint8)).save(sal)
MANO={'hand.L':1.25,'hand.R':1.25};PIE={'foot.L':1.1,'foot.R':1.1}
ESC=dict(
 mantis={'head':1.4,'blade.L':1.22,'blade.R':1.22,'forearm.L':1.12,'forearm.R':1.12,**PIE},
 escorpion={'hand.L':1.42,'hand.R':1.42,'head':1.12,'tail07':1.1,'tail09':1.12,'aguijon':1.3,**PIE},
 hormiga_obrera={'head':1.42,'hand.R':1.35,'hand.L':1.25,'gaster':1.15,**PIE},
 avispa={'head':1.35,'ab3':1.1,'ab4':1.35,**MANO,**PIE},
 libelula={'head':1.35,'abdomen5':1.25,**MANO,**PIE},
 saltamontes={'head':1.25,'hand2.L':1.2,'hand2.R':1.2,**MANO,**PIE},
 arana_tejedora={'head':1.25,'abdomen':1.15,'quelicero.L':1.2,'quelicero.R':1.2,'hand2.L':1.25,'hand2.R':1.25,'hand3.L':1.25,'hand3.R':1.25,**MANO,**PIE},
 ciempies={'head':1.18,'forcipula.L':1.3,'forcipula.R':1.3,**MANO,**PIE},
 milpies={**MANO,**PIE},
 escarabajo_rinoceronte={'hand.L':1.35,'hand.R':1.35,'head':1.12,**PIE})
def _rot(q):
    q=q/np.linalg.norm(q,axis=1,keepdims=True);x,y,z,w=q.T
    return np.stack([1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w),2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w),2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)],-1).reshape(-1,3,3)
class Mueve:
    """Donde queda cada vertice en una animacion, para saber que se hunde en el suelo."""
    def __init__(s,g):
        s.g=g;k=g.j['skins'][0];s.jo=k['joints'];s.ib=g.acc(k['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
        A=g.j['meshes'][0]['primitives'][0]['attributes'];s.P=np.c_[g.acc(A['POSITION']),np.ones(g.j['accessors'][A['POSITION']]['count'])]
        s.J=g.acc(A['JOINTS_0']).astype(int);s.W=g.acc(A['WEIGHTS_0']);s.par={c:i for i,n in enumerate(g.j['nodes']) for c in n.get('children',[])}
    def curva(s,a,n,q,ts):
        nd=s.g.j['nodes'][n];d=dict(translation=[0,0,0],rotation=[0,0,0,1],scale=[1,1,1])[q]
        for c in a['channels']:
            if c['target']['node']==n and c['target']['path']==q:
                sm=a['samplers'][c['sampler']];ti=s.g.acc(sm['input'])[:,0];v=s.g.acc(sm['output'])
                if q=='rotation':
                    v=v.copy()
                    for i in range(1,len(v)):
                        if v[i]@v[i-1]<0: v[i]*=-1
                return np.stack([np.interp(ts,ti,v[:,i]) for i in range(v.shape[1])],1)
        return np.tile(np.array(nd.get(q,d),float),(len(ts),1))
    def prepara(s,a,ts):
        s.ts=ts;s.tr={}
        for n in s.jo: s.tr[n]=(_rot(s.curva(a,n,'rotation',ts)),s.curva(a,n,'scale',ts),s.curva(a,n,'translation',ts))
    def bajo(s,esc,cuales):
        """altura minima por instante de los vertices pedidos; esc: nodo -> factor por instante"""
        L={}
        def f(n):
            if n in L: return L[n]
            M=np.tile(np.eye(4),(len(s.ts),1,1))
            if n in s.tr:
                R,e,t=s.tr[n];M[:,:3,:3]=R*(e*np.reshape(esc.get(n,1.),(-1,1)))[:,None];M[:,:3,3]=t
            if n in s.par: M=f(s.par[n])@M
            L[n]=M;return M
        S=np.stack([(f(n)@s.ib[i])[:,1] for i,n in enumerate(s.jo)],1)  # solo la fila de la altura
        return np.einsum('tvk,vk->tv',np.einsum('tvjk,vj->tvk',S[:,s.J[cuales]],s.W[cuales]),s.P[cuales]).min(1)
def aligera(g):
    """Quita lo que ya no se usa: las imagenes realistas del cuerpo (las de las alas se quedan) y los datos sueltos."""
    j=g.j;cuerpo=j['materials'][j['meshes'][0]['primitives'][0]['material']]
    for k in ('normalTexture','occlusionTexture'): cuerpo.pop(k,None)
    for k in ('baseColorTexture','metallicRoughnessTexture'): cuerpo.get('pbrMetallicRoughness',{}).pop(k,None)
    def refs(o):
        if isinstance(o,dict):
            for k,v in o.items():
                if k.endswith('Texture') and isinstance(v,dict): yield v
                else: yield from refs(v)
        elif isinstance(o,list):
            for v in o: yield from refs(v)
    def quedan(lista,usos):
        orden=sorted(set(usos));return [lista[i] for i in orden],{v:i for i,v in enumerate(orden)}
    tx=list(refs(j['materials']));j['textures'],m=quedan(j['textures'],[t['index'] for t in tx])
    for t in tx: t['index']=m[t['index']]
    if j['textures']:
        j['images'],m=quedan(j['images'],[t['source'] for t in j['textures']])
        for t in j['textures']: t['source']=m[t['source']]
    else:
        for k in ('textures','images','samplers'): j.pop(k,None)
    for a in j['animations']:
        a['samplers'],m=quedan(a['samplers'],[c['sampler'] for c in a['channels']])
        for c in a['channels']: c['sampler']=m[c['sampler']]
    pr=[p for me in j['meshes'] for p in me['primitives']];sm=[x for a in j['animations'] for x in a['samplers']]
    us=[v for p in pr for v in [*p['attributes'].values(),p['indices']]]+[x[k] for x in sm for k in('input','output')]+[k['inverseBindMatrices'] for k in j['skins']]
    j['accessors'],m=quedan(j['accessors'],us)
    for p in pr: p['indices']=m[p['indices']];p['attributes']={k:m[v] for k,v in p['attributes'].items()}
    for x in sm: x['input']=m[x['input']];x['output']=m[x['output']]
    for k in j['skins']: k['inverseBindMatrices']=m[k['inverseBindMatrices']]
    v=j['accessors']+j.get('images',[]);j['bufferViews'],m=quedan(j['bufferViews'],[a['bufferView'] for a in v]);b=bytearray()
    for a in v: a['bufferView']=m[a['bufferView']]
    for w in j['bufferViews']:
        o=w.get('byteOffset',0);d=g.b[o:o+w['byteLength']];b+=b'\0'*(-len(b)%4);w['byteOffset']=len(b);b+=d
    g.b=b;j['buffers'][0]['byteLength']=len(b)
def exagera(tipo,sal):
    """Agranda huesos (y lo que cuelga de ellos) sin tocar malla ni giros: solo su escala, tambien en las animaciones.
    Donde un arma agrandada se meteria en el suelo, encoge poco a poco hasta su tamano de siempre."""
    esc=ESC[tipo];g=Glb(f'../../{tipo}.glb');N=g.j['nodes'];mu=Mueve(g)
    ids={n['name']:i for i,n in enumerate(N) if n.get('name') in esc};fijos=[ids[b] for b in ids if b in PIE]
    def rama(i): return {i}.union(*[rama(c) for c in N[i].get('children',[])]) if N[i].get('children') else {i}
    dom=np.array(mu.jo)[mu.J[np.arange(len(mu.J)),mu.W.argmax(1)]]
    sueltos=[ids[b] for b in ids if b not in PIE]
    raices=[i for i in sueltos if not any(i!=k and i in rama(k) for k in sueltos)]
    def nuevo(v,tipo_):
        while len(g.b)%4: g.b.append(0)
        g.j['bufferViews'].append({'buffer':0,'byteOffset':len(g.b),'byteLength':v.nbytes});g.b+=v.astype(np.float32).tobytes()
        a={'bufferView':len(g.j['bufferViews'])-1,'componentType':5126,'count':len(v),'type':tipo_}
        if tipo_=='SCALAR': a['min']=[float(v.min())];a['max']=[float(v.max())]
        g.j['accessors'].append(a);return len(g.j['accessors'])-1
    aviso=[]
    for a in g.j['animations']:
        fin=max(float(g.acc(a['samplers'][c['sampler']]['input']).max()) for c in a['channels']);n=max(2,int(round(fin*30))+1);ts=np.linspace(0,fin,n).astype(np.float32)
        mu.prepara(a,ts);val={i:np.full(n,esc[N[i]['name']]) for i in ids.values()}
        for r in raices:
            sub=[i for i in sueltos if i in rama(r)];vs=np.where(np.isin(dom,list(rama(r))))[0]
            if not len(vs): continue
            limite=np.minimum(mu.bajo({},vs)-.01,-.04);f=np.zeros(n)
            for q in (.2,.4,.6,.8,1.):   # la mayor parte del agrandado que cabe en cada instante
                b=mu.bajo({**{i:val[i] for i in fijos},**{i:1+(esc[N[i]['name']]-1)*q for i in sub}},vs);f=np.where((b>=limite)&(f>=q-.21),q,f)
            if f.min()<1:
                aviso.append(f"{a['name']}:{N[r]['name']} {f.min():.1f}")
                p=np.pad(f,3,mode='edge');p=np.min([p[i:i+n+2] for i in range(5)],0);f=np.convolve(p,[.25,.5,.25],'valid')
            for i in sub: val[i]=1+(esc[N[i]['name']]-1)*f
        ent=nuevo(ts[:,None],'SCALAR')
        for i in ids.values():
            sc=mu.curva(a,i,'scale',ts)*val[i][:,None]
            a['channels']=[c for c in a['channels'] if not(c['target']['node']==i and c['target']['path']=='scale')]
            a['samplers'].append({'input':ent,'output':nuevo(sc,'VEC3'),'interpolation':'LINEAR'})
            a['channels'].append({'sampler':len(a['samplers'])-1,'target':{'node':i,'path':'scale'}})
    for i in ids.values(): N[i]['scale']=[x*esc[N[i]['name']] for x in N[i].get('scale',[1,1,1])]
    aligera(g);g.save(sal);print(tipo,'encogen:',aviso)
if __name__=='__main__':
    pinta(sys.argv[1],sys.argv[2]+f'/{sys.argv[1]}_color.png');exagera(sys.argv[1],sys.argv[2]+f'/{sys.argv[1]}.glb')
