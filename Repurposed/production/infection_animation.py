"""Bake CC0 upper-body motion and authored conversion poses onto the field suit."""
import math
import sys
from pathlib import Path
import bpy
from mathutils import Quaternion, Vector

project = Path(__file__).resolve().parents[1]
clips = Path(sys.argv[sys.argv.index("--") + 1])
blends = project / "blends"
mapping = {
    "Hips": "pelvis", "Abdomen": "spine_01", "Torso": "spine_03",
    "Neck": "neck_01", "Head": "Head",
}
for side in "LR":
    for bone, source in zip(("Shoulder", "UpperArm", "LowerArm", "Fist"),
                            ("clavicle", "upperarm", "lowerarm", "hand")):
        mapping[f"{bone}.{side}"] = f"{source}_{side.lower()}"


def sample(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(clips / (name + ".glb")))
    scene = bpy.context.scene
    objects = {k: bpy.data.objects[v] for k, v in mapping.items()}
    duration = max(int(a.frame_range[1]) for a in bpy.data.actions)
    samples = []
    for frame in range(duration + 1):
        scene.frame_set(frame)
        samples.append({k: o.matrix_local.to_quaternion() for k, o in objects.items()})
    # Convert parent-space deltas into armature axes at the source's start pose.
    scene.frame_set(0)
    parents = {k: o.parent.matrix_world.to_quaternion() for k, o in objects.items()}
    return [{k: parents[k] @ (q @ samples[0][k].inverted()) @ parents[k].inverted()
             for k, q in pose.items()} for pose in samples]


reaction = sample("Hit_to_the_chest")
stagger = sample("Walk_zombie_forwards")
collapse = sample("Death_fall_backwards")
bpy.ops.wm.open_mainfile(filepath=str(blends / "researcher.blend"), use_scripts=False)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.render.fps = 30
rig = next(o for o in scene.objects if o.type == "ARMATURE")
data = rig.animation_data
for track in list(data.nla_tracks):
    if track.name.startswith("Infection"): data.nla_tracks.remove(track)
for action in list(bpy.data.actions):
    if action.name.startswith("Infection"): bpy.data.actions.remove(action)
data.use_nla = False
data.action = next(track.strips[0].action for track in data.nla_tracks if track.name == "Idle")
scene.frame_set(0)
rest = {b.name: (b.rotation_quaternion.copy(), b.location.copy()) for b in rig.pose.bones}

# World-axis offsets are translated into each target bone's rest frame.
def orient(bone, rotations):
    axis = bone.bone.matrix_local.to_quaternion()
    q = Quaternion()
    for i, angle in enumerate(rotations):
        q = q @ Quaternion(Vector([float(k == i) for k in range(3)]), math.radians(angle))
    return axis.inverted() @ q @ axis


def author(name, duration, motion, amount, choreography):
    action = bpy.data.actions.new(name)
    data.action = action
    for frame in range(duration + 1):
        u = frame / duration
        index = min(round(u * (len(motion) - 1)), len(motion) - 1)
        angles, lowering = choreography(u)
        for b in rig.pose.bones:
            baseline, location = rest[b.name]
            b.rotation_quaternion = baseline
            b.location = location
            if b.name in mapping:
                axis = b.bone.matrix_local.to_quaternion()
                delta = Quaternion().slerp(motion[index][b.name], amount)
                b.rotation_quaternion = (axis.inverted() @ delta @ axis) @ baseline
            if b.name in angles:
                b.rotation_quaternion = orient(b, angles[b.name]) @ b.rotation_quaternion
            if b.name == "Body":
                b.location += b.bone.matrix_local.to_quaternion().inverted() @ Vector((0, 0, -lowering))
            b.keyframe_insert("rotation_quaternion", frame=frame, group=b.name)
            b.keyframe_insert("location", frame=frame, group=b.name)
    data.action = None
    track = data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, action)


def crouch(amount):
    angles = {}
    for side, direction in (("L", 1), ("R", -1)):
        angles[f"UpperLeg.{side}"] = (-48 * amount, 0, direction * 8 * amount)
        angles[f"LowerLeg.{side}"] = (103 * amount, 0, 0)
    return angles


def progression(u):
    a = math.sin(math.pi * u / 2)
    return {"Torso": (-20*a, 17*a, 10*a), "Head": (-10*a, -22*a, 8*a),
            "UpperArm.R": (24*a, -11*a, -32*a), "LowerArm.R": (0, 0, -44*a)}, .10*a


def distress(u):
    a = .32 + .68*u
    tremor = math.sin(u * 30)
    return {**crouch(a), "Torso": (-31*a, 7*tremor, 12*a),
            "Head": (-12*a, -9*tremor, -9*a), "UpperArm.R": (25*a, -11*a, -32*a),
            "LowerArm.R": (0, 0, -43*a)}, .49*a


def conversion(u):
    arc = math.sin(math.pi * u)
    return {**crouch(1), "Torso": (-27 + 54*arc - 40*u, 26*arc, -18*u),
            "Head": (29*arc-24*u, -31*arc, 22*u),
            "UpperArm.L": (-25*arc, -22*arc, -37*arc),
            "UpperArm.R": (35*arc, -25*arc, 35*arc)}, .49 + .31*u


author("InfectionOnset", 12, reaction, .62,
       lambda u: ({"Torso":(-16*math.sin(math.pi*u), 10*u, 0)}, .07*u))
author("InfectionProgression", 22, stagger, .38, progression)
author("InfectionDistress", 24, stagger, .23, distress)
author("InfectionConversion", 30, collapse, .22, conversion)
data.use_nla = True

# Taper the bulky glove silhouette while preserving existing skin weights.
mesh = next(o for o in scene.objects if o.type == "MESH" and not o.hide_render)
if not mesh.get("phase2_fit"):
    for side in "LR":
        group = mesh.vertex_groups.get(f"Fist.{side}")
        center = rig.data.bones[f"Fist.{side}"].head_local
        for vertex in mesh.data.vertices:
            weight = next((g.weight for g in vertex.groups if g.group == group.index), 0.0)
            offset = vertex.co - center
            vertex.co.y -= offset.y * .17 * weight
            vertex.co.z -= offset.z * .12 * weight
    mesh["phase2_fit"] = True
for ob in scene.objects:
    ob.select_set(ob == rig or ob == mesh)
bpy.context.view_layer.objects.active = rig
bpy.ops.wm.save_as_mainfile(filepath=str(blends/"researcher.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=str(project/"game/models/researcher.glb"),
    export_format="GLB", use_selection=True, export_tangents=True, export_animation_mode="NLA_TRACKS",
    export_force_sampling=True, export_all_influences=False)
