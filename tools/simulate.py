"""Bake the 3D Blood solver to identity-preserving, fixed-point point caches."""
import argparse
import json
import time
from pathlib import Path
from math import ceil
import numpy as np
import zstandard as zstd
from stage import D, H, HEIGHT, RATE, LEAD, END, REACH, volumes
from kernel import Kernels

ORIGIN = np.array([-2.5,-0.5,-0.5], dtype=np.float32)
PRECISION = 8000.0
# Inlet speed factor, sill gap, flank level and speed, jamb speed and bias.
DEFAULTS = [1.06, 0.111, 0.454, 8.96, 8.90, 2.18]

def read_points(folder, frame):
    data = (Path(folder) / f"{frame:04d}.bin").read_bytes()
    xyz = np.frombuffer(zstd.ZstdDecompressor().decompress(data), dtype="<u2").reshape(3, -1)
    return np.ascontiguousarray(xyz.T, dtype=np.float32) / PRECISION + ORIGIN

def save_points(folder, frame, points):
    fixed = np.rint((points - ORIGIN) * PRECISION)
    if len(fixed) and (not np.isfinite(fixed).all() or fixed.min() < 0 or fixed.max() > 65535):
        raise ValueError("Position outside the cache bounds")
    xyz = np.ascontiguousarray(fixed.T, dtype="<u2")
    dest = folder / f"{frame:04d}.bin"
    tmp = dest.with_suffix(".tmp")
    tmp.write_bytes(zstd.ZstdCompressor(level=1).compress(xyz))
    tmp.replace(dest)

def solid_mask(nx,ny,nz,h):
    # Voxel centers in set coordinates.
    x = (np.arange(nx) + 0.5 - nx/2)*h
    s = (np.arange(ny) - 1.5)*h
    z = (np.arange(nz) - 1.5)*h
    solid = np.zeros((nz,ny,nx),np.uint8)
    solid[:2,:,:] = solid[-2:,:,:] = 1
    solid[:,:2,:] = solid[:,-2:,:] = 1
    solid[:,:,:2] = solid[:,:,-2:] = 1
    for name,(cx,cs,cz),(dx,ds,dz) in volumes():
        select = np.ix_(abs(z-cz) < dz/2, abs(s-cs) < ds/2, abs(x-cx) < dx/2)
        solid[select] = 1
    # Tapered stone ashstand at the center of the bank.
    radius = 0.247 - 0.107*z[:,None,None]
    solid[(z[:,None,None]>.159) & (z[:,None,None]<0.60) & ((s[None,:,None]-0.218)**2 + (x[None,None,:]-0.015)**2 < radius**2)] = 1
    # Keep the narrow first row wettable on either side of it.
    solid[2:-2,2,2:-2] = (np.abs(x[2:-2])>2.19)
    return solid

class Simulation:
    def __init__(self, core, h, rate, passes, control, blend=0.997, advect=0.42):
        self.core, self.h, self.passes = core,h,passes
        self.control, self.blend = np.array(control, dtype=np.float32),blend
        self.rate, self.advect = rate, advect
        self.steps = max(1,ceil(16 / (rate * h)))
        self.dt = 1.0 / (rate * self.steps)
        self.nx = nx = 2 * ceil(2.24/h) + 4
        self.ny = ny = ceil(REACH/h) + 5
        self.nz = nz = ceil(HEIGHT/h) + 5
        self.slab = nx * ny
        size = nx * ny * nz
        self.solid = solid_mask(nx,ny,nz,h)
        self.phase = np.random.default_rng(237).random((2*nz,2*nx),dtype=np.float32)
        self.flow = np.zeros((nz,nx),np.float32)
        self.pts = np.empty((max(10000, ceil(9.8*8/h**3)),7),np.float32)
        self.g,self.old,self.mass = [np.zeros((size,3),np.float32) for _ in range(3)]
        self.occ = np.zeros(size,np.uint8)
        self.pressure = np.zeros(size,np.float32)
        self.stencil = np.zeros((size,2),np.float32)
        self.cells = np.empty(size,np.uint32)
        self.n = self.tick = self.wet = 0

    def step(self):
        c = self.core
        dt,nx,slab,h = self.dt,self.nx,self.slab,self.h
        self.flow.fill(0)
        args = (self.n, 1 + self.tick*7823, nx, self.nz, h, (self.tick+.5)*dt, dt, self.control)
        n = c.emit(self.pts,self.phase,self.flow,*args)
        if n > len(self.pts):
            raise RuntimeError("Inflow exceeded particle capacity. Reduce flow or increase capacity.")
        self.n = n
        self.tick += 1
        if not n:
            return
        points = self.pts[:n]
        self.g.fill(0)
        self.mass.fill(0)
        self.old.fill(0)
        self.occ.fill(0)
        c.scatter(points,self.g,self.mass,self.occ,nx,slab,1/h)
        c.faces(self.g,self.old,self.mass,self.solid,self.flow,nx,slab,dt)
        self.wet = c.rhs(self.g,self.mass,self.solid,self.occ,self.pressure,self.stencil,self.cells,nx,slab,0.046*h/dt)
        active = self.cells[:self.wet]
        c.relax(self.pressure,self.stencil,active,nx,slab,self.passes,1.73)
        c.project(self.g,self.pressure,active,self.solid,nx,slab)
        c.transport(points,self.g,self.old,self.solid,nx,slab,1/h,dt,self.blend,self.advect,REACH)
    def frame(self):
        for _ in range(self.steps):
            self.step()
        return self.pts[:self.n,:3]

def bake(opts):
    start = time.perf_counter()
    dest = Path(opts.out)
    dest.mkdir(exist_ok=True,parents=True)
    lib = Kernels()
    sim = Simulation(lib, opts.h, opts.rate, opts.passes, opts.control, opts.blend, opts.advect)
    print(lib.path.name, sim.solid.shape, sim.steps, 'substeps per frame',flush=True)
    info = dict(vars(opts), grid=list(sim.solid.shape), substeps=sim.steps, library=lib.path.name)
    (dest / "shot.json").write_text(json.dumps(info,indent=2)+"\n")
    for f in range(1,opts.frames+1):
        t0 = time.perf_counter()
        points = sim.frame()
        if f % opts.every == 0 or f == opts.frames:
            save_points(dest,f,points)
            if len(points):
                x,s,z = points.T
                left = z[(x<-.24)&(s>0.6)]
                right = z[(x>.55)&(s>0.55)]
                print(f"{f:4}  t={sim.tick*sim.dt:.3f}  n={len(points):8d}, {sim.wet:7d} cells  front {s.max():.2f}m, peaks {left.max(initial=0):.2f}/{right.max(initial=0):.2f}m  {time.perf_counter()-t0:.2f}s/frame", flush=True)
    info.update(particles=sim.n, cubic_metres=sim.n*(opts.h/2)**3, seconds=time.perf_counter()-start)
    (dest / "shot.json").write_text(json.dumps(info,indent=2)+"\n")
    print(info,flush=True)

if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--h", type=float, default=.060)
    cli.add_argument("--rate", type=int, default=RATE)
    cli.add_argument("--frames", type=int, default=END-LEAD)
    cli.add_argument("--passes", type=int, default=24)
    cli.add_argument("--every", type=int, default=1)
    cli.add_argument("--out", default=".work/bake")
    cli.add_argument("--control", type=float, nargs=6, default=DEFAULTS)
    cli.add_argument("--blend", type=float, default=.997)
    cli.add_argument("--advect",type=float,default=.42)
    bake(cli.parse_args())
