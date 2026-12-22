"""Build editor prefabs from the submesh order exported by the model generators."""
import json
import math
import re
import subprocess
import sys
import xml.etree.ElementTree as ET
from mesh import ASSETS, ROOT

materials = ASSETS / 'Materials/Harbour'
prefabs = ASSETS / 'Prefabs/Harbour'


def save(xml, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    ET.indent(xml, space='    ')
    ET.ElementTree(xml).write(path, encoding='utf-8', xml_declaration=True)


def meta(folder):
    subprocess.run([sys.executable, '-X', 'utf8', ROOT/'.cli/urhox-project-tools.pyz', 'meta',
                    '--project', ROOT, '--path', folder, '--quiet'], check=True)


def ref(path):
    return 'uuid://' + json.loads(path.with_name(path.name+'.meta').read_text('utf-8'))['uuid']


def material(name, shader, textures=None, **values):
    mat = ET.Element('material')
    ET.SubElement(mat, 'surfaceshader', name=f'Shaders/BLGL/{shader}.shader')
    for key, image in (textures or {}).items():
        ET.SubElement(mat, 'surfacetexture', name=key, texture=f'Surface/{image}.png', type='Texture2D')
    for key, value in values.items():
        ET.SubElement(mat, 'parameter', name=key, value=' '.join(map(str, value)))
    save(mat, materials/f'{name}.xml')


def prefab(name, slots, screen=False):
    sky = name == 'Sky'
    model = 'Models/Box.mdl' if sky or screen else ref(ASSETS/f'Models/{name}.mdl')
    links = [ref(materials/f'{key}.xml') for key in slots]
    node = ET.Element('node', id='2')
    ET.SubElement(node, 'attribute', name='Name', value=name)
    comp = ET.SubElement(node, 'component', type='Skybox' if sky else 'StaticModel', id='3')
    ET.SubElement(comp, 'attribute', name='Model', value='Model;'+model)
    ET.SubElement(comp, 'attribute', name='Material', value='Material;'+';'.join(links))
    if not sky and not screen and name not in ('Spume','Medusa'):
        ET.SubElement(comp, 'attribute', name='Cast Shadows', value='true')
    if name in ('Gantry','CityLine','Halo'):
        lights_and_mist(node, name)
    save(node, prefabs/f'{name}.xml')


def lights_and_mist(node, name):
    # On the tilted ring, place the lamp rooms and sea fog in the same
    # horizontal frame as the concrete bearings in shipyard.wheel.
    def child(label, x, y, z):
        obj=ET.SubElement(node,'node',id=str(4+len(node.findall('node'))*2))
        ET.SubElement(obj,'attribute',name='Name',value=label)
        if name=='Halo':
            a=math.radians(9)
            x,y=math.cos(a)*x-math.sin(a)*(y-68),math.sin(a)*x+math.cos(a)*(y-68)
            ET.SubElement(obj,'attribute',name='Rotation',value=f'{math.cos(a/2):.8f} 0 0 {math.sin(a/2):.8f}')
        ET.SubElement(obj,'attribute',name='Position',value=f'{x:.4f} {y:.4f} {z:.4f}')
        return obj

    def lamp(x,y,z,r,power):
        obj=child('WorkLight',x,y,z)
        light=ET.SubElement(obj,'component',type='Light',id=str(int(obj.get('id'))+1))
        for key,value in [('Color','1 0.466 0.194 1'),('Range',r),('Brightness Multiplier',power),
                          ('Specular Intensity',.23),('Volumetric Fog Intensity',.38)]:
            ET.SubElement(light,'attribute',name=key,value=str(value))

    def mist(x,y,z,extent,density):
        obj=child('SaltAir',x,y,z)
        ET.SubElement(obj,'attribute',name='Scale',value=extent)
        fog=ET.SubElement(obj,'component',type='LocalFogVolume',id=str(int(obj.get('id'))+1))
        for key,value in [('Albedo','0.74 0.87 1 1'),('Radial Extinction',density),('Radial Falloff',1.38),('Phase G',.52)]:
            ET.SubElement(fog,'attribute',name=key,value=str(value))

    if name=='Gantry':
        for f in (-1,1):lamp(2.31*f,13.54,4.61*f,8,26)
    elif name=='CityLine':
        for f in (-1,1):
            for x in (-19.36,-4.84,14.52):lamp(x,30.28,f*6.91,11,76)
        lamp(6.2,36.85,-11.52,9,39)
        lamp(6.2,26.73,-10.41,6,13)
        mist(-4,28,0,'35 12 16',.013)
        mist(49,2,0,'53 11 27',.009)
    elif name=='Halo':
        for f in (-1,1):
            for k in (-1,1):lamp(f*101+6*k,9.91,-14.36,13,47)
            mist(f*101,3,-3,'49 14 46',.0095)


def atmosphere():
    for name in ('Veil', 'Shafts', 'Spume', 'Medusa'):
        screen=name in ('Veil', 'Shafts')
        textures={'drift_field':'Coralline'} if screen else {}
        if name=='Shafts':textures['flux_map']='Flux'
        material(name, 'Snow' if name=='Spume' else name, textures)
        meta(materials/f'{name}.xml')
        prefab(name, [name], screen=screen)
        meta(prefabs/f'{name}.xml')


def rigging():
    material('Sky', 'Sky', {'layer_map':'Stratus'}, exposure=[1.08])
    for name, rgb, finish in [
        ('rescue', (1,.105,.012), (.31,.18,0)), ('ceramic', (.05,.08,.093), (.29,.68,0)),
        ('enamel', (.87,.84,.65), (.31,.19,0)), ('canary', (1,.48,.012), (.36,.18,0)),
        ('titanium', (.47,.56,.55), (.23,.88,0)), ('brass', (.74,.28,.032), (.29,.84,0)),
        ('carbon', (.005,.011,.016), (.51,.09,2))]:
        material(name, 'Marine', {'alloy_map':'Alloy','beads':'Condensate'}, pigment=rgb, finish=finish)
    material('visor', 'Visor', {'cloud_reflection':'Stratus','beads':'Condensate'})
    for name, rgb in [('red',(7.9,.16,.028)), ('aqua',(.06,2.9,3.32)),
                      ('amber',(8,2.09,.055)), ('warm',(2.88,1.34,.38))]:
        material(name, 'Signal', radiance=rgb)
    material('transfers', 'Transfer', {'paint':'Transfers'})
    material('pennant', 'Burgee', {'paint':'Transfers'})


def port():
    material('breakstone', 'Breakstone', {'aggregate':'Nacre','sediment':'Coralline','fouling':'Encrust'})
    material('swash', 'Swash', {'bed':'Scarp','sediment':'Coralline','fouling':'Encrust','sheet':'Platework'})
    material('glaze', 'Salt', pigment=(.009,.042,.058), finish=(.29,.49,1))
    for name, rgb in [('undergrowth',(.057,.118,.062)),('needles',(.13,.243,.076)),('tips',(.32,.414,.105))]:
        material(name, 'Canopy', {'sprig':'Sprig'}, leaf=rgb)
    for name, rgb, finish in [
        ('iron',(.055,.091,.101),(.49,.57)), ('rust',(.257,.057,.024),(.71,.19)),
        ('tar',(.012,.019,.025),(.56,.24)), ('ash',(.225,.261,.244),(.58,.36)),
        ('bone',(.542,.511,.396),(.49,.21)), ('moss',(.034,.149,.142),(.55,.29)),
        ('ochre',(.572,.25,.041),(.45,.19)), ('flare',(.61,.093,.028),(.43,.18)),
        ('nickel',(.24,.336,.36),(.34,.72))]:
        material(name, 'Salt', {'sheet':'Platework','fouling':'Encrust'}, pigment=rgb, finish=(*finish,-1))
    for name, rgb in [('portlight',(2.83,.99,.23)), ('glass',(.079,.219,.294))]:
        material(name, 'Watch', {'quarters':'Quarters'}, lamp=rgb)
    material('station', 'Station', {'enamel':'Station'})
    material('airpost', 'AirPost', {'silk':'AirPost'})
    material('cyan', 'Beacon')
    # Retain the prefab slot names. Raw flax picks up its warmth from the sun.
    for name, fabric, ink, plate in [
        ('vermilion',(.61,.391,.249),(.798,.663,.486),'Petrel'),
        ('saffron',(.638,.431,.274),(.874,.751,.569),'Daybreak'),
        ('teal',(.013,.209,.228),(.969,.66,.259),'Petrel'),
        ('linen',(.82,.657,.419),(.358,.212,.124),'Daybreak')]:
        material(name, 'Canvass', {'woodcut':plate}, canvas=fabric, dye=ink)


if __name__ == '__main__':
    # Platework.xml has its own anisotropic profile for grazing views along the hull.
    for image in ('Petrel','Daybreak','Condensate','Transfers','Quarters','Station','AirPost','Sprig'):
        base=ASSETS/f'Surface/{image}'
        settings=ET.parse(ASSETS/'Surface/Alloy.xml').getroot()
        colour=image in ('Transfers','AirPost')
        ET.SubElement(settings,'srgb',enable='true' if colour else 'false')
        ET.SubElement(settings,'mipmap',enable='true')
        if colour:
            ET.SubElement(settings,'filter',mode='anisotropic',anisotropy='8')
        save(settings,base.with_suffix('.xml'))
        for ext in ('.xml','.png'):
            if not base.with_suffix(ext+'.meta').exists():meta(base.with_suffix(ext))
    rigging()
    port()
    atmosphere()
    meta(materials)
    prefab('Sky', ['Sky'])
    prefab('Kestrel', re.findall(r'"(\w+)"', (ROOT/'scripts/kestrel.lua').read_text()))
    for module, names in [
        ('breakwater', ('Haven0','Haven1','Gantry','CityLine')),
        ('catalog', ('Relay','Halo','Rail','Spire4','Spire5','Spire6')),
        ('atoll', ('Aerostat',))
    ]:
        catalog = (ROOT/f'scripts/{module}.lua').read_text(encoding='utf8')
        for name in names:
            row = re.search(rf'\b{name}=\{{([^}}]+)\}}', catalog)
            prefab(name, re.findall(r"'(\w+)'", row[1]))
    meta(prefabs)
