"""Fast Blender mesh upload. All positions are in metres, in Blender space."""
import bpy
import numpy as np


def upload(mesh, verts, tris, quads):
    mesh.clear_geometry()
    mesh.vertices.add(len(verts))
    mesh.vertices.foreach_set("co", np.require(verts, dtype=np.float32, requirements="C").ravel())
    nt, nq = len(tris), len(quads)
    mesh.loops.add(nt * 3 + nq * 4)
    indices = np.concatenate([tris.ravel(), quads.ravel()]).astype(np.int32, copy=False)
    mesh.loops.foreach_set("vertex_index", indices)
    mesh.polygons.add(nt + nq)
    starts = np.concatenate([3 * np.arange(nt, dtype=np.int32),
                             nt * 3 + 4 * np.arange(nq, dtype=np.int32)])
    mesh.polygons.foreach_set("loop_start", starts)
    mesh.polygons.foreach_set("use_smooth", np.ones(nt + nq, dtype=bool))
    mesh.update(calc_edges=True)


def new_mesh(collection, name, material):
    mesh = bpy.data.meshes.new(name)
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    return obj


def set_motion(obj, verts, velocity, frame):
    # Cycles samples the same topology either side of the shutter centre.
    # Reconstructing different OpenVDB contours at those times would destroy
    # that correspondence. A linear shape key uses the known velocities.
    if not len(verts):
        return
    obj.shape_key_add(name="Exposure centre", from_mix=False)
    key = obj.shape_key_add(name="One frame of flow", from_mix=False)
    key.data.foreach_set("co", np.ascontiguousarray(verts+velocity, dtype=np.float32).ravel())
    key.slider_min, key.slider_max = -2., 2.
    for k in (-1,0,1):
        key.value = k
        key.keyframe_insert("value", frame=frame+k)
    anim = obj.data.shape_keys.animation_data
    for layer in anim.action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for curve in bag.fcurves:
                    for point in curve.keyframe_points:
                        point.interpolation = 'LINEAR'


def delete(obj):
    if obj is not None:
        m = obj.data
        bpy.data.objects.remove(obj,do_unlink=True)
        if m.users == 0:
            bpy.data.meshes.remove(m)
