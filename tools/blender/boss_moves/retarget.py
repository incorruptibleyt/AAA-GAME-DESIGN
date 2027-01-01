# bpy: move a Meshy-rigged animation onto the KayKit rig (bone directions matched, rest A/T pose corrected)
import bpy, sys, mathutils
from mathutils import Matrix, Quaternion, Vector
args=[a for a in sys.argv if not a.startswith('--')]
src_path, tgt_path, out_path, name = args[-4:]
DAMP=0.5
MAP = {"hips":"Hips","spine":"Spine01","chest":"Spine","head":"Head",
       "upperarm.l":"LeftArm","lowerarm.l":"LeftForeArm","hand.l":"LeftHand",
       "upperarm.r":"RightArm","lowerarm.r":"RightForeArm","hand.r":"RightHand",
       "upperleg.l":"LeftUpLeg","lowerleg.l":"LeftLeg","foot.l":"LeftFoot","toes.l":"LeftToeBase",
       "upperleg.r":"RightUpLeg","lowerleg.r":"RightLeg","foot.r":"RightFoot","toes.r":"RightToeBase"}
CHILD = {"Hips":"Spine02","Spine01":"Spine","Spine":"neck","Head":"head_end","LeftArm":"LeftForeArm","LeftForeArm":"LeftHand","LeftHand":"LeftHand_End",
         "RightArm":"RightForeArm","RightForeArm":"RightHand","RightHand":"RightHand_End","LeftUpLeg":"LeftLeg","LeftLeg":"LeftFoot","LeftFoot":"LeftToeBase","LeftToeBase":"LeftToe_end",
         "RightUpLeg":"RightLeg","RightLeg":"RightFoot","RightFoot":"RightToeBase","RightToeBase":"RightToe_end"}
bpy.ops.wm.read_factory_settings(use_empty=True)
def imp(p):
    before=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p)
    new=[o for o in bpy.data.objects if o not in before]
    return [o for o in new if o.type=='ARMATURE'][0], new
S, snew = imp(src_path); T, tnew = imp(tgt_path)
act = S.animation_data.action if S.animation_data and S.animation_data.action else None
if act is None:
    act=[a for a in bpy.data.actions if name.split('/')[-1] in a.name or True][0]; S.animation_data_create(); S.animation_data.action=act
f0,f1 = [int(round(x)) for x in act.frame_range]
import os
if os.environ.get("BM_END"): f1 = min(f1, int(os.environ["BM_END"]))   # cut a long clip short (Jan 1 2027: flinches)
sc=bpy.context.scene; sc.render.fps=30
# target: drop its own action
if T.animation_data: T.animation_data.action=None
def wmat(o,b): return o.matrix_world @ o.pose.bones[b].matrix
def bdir(o,b,child):
    h=(o.matrix_world @ o.pose.bones[b].head)
    if child and child in o.pose.bones: t=o.matrix_world @ o.pose.bones[child].head
    else: t=o.matrix_world @ o.pose.bones[b].tail
    return (t-h).normalized()
# rest matrices
for o in (S,T): o.data.pose_position='REST'
bpy.context.view_layer.update()
Srest={s:wmat(S,s).to_quaternion() for s in MAP.values()}
Trest={t:wmat(T,t).to_quaternion() for t in MAP}
TCH={"hips":"spine","spine":"chest","chest":"head","upperarm.l":"lowerarm.l","lowerarm.l":"wrist.l","hand.l":"handslot.l","upperarm.r":"lowerarm.r","lowerarm.r":"wrist.r","hand.r":"handslot.r",
     "upperleg.l":"lowerleg.l","lowerleg.l":"foot.l","foot.l":"toes.l","upperleg.r":"lowerleg.r","lowerleg.r":"foot.r","foot.r":"toes.r","head":None,"toes.l":None,"toes.r":None}
C={}; TD={}
for t,s in MAP.items():
    ds=bdir(S,s,CHILD.get(s)); dt=bdir(T,t,TCH.get(t))
    C[t]= ds.rotation_difference(dt) if t not in ("hips","head") else Quaternion()
    TD[t]=dt
Shh=(S.matrix_world @ S.pose.bones["Hips"].head).copy(); Thh=(T.matrix_world @ T.pose.bones["hips"].head).copy()
k = Thh.z/max(Shh.z,1e-4)
print("hip heights", Shh.z, Thh.z, "k", k, "frames", f0, f1)
print("left arm dirs", bdir(S,"LeftArm","LeftForeArm"), bdir(T,"upperarm.l","lowerarm.l"))
for o in (S,T): o.data.pose_position='POSE'
order=[b.name for b in T.data.bones]  # parents come first in Blender's list
newact=bpy.data.actions.new(name); T.animation_data_create(); T.animation_data.action=newact
for pb in T.pose.bones: pb.rotation_mode='QUATERNION'
for f in range(f0,f1+1):
    sc.frame_set(f)
    for pb in T.pose.bones: pb.matrix_basis=Matrix.Identity(4)
    bpy.context.view_layer.update()
    EX={}
    for side in ("l","r"):   # chibi: a big head hides raised arms, so raised arms swing out to the side
        ub="upperarm."+side; s=MAP[ub]
        dq = wmat(S,s).to_quaternion() @ Srest[s].inverted()
        d = dq @ (C[ub].inverted() @ TD[ub])
        sx = 1.0 if TD[ub].x > 0 else -1.0
        if d.z > 0.05:
            d2 = (d + Vector((sx*1.2*d.z, 0, -0.25*d.z))).normalized()
            EX[side] = d.rotation_difference(d2)
    for bn in order:
        if bn not in MAP: continue
        s=MAP[bn]; pb=T.pose.bones[bn]
        dq = wmat(S,s).to_quaternion() @ Srest[s].inverted()
        if bn in ("spine","chest","head"):   # chibi: a big head makes a deep bow look like a fall
            hq = wmat(S,"Hips").to_quaternion() @ Srest["Hips"].inverted()
            dq = hq.slerp(dq, DAMP)
        q = dq @ C[bn].inverted() @ Trest[bn]
        sd = bn[-1] if bn.split(".")[0] in ("upperarm","lowerarm","hand") else None
        if sd in EX: q = EX[sd] @ q
        cur = T.matrix_world @ pb.matrix
        m = q.to_matrix().to_4x4()
        if bn=="hips":
            m.translation = Thh + ((S.matrix_world @ S.pose.bones["Hips"].head) - Shh)*k
        else:
            m.translation = cur.translation
        # keep the bone's own scale
        pb.matrix = T.matrix_world.inverted() @ m
        bpy.context.view_layer.update()
    for bn in MAP:
        pb=T.pose.bones[bn]
        pb.keyframe_insert("rotation_quaternion",frame=f)
        if bn=="hips": pb.keyframe_insert("location",frame=f)
# export target armature only (with its meshes for checking)
bpy.ops.object.select_all(action='DESELECT')
for o in tnew: o.select_set(o.type=='ARMATURE' or '--mesh' in sys.argv)
for o in snew: o.hide_set(False)
bpy.ops.export_scene.gltf(filepath=out_path, use_selection=True, export_animations=True, export_animation_mode='ACTIVE_ACTIONS', export_force_sampling=True)
print("wrote", out_path)
