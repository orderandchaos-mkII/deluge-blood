"""Bake contact and wall run-off on unfolded, world-scale strips of plaster.

The same strip definitions drive contact in Blood and UV mapping in Blender.
The map stores only optical coverage. Flow and retained stain accumulate
independently so a moving rivulet never erases a previous hit.
"""
import argparse
import json
from math import ceil
from pathlib import Path

import numpy as np
import OpenImageIO as oi

from kernel import Kernels
from simulate import read_points
from stage import RETURNS


class Atlas:
    last = 3.85
    bottom = .045
    ceiling = 3.53

    def __init__(self, ppm=416):
        self.ppm = ppm
        self.panels = {}
        cursor = .43

        def panel(key, x, s, tx, ts, nx, ns, length):
            nonlocal cursor
            self.panels[key] = (x, s, tx, ts, nx, ns, length, cursor)
            cursor += length

        panel('back',-2.23,0,1,0,0,1,4.46)
        for side in (-1,1):
            cursor += .85
            for i,(a,b,x) in enumerate(RETURNS):
                panel((side,i),side*x,a,0,1,-side,0,min(b,self.last)-a)
                if i < len(RETURNS)-1:
                    step = RETURNS[i+1][2] - x
                    d = 1 if step > 0 else -1
                    panel((side,i,'end'),side*x,b,d*side,0,0,d,abs(step))
        self.width = ceil((cursor+.43)*ppm)
        self.height = ceil((self.ceiling+self.bottom+.24)*ppm)
        self.data = np.array(list(self.panels.values()),np.float32)

    def uv(self, key, x, s, z):
        x0,s0,tx,ts,_,_,length,start = self.panels[key]
        local = (x-x0)*tx+(s-s0)*ts
        return ((start+local)*self.ppm/self.width, (z+self.bottom)*self.ppm/self.height)

    def bind(self, obj, key='back'):
        # Use rest pose UVs so the hit travels with the object.
        mesh = obj.data
        attr = mesh.uv_layers.new(name='Impact')
        for face in mesh.polygons:
            section = key
            if key != 'back' and len(key) == 2:
                side,i = key
                if face.normal.y < -.8 and (side,i,'end') in self.panels:
                    section = (side,i,'end')
                if face.normal.y > .8 and i > 0:
                    section = (side,i-1,'end')
            for index in face.loop_indices:
                v = mesh.vertices[mesh.loops[index].vertex_index].co
                x,y,z = obj.location + (obj.rotation_euler.to_matrix() @ v)
                attr.data[index].uv = self.uv(section, x, -y, z)
        return obj


def write_frame(path, density):
    ny,nx = density.shape
    spec = oi.ImageSpec(nx,ny,1,oi.UINT8)
    spec.attribute('png:compressionLevel',3)
    out = oi.ImageOutput.create(str(path))
    if not out.open(str(path),spec):
        raise RuntimeError(out.geterror())
    if not out.write_image(np.ascontiguousarray(density[::-1,:,None])):
        raise RuntimeError(out.geterror())
    if not out.close():
        raise RuntimeError(out.geterror())


def bake(folder, out, count=None, ppm=416):
    source, dest = Path(folder),Path(out)
    info = json.loads((source/'shot.json').read_text())
    count = count or info['frames']
    dest.mkdir(exist_ok=True, parents=True)
    c = Kernels()
    h, rate = info['h'], info['rate']
    atlas = Atlas(ppm)
    w, height = atlas.width, atlas.height
    film, scratch, stain = (np.zeros((height,w),np.float32) for _ in range(3))
    pixels = np.zeros((height,w),np.uint8)
    previous = np.empty((0,3),np.float32)
    seen = np.zeros(info.get('particles',ceil(9.8*8/h**3)),np.uint8)
    capacity = max(20000, len(seen)//16)
    buffer = np.empty((capacity,7),np.float32)
    live = []
    stats = []
    write_frame(dest/'0000.png',pixels)  # Cycles requests this file before sequence start
    write_frame(dest/'0001.png',pixels)
    for index in range(1,count+1):
        pts = read_points(source,index)
        if not len(previous):
            previous = pts
            write_frame(dest/f"{index+1:04d}.png",pixels)
            continue
        n = c.contacts(pts,previous,atlas.data,seen,buffer,h,rate,atlas.last,atlas.ceiling)
        if n > capacity:
            raise RuntimeError(f"Too many contacts for frame {index}")
        hits = buffer[:n].copy()
        live.insert(0,hits)
        del live[4:]
        for age,events in enumerate(live):
            if len(events):
                c.spread(events,film,w,height,ppm,atlas.bottom,h,age)
        parts = ceil(.50*ppm/rate)
        for _ in range(parts):
            c.drain(film,scratch,stain,pixels,w,height,ppm/(parts*rate))
        write_frame(dest/f"{index+1:04d}.png",pixels)
        previous = pts
        stats.append([index,n,int(np.count_nonzero(pixels>25)),round(float(hits[:,1].max(initial=0)),3)])
        if index % 10 == 0 or index == count:
            print(f"{index:4d}   {n:,} hits   {stats[-1][2]/ppm**2:.3f} m² marked",flush=True)
    meta = dict(ppm=ppm, width=w, height=height, frames=count+1,
                contacts=sum(row[1] for row in stats), max_height=max((row[3] for row in stats),default=0.),
                history=stats)
    (dest/'contact.json').write_text(json.dumps(meta,indent=1)+'\n')
    return meta


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('folder')
    p.add_argument('dest')
    p.add_argument('--count',type=int)
    p.add_argument('--ppm',type=int,default=416)
    opts=p.parse_args()
    bake(opts.folder,opts.dest,opts.count,opts.ppm)
