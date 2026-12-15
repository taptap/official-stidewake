"""Build editor prefabs from the submesh order exported by the model generators."""
import json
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
    save(node, prefabs/f'{name}.xml')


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
    for name, rgb, finish in [
        ('iron',(.029,.05,.064),(.49,.57)), ('rust',(.314,.033,.005),(.71,.19)),
        ('tar',(.005,.012,.016),(.56,.24)), ('ash',(.168,.24,.24),(.58,.36)),
        ('bone',(.672,.632,.476),(.49,.21)), ('moss',(.008,.203,.194),(.55,.29)),
        ('ochre',(1,.325,.004),(.45,.19)), ('flare',(1,.069,.003),(.36,.18)),
        ('nickel',(.24,.336,.36),(.34,.72))]:
        material(name, 'Salt', pigment=rgb, finish=(*finish,0))
    for name, rgb in [('portlight',(2.83,.99,.23)), ('glass',(.079,.219,.294))]:
        material(name, 'Watch', {'quarters':'Quarters'}, lamp=rgb)
    material('station', 'Station', {'enamel':'Station'})
    material('airpost', 'AirPost', {'silk':'AirPost'})
    material('cyan', 'Beacon')
    for name, fabric, ink, plate in [
        ('vermilion',(.74,.053,.015),(.95,.793,.451),'Petrel'),
        ('saffron',(.94,.225,.015),(1.,.93,.632),'Daybreak'),
        ('teal',(.013,.209,.228),(.969,.66,.259),'Petrel'),
        ('linen',(.82,.657,.419),(.78,.111,.029),'Daybreak')]:
        material(name, 'Canvass', {'woodcut':plate}, canvas=fabric, dye=ink)


if __name__ == '__main__':
    for image in ('Petrel','Daybreak','Condensate','Transfers','Quarters','Station','AirPost'):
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
    for module,name in [('breakwater','Haven0'),('breakwater','Haven1'),('atoll','Aerostat'),('catalog','Relay')]:
        catalog = (ROOT/f'scripts/{module}.lua').read_text(encoding='utf8')
        line = next(line for line in catalog.splitlines() if line.strip().startswith(name+'='))
        prefab(name, re.findall(r"'(\w+)'", line))
    meta(prefabs)
