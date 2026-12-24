"""Geometric reconstruction of the lift bank and stepped lobby."""
import math
from math import pi, sin, cos
from pathlib import Path

import bpy
from mathutils import Vector

from materials import set_material, emission, load_plate, WallFilm
from stage import CX, CY, D, H, FOCAL, LEAD, END, RATE, FPS, RETURNS, lift, volumes
from kernel import Kernels


def group(name):
    c = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(c)
    return c


def camera(scene, collection):
    data = bpy.data.cameras.new('30.29 mm • shifted film gate')
    data.sensor_fit = 'HORIZONTAL'
    data.sensor_width = 36
    data.lens = 36 * FOCAL / 1152
    data.shift_x, data.shift_y = .5-CX/1152, (CY-324)/1152
    data.clip_start = .009
    data.clip_end = 40
    data.dof.use_dof = True
    data.dof.aperture_fstop = 3.4
    data.dof.focus_distance = 4.85
    data.dof.aperture_blades = 8
    data.passepartout_alpha = 1
    o = bpy.data.objects.new('A  /  low angle · locked', data)
    o.location = 0, -D, H
    o.rotation_euler = pi/2, 0, 0
    collection.objects.link(o)
    scene.camera = o
    return o


def configure(width, samples, end=END, shutter=.52):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.name = 'The lift lobby'
    sc.render.engine = 'CYCLES'
    sc.render.fps = FPS
    sc.render.resolution_x = width
    sc.render.resolution_y = round(width*9/16)
    sc.render.resolution_percentage = 100
    sc.render.use_motion_blur = True
    sc.render.motion_blur_shutter = shutter
    sc.render.film_transparent = False
    sc.render.filter_size = 1.85
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGB'
    sc.render.image_settings.color_depth = '8'
    sc.view_settings.view_transform = 'Standard'
    sc.frame_start, sc.frame_end = 1, end
    c = sc.cycles
    c.samples = samples
    c.use_adaptive_sampling = True
    c.adaptive_threshold = .035
    c.adaptive_min_samples = min(8,samples)
    c.use_denoising = True
    c.denoiser = 'OPENIMAGEDENOISE'
    c.max_bounces = 11
    c.diffuse_bounces = 2
    c.glossy_bounces = 4
    c.transmission_bounces = 8
    c.transparent_max_bounces = 6
    c.volume_bounces = 1
    c.caustics_reflective = False
    c.caustics_refractive = False
    c.sample_clamp_indirect = 5.0
    c.blur_glossy = .25
    world = bpy.data.worlds.new('Warm plaster bounce')
    sc.world = world
    world.color = (.055,.048,.042)
    cam = camera(sc,group('00   CAMERA'))
    for label,frame in [('Locked frame',1), ('First leak',LEAD+1),('Returns',LEAD+42),
                        ('Crest',LEAD+79),('Glass',LEAD+136)]:
        if frame <= end:
            sc.timeline_markers.new(label,frame=frame)
    for window in bpy.context.screen.areas:
        if window.type == 'VIEW_3D':
            sp = window.spaces.active
            sp.region_3d.view_perspective = 'CAMERA'
            sp.region_3d.view_camera_zoom = 13.5
            sp.shading.color_type = 'MATERIAL'
            sp.overlay.show_overlays = False
    return sc


CUBE = [(x,y,z) for z in (-.5,.5) for y in (-.5,.5) for x in (-.5,.5)]
FACES = [(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)]


class Lobby:
    def __init__(self,plate,walls=None):
        self.plate = load_plate(plate)
        self.arc = group('01   ARCHITECTURE')
        self.lifts = group('02   THE LIFTS')
        self.trim = group('03   SIGNAGE & INLAY')
        self.props = group('04   FURNITURE')
        self.lamps = group('05   LIGHTS & BOUNCE')
        self.fx = group('06   LIQUID')
        self._materials()
        self.film = WallFilm(walls) if walls else None
        if self.film:
            for material in (self.wall,self.red,self.trimwood,self.brass,self.art,
                             self.iron,self.copper,self.walnut,self.ceramic):
                self.film.apply(material)

    def mark_walls(self):
        if not self.film:
            return
        atlas = self.film.atlas
        for obj in list(self.arc.objects)+list(self.props.objects)+list(self.lifts.objects)+list(self.trim.objects):
            x,y,z = obj.location
            s = -y
            if obj in self.lifts.objects.values() or obj in self.trim.objects.values() or s < 0.31:
                atlas.bind(obj)
            elif obj in self.arc.objects.values() or obj.name.startswith(('Landscape','Woven wall')):
                for i,(a,b,_) in enumerate(RETURNS):
                    if a <= s < b:
                        atlas.bind(obj,(-1 if x<0 else 1,i))
                        break

    def _materials(self):
        def surface(name, color, **options):
            return set_material(name, color, self.plate, **options)
        self.wall = surface('Plaster · linen', (.65,.601,.493), occlusion=.75,depth=.65)
        self.trimwood = surface('Wainscot · lamp black',(.019,.022,.022))
        self.floor = surface('Terrazzo · honey',(.232,.159,.089), roughness=.29, depth=.32,
                             occlusion=.84,reflection=.022)
        self.walnut = surface('Walnut · oiled',(.157,.063,.025))
        self.iron = surface('Cast iron · ebony',(.042,.028,.019),metal=.47)
        self.copper = surface('Copper · patinated',(.36,.113,.056),metal=.52)
        self.brass = surface('Brass · burnished',(.39,.234,.095),metal=.72,roughness=.34)
        self.red = surface('Lift doors · vermilion',(.39,.018,.011),roughness=.34,
                           metal=.12,depth=.47,occlusion=.79,reflection=.002)
        self.ceramic = surface('Stoneware · umber',(.29,.181,.117))
        self.fabric = surface('Upholstery · check',(.126,.071,.034),weave=True)
        self.art = surface('Prints · slate blue',(.094,.151,.164))
        self.recess = set_material('Shaft · unlit',(.003,.001,.001),None,roughness=.89)
        self.ceil = set_material('Ceiling · bounce',(.36,.337,.31),None,roughness=.76)

    def mesh(self, collection, name, location, verts, faces, mat, bevel=0, smooth=False):
        m = bpy.data.meshes.new(name)
        m.from_pydata(verts, [], faces)
        if smooth:
            for f in m.polygons:
                f.use_smooth = True
        m.update()
        obj = bpy.data.objects.new(name,m)
        collection.objects.link(obj)
        obj.location = location[0],-location[1],location[2]
        obj.data.materials.append(mat)
        if self.plate and collection != self.lamps:
            # The frame already contains the set's static shadows.
            obj.visible_shadow = False
        if bevel > 0:
            mod = obj.modifiers.new('Edge radius','BEVEL')
            mod.width, mod.segments = bevel, 4
            mod.harden_normals = True
        return obj

    def box(self,col,name,loc,size,mat,bevel=0):
        sx,sy,sz = size
        return self.mesh(col,name,loc,[(sx*x,sy*y,sz*z) for x,y,z in CUBE],FACES,mat,bevel)

    def lathe(self,col,name,loc,profile,mat,sides=64):
        verts,faces = [],[]
        for i,(r,z) in enumerate(profile):
            for j in range(sides):
                a = 2*pi*j/sides
                verts.append((r*cos(a),r*sin(a),z))
                if i:
                    q = sides*i+j
                    u = sides*i+(j+1)%sides
                    faces.append((q-sides,u-sides,u,q))
        faces += [tuple(reversed(range(sides))),tuple(range(len(verts)-sides,len(verts)))]
        return self.mesh(col,name,loc,verts,faces,mat,smooth=True)

    def rect(self,col,name,u,v,r,b,s,d,mat,bevel=.0):
        # Solve the front four corners in world space from their image bounds.
        x,_,z = lift((u+r)*.5, (v+b)*.5, s)
        scale = (D-s) / FOCAL
        return self.box(col,name,(x,s-d*.5,z),((r-u)*scale,d,(b-v)*scale),mat,bevel)

    def line(self,name,a,b,s,width,mat):
        x1,_,z1 = lift(*a,s)
        x2,_,z2 = lift(*b,s)
        m = self.box(self.trim,name,((x1+x2)/2,s,(z1+z2)/2),
                     (math.hypot(x2-x1,z2-z1),.006,width),mat,.001)
        m.rotation_euler[1] = -math.atan2(z2-z1,x2-x1)
        return m

    def architecture(self):
        self.box(self.arc,'Stone floor',(0,3.63,-.09),(6.5,8.8,.18),self.floor)
        self.box(self.arc,'Ceiling',(0,3.52,3.93),(6.5,8.63,.24),self.ceil)
        self.box(self.arc,'Back wall',(0,-.38,1.92),(6,.20,4.25),self.wall)
        for sign in (-1,1):
            side = 'L' if sign==-1 else 'R'
            self.box(self.arc,side+'  plaster cheek',(sign*2.36,-.122,1.98),
                     (1.25,.20,4.07),self.wall)
            self.box(self.arc,side+'  skirting',(sign*2.34,-.018,.551),
                     (1.21,.044,1.105),self.trimwood,.006)
            for a,b,x in RETURNS:
                self.box(self.arc,side+'  return',(sign*(x+.32),(a+b)/2,1.92),
                         (.64,b-a,3.94),self.wall,.004)
                self.box(self.arc,side+'  wainscot',(sign*(x+.283),(a+b)/2,.577),
                         (.59,b-a+.008,1.154),self.trimwood,.003)
                self.box(self.arc,side+'  dado rail',(sign*(x+.274),(a+b)/2,1.161),
                         (.61,b-a+.024,.027),self.trimwood,.005)
                n = max(1,round((b-a)/.19))
                for j in range(n):
                    self.box(self.arc,side+'  stile',(sign*(x-.013),a+(j+.5)*(b-a)/n,.525),
                             (.01,.011,1.05),self.trimwood,.003)
            # Framed prints lie in the second return.
            for width, height, x, mat in [(.39,.538,1.923,self.brass),
                                          (.357,.502,1.915,self.wall),(.319,.45,1.907,self.art)]:
                self.box(self.props,'Landscape  /  '+side,(sign*x,2.10,1.86),
                         (.016,width,height),mat,.003)
            if sign < 0:
                self.box(self.props,'Woven wall hanging',(-2.195,3.20,1.94),
                         (.021,.97,1.43),self.walnut,.005)

    def elevators(self,rate=RATE):
        core = Kernels()
        self.rect(self.lifts,'Lintel  /  blackened oak',390,110,894,176,.088,.197,self.trimwood,.007)
        for u,r in [(390,404),(548,612),(671.5,735),(881,894)]:
            self.rect(self.lifts,'Jamb',u,175,r,490,.055,.173,self.trimwood,.0045)
        self.rect(self.lifts,'Centre panel',611,174,673,491,.014,.124,self.red,.004)
        self.rect(self.lifts,'Left  /  pocket',400,171,549,493,-.206,.04,self.recess)
        self.rect(self.lifts,'Left  /  lower track',403,486,549,490,.025,.17,self.iron)
        self.rect(self.lifts,'Left  /  fixed leaf',476.5,177,548,490,.007,.038,self.red,.003)
        panel = self.rect(self.lifts,'Left  /  sliding leaf',403,178,477,490,-.036,.031,self.red,.004)
        initial = panel.location.x
        for f in range(0, int(.34*rate)+2):
            panel.location.x = initial + core.gate(f/rate)
            panel.keyframe_insert('location',frame=LEAD+f,index=0)
        for u,r in [(735,807.5),(808,882)]:
            self.rect(self.lifts,'Right  /  fixed leaf',u,174,r,491,.0,.092,self.red,.004)
        for ux in (580,703):
            self.rect(self.trim,'Call plate',ux-5.6,314,ux+5.6,347,.068,.017,self.brass,.009)
            for y in (323,334):
                o=self.lathe(self.trim,'Call button',lift(ux,y,.075),[(.014,0),(.014,.009),(.011,.012)],self.brass,28)
                o.rotation_euler.x=pi/2
            for y in (207,235,263,292,370,405,434):
                for t in (-1,1):
                    self.line('Notched inlay',(ux,y-9),(ux+t*13,y+4),.057,.012,self.copper)
                    self.line('Notched inlay',(ux+t*13,y+4),(ux+t*26,y-7),.057,.012,self.copper)
        for ux in (401,478,558,640,720,800,878):
            for t in (-1,1):
                self.line('Frieze',(ux,126),(ux+t*15,141),.089,.014,self.copper)
                self.line('Frieze',(ux,156),(ux+t*15,141),.089,.014,self.copper)
                if ux not in (401,878):
                    self.line('Frieze',(ux+t*10,132),(ux+t*32,132),.089,.011,self.copper)
                    self.line('Frieze',(ux+t*10,150),(ux+t*32,150),.089,.011,self.copper)
        # Analog floor indicators and asymmetric needles.
        for ux,uy,angle in [(479,90,2.19),(804,87,1.64)]:
            v = []
            for i in range(49):
                a = i*pi/48
                for r in (24.6,33.7):
                    px,_,pz = lift(ux+r*cos(a),uy-r*sin(a),.037)
                    v.append((px,0,pz))
            f=[(i,i+1,i+3,i+2) for i in range(0,96,2)]
            dial = self.mesh(self.trim,'Indicator  /  cast arch',(0,.037,0),v,f,self.iron)
            mod=dial.modifiers.new('Cast depth','SOLIDIFY')
            mod.thickness=.009
            self.rect(self.trim,'Indicator  /  foot',ux-33.5,uy-1,ux+33.5,uy+6,.039,.011,self.iron,.004)
            for r,d,mat in [(12.4,.043,self.iron),(3.3,.057,self.brass)]:
                o=self.lathe(self.trim,'Indicator  /  boss',lift(ux,uy,d),
                             [(r/148,0),(r/148,.006),(r/158,.009)],mat)
                o.rotation_euler.x=pi/2
            self.line('Needle',(ux,uy),(ux+27*cos(angle),uy-27*sin(angle)),.054,.006,self.brass)
            for a in (.25,.9,1.57,2.23,2.89):
                self.line('Index',(ux+26*cos(a),uy-26*sin(a)),(ux+30*cos(a),uy-30*sin(a)),.04,.008,self.brass)

    def furniture(self):
        self.lathe(self.props,'Ashstand  /  stoneware',(.015,.218,0),[
            (.18,.001),(.203,.012),(.203,.063),(.228,.083),(.23,.102),
            (.18,.572),(.179,.598),(.173,.602),(.156,.602),(.148,.54),(.14,.49)],self.ceramic)
        for label,loc,size in volumes():
            x,s,z = loc
            dx,ds,dz = size
            side = 'L' if x < 0 else 'R'
            sign = 1 if x>0 else -1
            if label in ('seat','arm','back'):
                if label == 'seat':
                    self.box(self.props,side+'  seat base',(x,s,z-.061),(dx,ds,dz-.122),self.fabric,.035)
                    self.box(self.props,side+'  piped cushion',(x,s,z+.095),(dx+.01,ds-.024,.151),self.fabric,.046)
                elif label == 'back':
                    back=self.box(self.props,side+'  seat back',loc,(dx+.036,ds,dz),self.fabric,.054)
                    back.rotation_euler.y=sign*.19
                else:
                    self.box(self.props,side+'  armrest',(x,s,.382),(dx,ds,.588),self.fabric,.032)
            elif label == 'radiator':
                self.box(self.props,side+'  heater casing',loc,(dx-.033,ds-.012,dz),self.iron,.021)
                for i in range(13):
                    self.box(self.props,side+'  radiator fin',(x,s+(i-6)*.047,z),
                             (dx,.03,dz-.021),self.brass,.013)
                cap=self.lathe(self.props,'Brass valve',(x,s+ds*.5,z+.364),
                               [(.032,0),(.033,.02),(.026,.035),(.018,.04)],self.brass,24)
                cap.rotation_euler.x=pi/2
            elif label in ('table','table leg','foot'):
                self.box(self.props,side+'  '+label,loc,size,self.walnut,.009)
                if label=='table':
                    self.box(self.props,side+'  stretcher',(x,s,.086),(dx-.015,ds-.015,.045),self.walnut,.006)
        self.box(self.props,'R  near table',(1.747,3.65,.54),(.52,.48,.115),self.walnut,.012)
        self.box(self.props,'R  near stretcher',(1.747,3.65,.081),(.50,.47,.051),self.walnut,.008)
        for s in (3.45,3.83):
            self.box(self.props,'R  near leg',(1.53,s,.269),(.062,.071,.535),self.walnut,.006)
    def lighting(self):
        def panel(name, loc, point, size, watts, tint):
            light = bpy.data.lights.new(name,'AREA')
            light.color = tint
            light.shape = 'RECTANGLE'
            light.size,light.size_y=size
            light.energy = watts if self.plate else watts * 7
            obj = bpy.data.objects.new(name,light)
            obj.location = loc
            obj.rotation_euler = (Vector(point)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
            self.lamps.objects.link(obj)
        panel('01  bank • soft top', (-.2,-.85,3.69),(0,-2.36,.42),(1.8,1.28),36,(1,.92,.83))
        panel('02  right wall • skirted', (1.52,-2.74,3.66),(-1,-1,.84),(.65,1.8),18,(.82,.90,1))
        panel('03  lens side • fill', (-.47,-5.66,2.74),(0,-2.05,.81),(2.42,1.2),26,(1,.956,.89))
        panel('04  left return', (-1.48,-2.15,3.58),(.6,-.3,1.5),(.66,1.27),14,(1,.88,.74))
        # A soft reflection between the lifts catches the shallow advancing
        # wave at grazing angles. It contributes only to specular reflection.
        bounce=emission('Silver bounce · soft edge',(.77,.88,1),.63,.93)
        board=self.mesh(self.lamps,'Bounce  /  low silver',(.04,.36,.995),
                        [(-2,0,-.72),(2,0,-.72),(2,0,.72),(-2,0,.72)],[(0,1,2,3)],bounce)
        board.visible_camera = board.visible_shadow = board.visible_diffuse = False
        board.visible_volume_scatter = board.visible_transmission = False
        board.display_type='WIRE'

    def build(self,rate=RATE):
        self.architecture()
        self.elevators(rate)
        self.furniture()
        self.lighting()
        self.mark_walls()
        return self
