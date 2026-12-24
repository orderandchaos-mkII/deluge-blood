"""Native particle surfacing, OpenVDB contouring and velocity transfer."""
from dataclasses import dataclass
import json
from pathlib import Path
import time

import numpy as np
import openvdb as vdb

from kernel import Kernels
from simulate import read_points


@dataclass
class Surface:
    verts: np.ndarray
    tris: np.ndarray
    quads: np.ndarray
    velocity: np.ndarray    # Blender metres per displayed frame
    points: np.ndarray     # simulation coordinates x, s, z
    flow: np.ndarray       # metres per physical second
    occupancy: np.ndarray  # weighted support of each marker


def load_motion(folder, index, rate):
    # The append-only marker buffer keeps the same index throughout a take.
    # Use centred differences for motion blur and the available one-sided
    # derivative for new particles and the last frame.
    pts = read_points(folder, index)
    vel = np.zeros_like(pts)
    has_next = (Path(folder) / f"{index + 1:04d}.bin").exists()
    if has_next:
        vel[:] = read_points(folder, index+1)[:len(pts)] - pts
    if index > 1:
        prev = read_points(folder, index-1)
        vel[:len(prev)] += pts[:len(prev)] - prev
        if has_next:
            vel[:len(prev)] *= .5
    return pts, vel*rate


class Mesher:
    def __init__(self, folder, voxels=2.35, radius=.955, mean=.385, level=.474,
                 adaptivity=.014, stride=1, pool=.985):
        self.core = Kernels()
        self.folder = folder
        meta = json.loads((Path(folder) / "shot.json").read_text())
        self.rate = meta["rate"]
        self.h = meta["h"] * stride ** (1/3)
        self.stride = stride
        self.pool = pool
        self.voxels = voxels
        self.radius = radius
        self.mean = mean
        # Integral of (1-r^2)^3 on a unit ball, times eight markers per cell.
        self.iso = (64 * np.pi / 315) * 8 * radius**3 * level
        self.adaptivity = adaptivity
        self.support = 1.21

    def frame(self, index):
        points, flow = load_motion(self.folder, index, self.rate)
        s = self.stride
        return self.reconstruct(np.ascontiguousarray(points[::s]), np.ascontiguousarray(flow[::s]))

    def settle_floor(self, field, origin):
        """Reconstruct the shallow, connected part of the surge by depth."""
        nz,ny,nx = field.shape
        plane = nx*ny
        dx = self.h/self.voxels
        bottom = int(np.ceil(-origin[2]/dx))
        limit = min(nz-2, bottom + round(.649/dx))
        if limit < bottom+3:
            return
        depth = np.zeros(plane,np.float32)
        self.core.columns(field, depth, plane, bottom, limit, self.iso/.474, dx)
        temp = np.empty_like(depth)

        def blur(data, extent):
            result = np.empty_like(data)
            radius = max(1,round(extent/dx))
            for _ in range(3):
                self.core.filter(data, temp, ny, nx, 1, nx, radius)
                self.core.filter(temp, result, nx, ny, nx, 1, radius)
                data = result
            return result

        mid = blur(depth,.032)
        low = blur(mid,.125)
        self.core.runout(field, depth, mid, low, nx, plane, limit, origin[0], origin[1],
                         dx, self.iso, self.pool)

    def reconstruct(self, points, flow):
        if not len(points):
            return None
        t0 = time.perf_counter()
        # Fixed world-space lattice origin is crucial. A moving sampling
        # grid turns even a stationary free surface into temporal noise.
        h = self.h
        origin = np.array([-np.ceil(2.5/h)-5, -5, -5], dtype=np.float32)
        dims = np.ceil(points.max(axis=0) / h - origin).astype(int) + 6
        ordered = np.empty_like(points)
        ids = np.empty(len(points),np.uint32)
        rx, ry, rz = np.ceil(dims/self.support).astype(int)
        start = np.zeros(rx*ry*rz+1, np.uint32)
        bins = (rx, rx*ry, 1/self.support)
        self.core.bins(points / h - origin, start, ordered, ids, *bins)
        nx, ny, nz = np.ceil(dims*self.voxels).astype(int)
        field = np.zeros((nz,ny,nx),np.float32)
        weight = np.empty(len(points), np.float32)
        self.core.density(ordered, start, ids, weight, field, *bins, nx, nx * ny,
                          self.voxels, self.radius, self.mean, -origin[2])
        if self.pool > 0:
            self.settle_floor(field, origin*h)
        t1 = time.perf_counter()
        # Negative density yields an outward facing contour. Swapping x and
        # z and inverting s retains handedness in Blender.
        grid = vdb.FloatGrid(0.0)
        field *= -1
        grid.copyFromArray(field)
        del field
        verts, tris, quads = grid.convertToPolygons(isovalue=-self.iso, adaptivity=self.adaptivity)
        del grid
        t2 = time.perf_counter()
        verts = np.ascontiguousarray(verts[:,::-1]) / self.voxels
        velocity = np.zeros_like(verts)
        self.core.velocities(ordered, start, ids, flow, verts, velocity, *bins)
        velocity /= self.rate
        verts += origin
        verts *= h
        verts[:,1] *= -1
        print(f"Surface of {len(points):,} markers at {h*1000/self.voxels:.2f} mm "
              f"→ {len(verts):,} vertices, {len(tris)+len(quads):,} faces. "
              f"Field {t1-t0:.2f}s, contour {t2-t1:.2f}s, "
              f"velocity {time.perf_counter()-t2:.2f}s.", flush=True)
        return Surface(verts, tris, quads, velocity, points, flow, weight)


if __name__ == "__main__":
    import sys
    mesh = Mesher(sys.argv[1]).frame(int(sys.argv[2]))
    print('Neighbour weights', np.quantile(mesh.occupancy,[0,.01,.1,.5,.9,1]))
    print('Isolated markers', np.count_nonzero(mesh.occupancy < 1.29))
    print('Physical velocities', np.quantile(np.linalg.norm(mesh.flow,axis=1),[0,.1,.5,.9,.99,1]))
    print('Centroid', mesh.verts.mean(axis=0))
    a,b,c,d = mesh.verts[mesh.quads].transpose(1,0,2)
    vol = np.sum((a+b+c+d) * np.cross(c-a,d-b))/24
    a,b,c = mesh.verts[mesh.tris].transpose(1,0,2)
    vol += np.sum(a * np.cross(b,c))/6
    print('Signed volume',vol)
