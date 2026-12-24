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
