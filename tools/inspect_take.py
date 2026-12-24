"""Camera-space coverage diagnostic, only for tuning the simulation."""
from pathlib import Path
import sys
import numpy as np
import OpenImageIO as oi
from stage import D, H, FOCAL, CX, CY
from simulate import read_points
import json

def diagnostic(points, cell, width=624):
    height = width*9//16
    size = width/1152
    x,s,z = points[points[:,1] < D-0.011].T
    f = size*FOCAL/(D-s)
    u = (CX*size+f*x).astype(int)
    v = (CY*size+f*(H-z)).astype(int)
    r = np.clip(np.round(f*cell*.34),1,24).astype(int)
    m = (u>=-r)&(v>=-r)&(u<width+r)&(v<height+r)
    u,v,r,s = (a[m] for a in (u,v,r,s))
    img = np.zeros((height+100,width+100),np.float32)
    # A conservative coverage estimate, ignoring solid occlusion.
    def stroke(k,x,y,weight):
        np.add.at(img,(v[k]+50+y,u[k]+50+x),weight)
    for rad in sorted(set(r)):
        idx = r==rad
        val = np.ones(np.count_nonzero(idx),np.float32)
        stroke(idx,-rad,-rad,val)
        stroke(idx,rad+1,-rad,-val)
        stroke(idx,-rad,rad+1,-val)
        stroke(idx,rad+1,rad+1,val)
    img = img.cumsum(0).cumsum(1)[50:50+height,50:50+width]
    g = np.full((height,width,3),0.87,np.float32)
    def box(x,y,a,b,val):
        g[int(y*size):int(b*size),int(x*size):int(a*size)] = val
    box(0,489,1152,648,.68)
    box(390,110,893,490,.53)
    box(403,177,548,490,.77)
    box(736,177,881,490,.77)
    box(0,375,294,550,.49)
    box(980,375,1152,550,.49)
    box(610,400,676,491,.65)
    g[img>0] = np.stack([(0.19+0.6*np.exp(-img/8)),0.06+0.02*np.exp(-img/10),0.09+0.02*np.exp(-img/10)],-1)[img>0]
    return (255*g).astype(np.uint8)

if __name__=="__main__":
    folder = Path(sys.argv[1])
    info = json.loads((folder/"shot.json").read_text())
    times = [.076,.19,.265,.365,.485,.60,.72,.85,.90,1]
    images = []
    for t in times:
        frame = min(info['frames'],round(t*info['rate']))
        p = read_points(folder,frame)
        images.append(diagnostic(p,info["h"]))
    sheet = np.concatenate([np.concatenate(images[i:i+2],axis=1) for i in range(0,len(images),2)])
    out = oi.ImageOutput.create(str(folder/"blocking.png"))
    out.open(str(folder/"blocking.png"),oi.ImageSpec(sheet.shape[1],sheet.shape[0],3,oi.UINT8))
    out.write_image(sheet)
    out.close()
