import json,struct,numpy as np,io
from PIL import Image
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class Glb:
    def __init__(s,p):
        d=open(p,'rb').read();n=struct.unpack('<I',d[12:16])[0]
        s.j=json.loads(d[20:20+n]);s.b=bytearray(d[28+n:])
    def acc(s,i):
        a=s.j['accessors'][i];v=s.j['bufferViews'][a['bufferView']];c=NC[a['type']];t=np.dtype(CT[a['componentType']])
        o=v.get('byteOffset',0)+a.get('byteOffset',0)
        assert v.get('byteStride',0) in(0,c*t.itemsize)
        return np.frombuffer(bytes(s.b[o:o+a['count']*c*t.itemsize]),t).reshape(a['count'],c).copy()
    def put(s,i,arr):
        a=s.j['accessors'][i];v=s.j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0)
        t=arr.astype(CT[a['componentType']]).tobytes();s.b[o:o+len(t)]=t
        if 'min' in a: a['min']=arr.min(0).tolist();a['max']=arr.max(0).tolist()
    def img(s,name):
        for i in s.j['images']:
            if i['name']==name:
                v=s.j['bufferViews'][i['bufferView']];o=v.get('byteOffset',0);return Image.open(io.BytesIO(bytes(s.b[o:o+v['byteLength']])))
    def joints(s):
        """posicion y matriz de reposo (mundo) de cada hueso de la piel"""
        k=s.j['skins'][0];ib=s.acc(k['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
        M=np.linalg.inv(ib);return [s.j['nodes'][n]['name'] for n in k['joints']],M
    def save(s,p):
        t=json.dumps(s.j,separators=(',',':')).encode();t+=b' '*(-len(t)%4);b=bytes(s.b);b+=b'\0'*(-len(b)%4)
        open(p,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(b))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(b),b'BIN\0')+b)
