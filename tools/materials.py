"""Cycles shaders for the locked camera, indirect lighting and liquid."""
from pathlib import Path

import bpy

from stage import D, H, CX, CY, FOCAL


class Graph:
    def __init__(self, name, color=(.5, .5, .5)):
        self.mat = bpy.data.materials.new(name)
        self.mat.diffuse_color = (*color, 1)
        self.mat.cycles.emission_sampling = 'NONE'
        self.tree = self.mat.node_tree
        self.tree.nodes.clear()
        self.out = self.node('OutputMaterial', 0, 0, 'Cycles')

    def node(self, kind, x, y, label='', **attrs):
        obj = self.tree.nodes.new('ShaderNode' + kind)
        obj.location = x, y
        if label:
            obj.label = label
        for key, value in attrs.items():
            setattr(obj, key, value)
        return obj

    def put(self, node, key, value):
        if isinstance(value, bpy.types.NodeSocket):
            self.tree.links.new(value, node.inputs[key])
        else:
            node.inputs[key].default_value = value
        return node

    def simple(self, kind, op, values, x, y, label=''):
        n = self.node(kind, x, y, label, operation=op)
        for i, v in enumerate(values):
            self.put(n, i, v)
        return n.outputs[0]

    def mix_color(self, factor, a, b, x, y, label='', mode='MIX'):
        n = self.node('MixRGB', x, y, label, blend_type=mode)
        self.put(n, 0, factor)
        self.put(n, 1, a)
        self.put(n, 2, b)
        return n.outputs[0]


def load_plate(path):
    if not path:
        return None
    path = Path(path).resolve()
    image = bpy.data.images.load(str(path), check_existing=True)
    image.name = 'Lobby  •  clean frame'
    image.colorspace_settings.name = 'sRGB'
    image.pack()
    return image


def set_material(name, rgb, plate, metal=0.0, roughness=.48, occlusion=.65,
                 depth=.38, reflection=0.0, weave=False):
    """A calibrated projection for the lens and the same set in reflections.

    Project world positions again for secondary rays. Reusing camera pixels on
    those rays would paste door colours onto objects that reflect the ceiling.
    The plate contains the existing set illumination. Ambient occlusion and
    contact reflection provide the moving interaction pass.
    """
    g = Graph(name, rgb)
    n, put = g.node, g.put
    rgba = (*rgb, 1)
    if not plate:
        bs = n('BsdfPrincipled', -320, 0, 'Physical finish')
        put(bs, 'Base Color', rgba)
        put(bs, 'Roughness', roughness)
        put(bs, 'Metallic', metal)
        if weave:
            mat_grid(g, bs, rgba)
        put(g.out, 'Surface', bs.outputs[0])
        return g.mat
    geometry = n('NewGeometry', -2070, 510, 'World position')
    local = g.simple('VectorMath', 'SUBTRACT', [geometry.outputs['Position'], (0,-D,H)],
                     -1840, 530, 'From film gate')
    split = n('SeparateXYZ', -1650, 270)
    put(split, 0, local)
    forward = g.simple('Math','MAXIMUM',[split.outputs['Y'], .001],-1480,260)
    div = g.simple('VectorMath','DIVIDE',[local,forward],-1280,530,'Perspective')
    uv = g.simple('VectorMath','MULTIPLY_ADD',
                  [div, (FOCAL/1152,0,FOCAL/648),(CX/1152,0,1-CY/648)],
                  -1080,530,'Lens shift')
    axes = n('SeparateXYZ',-880,520)
    put(axes,0,uv)
    to_xy = n('CombineXYZ',-710,510)
    put(to_xy,0,axes.outputs[0])
    put(to_xy,1,axes.outputs[2])
    path = n('LightPath', -1250, 30)
    window = n('TexCoord', -1040, 100)
    mapped = g.mix_color(path.outputs['Is Camera Ray'], to_xy.outputs[0],
                         window.outputs['Window'],-520,360,'Keep the plate registered')
    # Only plate 01 is used. The first capture contains narrow borders.
    ratio = min(1.0, (plate.size[0]*9/16 - 6) / plate.size[1])
    cropped = g.simple('VectorMath','MULTIPLY_ADD',[mapped,(1,ratio,1),(0,(1-ratio)*.5,0)],
                       -310,370, 'Crop capture borders')
    photo = n('TexImage', -100, 380, 'Clean frame 01', image=plate,
              extension='EXTEND', interpolation='Linear')
    put(photo,0,cropped)
    mask = n('AmbientOcclusion',-40, 10, 'Moving contact shadows', samples=3)
    put(mask,'Distance',depth)
    dark = g.simple('Math','MULTIPLY_ADD',[mask.outputs['AO'], occlusion, 1-occlusion],
                    180, 20, 'Shadow density')
    strength = g.simple('Math','MULTIPLY',[dark, 1.59], 375, 10, 'Match the brighter exposures')
    radiance = n('Emission',565,340, 'Photographic set lighting')
    put(radiance,'Color',photo.outputs['Color'])
    put(radiance,'Strength',strength)
    shader = radiance.outputs[0]
    if reflection:
        glossy = n('BsdfAnisotropic', 565, 120, 'Wet counter-reflection')
        put(glossy, 'Roughness', roughness)
        put(glossy, 'Color', (reflection, reflection, reflection, 1))
        add = n('AddShader',790, 315)
        put(add,0,shader)
        put(add,1,glossy.outputs[0])
        shader = add.outputs[0]
    g.out.location=(1000,340)
    put(g.out,'Surface',shader)
    return g.mat


def mat_grid(g, bs, color):
    """Cross-woven cloth for the optional, fully geometric set."""
    inp = g.node('TexCoord',-1350,100)
    p = inp.outputs['Object']
    bands = []
    for i, axis in enumerate(('X','Z')):
        w = g.node('TexWave',-1140,300-365*i,bands_direction=axis)
        g.put(w,'Vector',p)
        g.put(w,'Scale',55.0 if i else 38.0)
        g.put(w,'Distortion',.6)
        bands.append(w.outputs['Fac'])
    f = g.simple('Math','MULTIPLY',bands,-875,160)
    cloth = g.mix_color(f, color, (.014,.011,.009,1),-650,180)
    g.put(bs,'Base Color',cloth)


def liquid(name='01  /  Reservoir · ruby absorption', spray=False, *, absorption=92.,
           scatter=.0, smooth=.098, tint=(.93, .38, .335), transmission=.991):
    g = Graph(name, (.19,.003,.008))
    n, put = g.node, g.put
    surface = n('BsdfPrincipled',-400, 610, 'Wet surface  •  air to liquid')
    put(surface, 'Base Color', (*tint,1) if not spray else (.74,.065,.049,1))
    put(surface, 'Transmission Weight', transmission if not spray else .956)
    put(surface, 'Roughness', smooth if not spray else .105)
    put(surface, 'IOR', 1.346)
    put(g.out, 'Surface', surface.outputs[0])
    if not spray:
        # Cycles applies sigma_a = density * (1 - RGB). Thin red rims pass
        # light, while deep folds grow optically dense with each centimetre.
        volume = n('VolumeAbsorption',-685,-315, 'Beer–Lambert  •  inverse metres')
        put(volume,'Color',(.861,.057,.026,1))
        put(volume,'Density',absorption)
        medium = volume.outputs[0]
        if scatter > 0:
            colour = n('VolumeScatter',-685,-520, 'Forward scatter')
            put(colour,'Color',(.84,.024,.01,1))
            put(colour,'Density',scatter)
            put(colour,'Anisotropy',.56)
            add = n('AddShader',-380,-380)
            put(add,0,medium)
            put(add,1,colour.outputs[0])
            medium = add.outputs[0]
        put(g.out, 'Volume', medium)
    return g.mat


def emission(name, color, power, softness=0.):
    g = Graph(name)
    n, put = g.node, g.put
    em = n('Emission',-465,215)
    put(em,'Color',(*color,1))
    put(em,'Strength',power)
    shader = em.outputs[0]
    if softness:
        p = n('TexCoord',-1410,0)
        d = g.simple('VectorMath','SUBTRACT',[p.outputs['Generated'],(.5,.5,.5)],-1210,20)
        sq = n('VectorMath', -1010, 15, operation='DOT_PRODUCT')
        put(sq,0,d)
        put(sq,1,d)
        f = n('MapRange', -780, 0, interpolation_type='SMOOTHERSTEP')
        put(f,'Value',sq.outputs['Value'])
        put(f,'From Min',.25*(1-softness))
        put(f,'From Max',.25)
        tr = n('BsdfTransparent',-440,-125)
        mix = n('MixShader',-200,50)
        put(mix,0,f.outputs[0])
        put(mix,1,shader)
        put(mix,2,tr.outputs[0])
        shader=mix.outputs[0]
    put(g.out,'Surface',shader)
    return g.mat


class WallFilm:
    """Shader input shared by the vertical surfaces of the practical set."""
    def __init__(self, folder):
        import json
        from wet import Atlas
        folder = Path(folder).resolve()
        config = json.loads((folder/'contact.json').read_text())
        self.atlas = Atlas(config['ppm'])
        self.duration = config['frames']
        self.img = bpy.data.images.load(str(folder/'0001.png'),check_existing=True)
        self.img.name = 'Impacts  /  retained dye and moving film'
        self.img.source = 'SEQUENCE'
        self.img.colorspace_settings.name = 'Non-Color'

    def apply(self, material):
        from stage import LEAD
        g = Graph.__new__(Graph)
        g.mat = material
        g.tree = tree = material.node_tree
        n, put = g.node, g.put
        uv = n('UVMap',-1060,-460,'Panel coordinates',uv_map='Impact')
        img = n('TexImage',-840,-450,'Adhesion and run-off',
                image=self.img, extension='CLIP', interpolation='Linear')
        img.image_user.frame_start=LEAD
        img.image_user.frame_duration=self.duration
        img.image_user.frame_offset=0
        img.image_user.use_auto_refresh = True
        put(img, 0, uv.outputs[0])
        w = img.outputs['Color']
        # Optical coverage attenuates green and blue most strongly.
        tr = g.simple('Math','MULTIPLY_ADD',[w,-.863,1.0],-450,-338)
        tg = g.simple('Math','SUBTRACT',[1.,w],-450,-552)
        red = g.simple('Math','POWER',[tr,1.69],-247,-310)
        green = g.simple('Math','POWER',[tg,5.6],-247,-537)
        channels = n('CombineXYZ',-40,-369,'Pigment transmission')
        for i,val in enumerate((red,green,green)):
            put(channels,i,val)
        emit = next((v for v in tree.nodes if v.type=='EMISSION'),None)
        if emit:
            base = emit.inputs['Color'].links[0].from_socket
            dest = emit.inputs['Color']
        else:
            bs = next(v for v in tree.nodes if v.type=='BSDF_PRINCIPLED')
            dest = bs.inputs['Base Color']
            base = dest.links[0].from_socket if dest.links else tuple(dest.default_value)
        shaded = g.mix_color(1.0,base,channels.outputs[0],205,-310,'Stained substrate','MULTIPLY')
        dyed = g.mix_color(w,shaded,(.009,.0003,.0002,1),415,-301,'Diffuse red return','ADD')
        tree.links.new(dyed,dest)
        finish = n('Bump',-425,-850,'Raised liquid edge')
        put(finish,'Strength',.22)
        put(finish,'Distance',.0026)
        put(finish,'Height',w)
        if emit:
            level = g.simple('Math','MULTIPLY',[w,.032],-190,-680)
            gloss = n('BsdfAnisotropic',243,-746,'Wet coat')
            put(gloss,'Color',level)
            put(gloss,'Normal',finish.outputs['Normal'])
            put(gloss,'Roughness',.18)
            output = next(v for v in tree.nodes if v.type=='OUTPUT_MATERIAL')
            added = n('AddShader',1030,0)
            put(added,0,output.inputs['Surface'].links[0].from_socket)
            put(added,1,gloss.outputs[0])
            output.location=(1250,0)
            put(output,'Surface',added.outputs[0])
        else:
            put(bs,'Coat Weight',w)
            put(bs,'Coat Roughness',.175)
            put(bs,'Coat Normal',finish.outputs['Normal'])
