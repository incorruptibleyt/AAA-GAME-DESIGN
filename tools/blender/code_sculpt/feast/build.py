"""blender side: parts (high meshes from kit) -> low meshes, one UV sheet, baked pos/normal, painted, exported."""
import bpy, numpy as np, time, sys, os
from kit import *
import fast_simplification as fs
from PIL import Image, ImageFilter
def new_obj(name,v,t,smooth=True):
    me=bpy.data.meshes.new(name); me.from_pydata([],[],[]); me.vertices.add(len(v)); me.vertices.foreach_set('co',v.ravel())
    me.loops.add(len(t)*3); me.loops.foreach_set('vertex_index',t.ravel()); me.polygons.add(len(t))
    me.polygons.foreach_set('loop_start',np.arange(0,len(t)*3,3)); me.update(calc_edges=True); me.validate()
    if smooth: me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool))
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); return o
def sel(objs,act):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=act
def lower(v,t,n):
    v,t=v,t
    for agg in (3,3,4,5,7):
        if len(t)<=n*1.05: break
        v,t=fs.simplify(v.astype(np.float32),t.astype(np.int32),target_count=n,agg=agg)
    return v,t
def make(parts,tex,margin=.004):
    """parts: name -> dict(f,lo,hi,h,tris). Returns lows (with uv), and texel maps per part."""
    t0=time.time(); sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=1
    hi={};lo={}
    for n,p in parts.items():
        v,t=mesh(p['f'],p['lo'],p['hi'],p['h']); hi[n]=new_obj('H_'+n,v,t)
        lv,lt=(p['low']() if callable(p['low']) else p['low']) if 'low' in p else lower(v,t,p['tris']); lo[n]=new_obj(n,lv.astype(np.float32),lt.astype(np.int32),'low' not in p or p.get('round',False))
        print(f"{n}: high {len(t)} low {len(lt)} {time.time()-t0:.0f}s",flush=True)
    for n,o in lo.items():
        if not o.data.uv_layers: o.data.uv_layers.new(name='UVMap')
        # texel share: scale uv islands by part 'res'
    sel(list(lo.values()),list(lo.values())[0]); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=0.0,area_weight=.3,scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    for n,o in lo.items():
        k=parts[n].get('res',1.0); a=np.empty(len(o.data.loops)*2,np.float32); u=o.data.uv_layers[0]; u.data.foreach_get('uv',a); u.data.foreach_set('uv',a*k)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(margin=margin,rotate=True,scale=True,shape_method='CONCAVE' if False else 'AABB'); bpy.ops.object.mode_set(mode='OBJECT')
    print(f"uv {time.time()-t0:.0f}s",flush=True)
    mp=bpy.data.materials.new('pos'); mp.use_nodes=True; nt=mp.node_tree; nt.nodes.clear()
    g=nt.nodes.new('ShaderNodeNewGeometry'); vm=nt.nodes.new('ShaderNodeVectorMath'); vm.operation='ADD'; vm.inputs[1].default_value=(5,5,5)
    e=nt.nodes.new('ShaderNodeEmission'); out=nt.nodes.new('ShaderNodeOutputMaterial'); nt.links.new(g.outputs['Position'],vm.inputs[0]); nt.links.new(vm.outputs[0],e.inputs[0]); nt.links.new(e.outputs[0],out.inputs[0])
    for o in hi.values(): o.data.materials.append(mp)
    ml=bpy.data.materials.new('low'); ml.use_nodes=True; tn=ml.node_tree.nodes.new('ShaderNodeTexImage'); ml.node_tree.nodes.active=tn
    for o in lo.values(): o.data.materials.append(ml)
    b=sc.render.bake; b.use_selected_to_active=True; b.max_ray_distance=.0; b.use_clear=False; maps={}
    ni=bpy.data.images.new('nrm',tex,tex,float_buffer=False,is_data=True); ni.generated_color=(.5,.5,1,1)
    for n in lo:
        for o in list(hi.values())+list(lo.values()): o.hide_render=o not in (hi[n],lo[n])
        b.cage_extrusion=parts[n].get('cage',.02); b.max_ray_distance=b.cage_extrusion*2.2
        pi=bpy.data.images.new('pos_'+n,tex,tex,float_buffer=True,is_data=True); pi.generated_color=(0,0,0,0)
        tn.image=pi; sel([hi[n],lo[n]],lo[n]); bpy.ops.object.bake(type='EMIT',margin=0)
        a=np.empty(tex*tex*4,np.float32); pi.pixels.foreach_get(a); a=a.reshape(tex,tex,4); m=a[...,0]>1; maps[n]=(m,a[m][:,:3]-5); bpy.data.images.remove(pi)
        tn.image=ni; bpy.ops.object.bake(type='NORMAL',margin=0)
    a=np.empty(tex*tex*4,np.float32); ni.pixels.foreach_get(a); nrm=a.reshape(tex,tex,4)[...,:3].copy()
    for o in hi.values(): bpy.data.objects.remove(o)
    for o in lo.values(): o.hide_render=False
    print(f"baked {time.time()-t0:.0f}s",flush=True); return lo,maps,nrm
def dilate(img,mask,n=24):
    img=img.copy(); mask=mask.copy()
    for _ in range(n):
        acc=np.zeros_like(img); w=np.zeros(mask.shape,np.float32)
        for d,ax in ((1,0),(-1,0),(1,1),(-1,1)):
            r=np.roll(mask,d,ax); acc+=np.roll(img,d,ax)*r[...,None]; w+=r
        g=(~mask)&(w>0); img[g]=acc[g]/w[g][:,None]; mask|=g
    return img
def paint(parts,maps,tex,nrm,name,outdir,aow=.75):
    """colour(P,N,ao,curv)->rgb,glow for each part, worked out at every texel."""
    t0=time.time(); col=np.zeros((tex,tex,3),np.float32); glo=col.copy(); M=np.zeros((tex,tex),bool); allf=[p['f'] for p in parts.values()]
    for n,(m,P) in maps.items():
        p=parts[n]; f=p['f']; N=grad(f,P); A=np.clip(ao(allf,P,N),0,1)
        e=p.get('edge',.012); cv=np.clip((run(f,P-N*e)+e)/e,-1,1)   # >0 on edges and ridges
        cv2=np.clip((e-run(f,P+N*e))/e,-1,1)                    # >0 in creases
        c,g=p['col'](P,N,A,cv)
        A=A*p.get('open',1.0)+1-p.get('open',1.0); k=(A**1.2)[:,None]; c=c*(k*np.array([1,1,1])+(1-k)*np.array([.34,.22,.42])*p.get('aow',aow)+(1-k)*(1-p.get('aow',aow)))   # shadow goes violet, not grey
        c=c*(1-.35*np.clip(cv2,0,1))[:,None]
        c=c+np.clip(cv,0,1)[:,None]*p.get('edge_k',.16)*(c*.7+.12)
        c=c*(.9+.16*np.clip(N[:,2],-1,1))[:,None]
        col[m]=np.clip(c,0,1); glo[m]=np.clip(g,0,1); M|=m
    col=dilate(col,M); glo=dilate(glo,M); nrm=dilate(nrm,M)
    r=lambda a:Image.fromarray((np.clip(a[::-1],0,1)*255+.5).astype(np.uint8))
    os.makedirs(outdir,exist_ok=True); fs_=[f'{outdir}/{name}_{k}.png' for k in ('diffuse','glow','normal')]
    for a,f in zip((col,glo,nrm),fs_): r(a).save(f)
    print(f"painted {time.time()-t0:.0f}s",flush=True); return fs_
def material(ob_list,files,name,glow=True):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; bs=[x for x in nt.nodes if x.type=='BSDF_PRINCIPLED'][0]; bs.inputs['Roughness'].default_value=.85; bs.inputs['Metallic'].default_value=0
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(files[0]); nt.links.new(t.outputs[0],bs.inputs['Base Color'])
    n=nt.nodes.new('ShaderNodeTexImage'); n.image=bpy.data.images.load(files[2]); n.image.colorspace_settings.name='Non-Color'; nm=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(n.outputs[0],nm.inputs[1]); nt.links.new(nm.outputs[0],bs.inputs['Normal'])
    if not glow: files=[files[0]]*3
    g=nt.nodes.new('ShaderNodeTexImage'); g.image=bpy.data.images.load(files[1]); nt.links.new(g.outputs[0],bs.inputs['Emission Color']); bs.inputs['Emission Strength'].default_value=1.5
    for o in ob_list: o.data.materials.clear(); o.data.materials.append(m)
    return m
def shot(path,target,dist,az,el,res=(700,700),lens=50,samples=24):
    """Quick look from az (0 = front, -y), el degrees."""
    from mathutils import Vector
    sc=bpy.context.scene; sc.cycles.samples=samples; sc.cycles.use_denoising=True; sc.render.resolution_x,sc.render.resolution_y=res; sc.view_settings.view_transform='Standard'
    if 'Cam' not in bpy.data.objects:
        c=bpy.data.objects.new('Cam',bpy.data.cameras.new('Cam')); sc.collection.objects.link(c); sc.camera=c
        for nm,e,r,co in (('K',3.2,(.75,.1,-.6),(1,.95,.86)),('R',2.2,(-1.0,0,2.6),(.6,.75,1))):
            l=bpy.data.lights.new(nm,'SUN'); l.energy=e; l.color=co; l.angle=.15; lo=bpy.data.objects.new(nm,l); lo.rotation_euler=r; sc.collection.objects.link(lo)
        w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.16,.19,.2,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.4
    c=bpy.data.objects['Cam']; c.data.lens=lens; T=Vector(target); a,e=np.radians(az),np.radians(el)
    d=Vector((np.sin(a)*np.cos(e),-np.cos(a)*np.cos(e),np.sin(e))); c.location=T+d*dist; c.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); sc.render.filepath=path; bpy.ops.render.render(write_still=True)
