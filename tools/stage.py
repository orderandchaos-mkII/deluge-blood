"""Shared shot dimensions, in metres. s increases toward camera = Blender -Y."""
from math import ceil
# Calibrated to the clean plate, normalized to a width of 1152 units.
D = 6.55
CX, CY = 642.0, 402.0
PPM = 148.0
FOCAL = PPM * D
H = (489.0 - CY) / PPM
FPS = 24
LEAD = 35
RATE = 144
END = 192
HALF_WIDTH = 2.19
REACH = D + 0.70
HEIGHT = 3.7

def project(x, s, z):
    k = FOCAL / (D - s)
    return CX + k * x, CY + (H - z) * k

def lift(u,v,s=0):
    q = (D - s) / FOCAL
    return (u - CX) * q, s, H + (CY - v) * q

# Inner face of each stepped return with longitudinal interval.
RETURNS = [(0.0, 1.20, 2.19), (1.20, 1.72, 1.77), (1.72, 2.35, 1.94), (2.35, 2.75, 2.04), (2.75, 7.35, 2.22)]
# Closed volumes used by both the fluid solve and the set builder.
def volumes():
    for side in (-1, 1):
        for a,b,x in RETURNS:
            yield "wall", (side*(x+0.35), (a+b)/2, 1.97), (0.70, b-a, 3.98)
        yield "radiator", (side * 1.764, 1.99, 0.49), (0.23, 0.60, 0.89)
        table = 1.626 if side < 0 else 1.697
        yield "table", (side * table, 2.384, 0.534), (0.46, 0.415, 0.098)
        for dx in (-0.19,0.19):
            for ds in (-0.173,0.173):
                yield "table leg", (side * (table + dx), 2.384+ds, 0.25), (0.071,0.07,0.49)
        yield "seat", (side * 1.79, 3.035, 0.267), (0.735, 0.935, 0.315)
        yield "back", (side * 2.092, 3.035, 0.611), (0.144, 0.944, 0.62)
        for ds in (-0.412,0.412):
            yield "arm", (side * 1.79, 3.035 + ds, 0.535), (0.735, 0.128, 0.279)
            for dx in (-0.311,0.311):
                yield "foot", (side * (1.79 + dx), 3.035 + ds, 0.074), (0.073,0.078,0.15)
    # Flat-fronted camera housing just behind the lens port.
    yield "camera box", (0, D + 0.21, 0.53), (2.36, 0.54, 1.19)
