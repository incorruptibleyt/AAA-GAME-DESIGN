import json,struct,sys
b=open(sys.argv[1],'rb').read(); n=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+n]); bn=b[28+n:]
for m in j['materials']: m.pop('emissiveTexture',None); m.pop('emissiveFactor',None); m.pop('extensions',None)
im=next(i for i,x in enumerate(j['images']) if x['name']=='cat_glow'); dead=j['images'].pop(im)['bufferView']
tx=[t for t in j['textures'] if t['extensions']['EXT_texture_webp']['source']!=im]
def walk(o,f):
    if isinstance(o,dict):
        for k,v in o.items():
            if k.endswith('Texture') and 'index' in v: v['index']=f(v['index'])
            else: walk(v,f)
    elif isinstance(o,list):
        for v in o: walk(v,f)
old=j['textures']; walk(j['materials'],lambda i: tx.index(old[i])); j['textures']=tx
for t in tx:
    s=t['extensions']['EXT_texture_webp']; s['source']-= s['source']>im
out=b''; vs=[]
for i,v in enumerate(j['bufferViews']):
    if i==dead: continue
    d=bn[v.get('byteOffset',0):][:v['byteLength']]; out+=b'\0'*(-len(out)%4); v['byteOffset']=len(out); out+=d; vs.append(v)
j['bufferViews']=vs
for a in j['accessors']: a['bufferView']-=a['bufferView']>dead
for x in j['images']: x['bufferView']-=x['bufferView']>dead
out+=b'\0'*(-len(out)%4); j['buffers'][0]['byteLength']=len(out)
s=json.dumps(j,separators=(',',':')).encode(); s+=b' '*(-len(s)%4)
open(sys.argv[2],'wb').write(b'glTF'+struct.pack('<II',2,28+len(s)+len(out))+struct.pack('<I',len(s))+b'JSON'+s+struct.pack('<I',len(out))+b'BIN\0'+out)
print(len(b),28+len(s)+len(out),j['materials'],j['textures'])
