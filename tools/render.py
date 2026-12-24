"""Render a selection of cached frames with Cycles inside Blender."""
import argparse
from pathlib import Path
import sys
import time

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from stage import LEAD, END
from lobby import Lobby, configure
from materials import liquid
from geometry import new_mesh, upload, set_motion, delete
from surface import Mesher


def parse_args():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--folder", default=".work/bake")
    p.add_argument("--out", default=".work/frames")
    p.add_argument("--walls")
    p.add_argument("--plate", default="reference/01.png")
    p.add_argument("--dry-set", action="store_true", help="Check wall maps without foreground liquid")
    p.add_argument("--no-plate", action="store_true")
    p.add_argument("--samples", type=int, default=16)
    p.add_argument("--width", type=int, default=1152)
    p.add_argument("--shutter", type=float, default=.52)
    p.add_argument("--frames", nargs="+", type=int, default=[1,LEAD+72])
    p.add_argument("--skip", action="store_true")
    p.add_argument("--stride", type=int, default=1)
    p.add_argument("--voxels", type=float, default=2.3)
    p.add_argument("--adapt", type=float, default=.018)
    p.add_argument("--scatter", type=float, default=0.)
    p.add_argument("--absorption", type=float, default=92.)
    p.add_argument("--smooth", type=float, default=.098)
    p.add_argument("--transmission", type=float, default=.991)
    p.add_argument("--still-blend")
    return p.parse_args(sys.argv[sys.argv.index("--")+1:])


def render(opts):
    dest = Path(opts.out).resolve()
    dest.mkdir(parents=True, exist_ok=True)
    mesher = Mesher(opts.folder, voxels=opts.voxels, adaptivity=opts.adapt, stride=opts.stride)
    scene = configure(opts.width, opts.samples, max(END,max(opts.frames)), opts.shutter)
    plate = None if opts.no_plate else opts.plate
    lobby = Lobby(plate, opts.walls).build(mesher.rate)
    mat = liquid(absorption=opts.absorption, scatter=opts.scatter, smooth=opts.smooth,
                 transmission=opts.transmission)
    for frame in opts.frames:
        destfile = dest / f"{frame:04d}.png"
        if opts.skip and destfile.exists():
            continue
        t0 = time.perf_counter()
        print(f"Rendering {frame} → {destfile}", flush=True)
        obj = None
        if frame > LEAD and not opts.dry_set:
            surface = mesher.frame(frame-LEAD)
            if surface is not None:
                obj = new_mesh(lobby.fx, 'Reservoir  /  liquid', mat)
                upload(obj.data, surface.verts, surface.tris, surface.quads)
                set_motion(obj, surface.verts, surface.velocity, frame)
                del surface
        scene.frame_set(frame)
        scene.render.filepath = str(destfile.with_suffix('.partial.png'))
        bpy.ops.render.render(write_still=True)
        Path(scene.render.filepath).replace(destfile)
        if opts.still_blend:
            scene.render.filepath = '//still.png'
            bpy.context.preferences.filepaths.save_version=0
            bpy.ops.wm.save_as_mainfile(filepath=str(Path(opts.still_blend).resolve()),compress=True)
        delete(obj)
        print(f"Frame {frame} finished in {time.perf_counter()-t0:.1f}s", flush=True)


if __name__=="__main__":
    render(parse_args())
