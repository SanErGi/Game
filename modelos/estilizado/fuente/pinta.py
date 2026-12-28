"""PRUEBA de estilo. Repinta un modelo y agranda sus huesos. Desde esta carpeta: python3 pinta.py mantis ..  (numpy, scipy, pillow)"""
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
 hormiga_obrera=dict(img='hormiga_color',caja=('cf4a2c','8c1a20','3f0a28'),filo='ffd08a',junta=('4a2a4a','24142e'),ojo=('35304a','14121f'),
   punta=[(('hand.R',),('f5dda0','e08a3c','8f2c22'),.9)],
   zonas=[(('gaster',),('d0652f','741824','300826'))]))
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
    if tipo=='mantis': ojo=(med[:,0]>1.35*med[:,1])&(med[:,2]>med[:,1]*1.1)&(bn=='head')
    elif tipo=='hormiga_obrera': ojo=(bn=='head')&(lum<.09)&(np.abs(ctr[:,0])>.07)&(tam>.08)
    else: ojo=(bn=='head')&(tam<.075)&(ctr[:,1]>jp[list(names).index('head')][1]+.05)&(lum<.12)
    junta=(lum<(.085 if tipo!='escorpion' else .065))&~ojo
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
        m=np.isin(bn[C],bs);col[m]=rampa(cs,v[m])
    for bs,cs,fu in K['punta']:
        m=np.isin(bn[C],bs)
        for lado in ('.L','.R',''):
            ms=m&np.array([x.endswith(lado) if lado else not x.endswith(('.L','.R')) for x in bn])[C]
            if not ms.any(): continue
            base=jp[list(names).index([b for b in bs if b.endswith(lado) and (lado or '.' not in b)][0])]
            d=np.linalg.norm(X[ms]-base,axis=1);t=(d/np.percentile(d,97)).clip(0,1)
            t=np.clip((t-.12)/.55,0,1)[:,None]*fu;col[ms]=col[ms]*(1-t)+rampa(cs,v[ms])*t
    a1=np.exp(-(dist/.008)**2)*(.1+.75*(Q[:,1]*.5+.5))*.5;col+=(H(K['filo'])-col)*a1[:,None]
    j=junta[C];jt=v[:,None];col[j]=(H(K['junta'][1])+(H(K['junta'][0])-H(K['junta'][1]))*jt)[j]
    o_=ojo[C];col[o_]=(H(K['ojo'][1])+(H(K['ojo'][0])-H(K['ojo'][1]))*rel[:,None])[o_]
    im=np.zeros((N,N,4),np.float32);im[ok]=np.c_[col,np.where(o_,1.,np.where(j,.25,.6))]  # alfa: ojos 1, caparazon .6, junta .25
    _,ix=distance_transform_edt(~ok,return_indices=True);im=im[ix[0],ix[1]]
    Image.fromarray((im.clip(0,1)*255).astype(np.uint8)).save(sal)
ESC=dict(
 mantis={'head':1.4,'blade.L':1.22,'blade.R':1.22,'forearm.L':1.12,'forearm.R':1.12,'foot.L':1.2,'foot.R':1.2},
 escorpion={'hand.L':1.42,'hand.R':1.42,'head':1.12,'tail07':1.1,'tail09':1.12,'aguijon':1.3,'foot.L':1.15,'foot.R':1.15},
 hormiga_obrera={'head':1.42,'hand.R':1.35,'hand.L':1.25,'gaster':1.15,'foot.L':1.25,'foot.R':1.25})
def exagera(tipo,sal):
    """Agranda huesos (y lo que cuelga de ellos) sin tocar malla ni movimientos: solo su escala, tambien en las animaciones."""
    esc=ESC[tipo];g=Glb(f'../../{tipo}.glb');usos={}
    for a in g.j['animations']:
        for c in a['channels']: usos.setdefault(a['samplers'][c['sampler']]['output'],set()).add((c['target']['node'],c['target']['path']))
    hecho={}
    for a in g.j['animations']:
        for c in a['channels']:
            nd=g.j['nodes'][c['target']['node']]
            if c['target']['path']!='scale' or nd['name'] not in esc: continue
            sm=a['samplers'][c['sampler']];o=sm['output'];q=(o,nd['name'])
            if q not in hecho:
                v=g.acc(o)*esc[nd['name']]
                while len(g.b)%4: g.b.append(0)
                g.j['bufferViews'].append({'buffer':0,'byteOffset':len(g.b),'byteLength':v.nbytes});g.b+=v.astype(np.float32).tobytes()
                g.j['accessors'].append({'bufferView':len(g.j['bufferViews'])-1,'componentType':5126,'count':len(v),'type':'VEC3'});hecho[q]=len(g.j['accessors'])-1
            a['samplers'].append({**sm,'output':hecho[q]});c['sampler']=len(a['samplers'])-1
    for nd in g.j['nodes']:
        if nd.get('name') in esc: nd['scale']=[x*esc[nd['name']] for x in nd.get('scale',[1,1,1])]
    g.j['buffers'][0]['byteLength']=len(g.b);g.save(sal)
if __name__=='__main__':
    pinta(sys.argv[1],sys.argv[2]+f'/{sys.argv[1]}_color.png');exagera(sys.argv[1],sys.argv[2]+f'/{sys.argv[1]}.glb')
