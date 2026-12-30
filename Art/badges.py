from pathlib import Path
import subprocess,base64
from playwright.sync_api import sync_playwright
def draw(name, marks):
    parts=[]
    def add(shape,mat):
        style={'blue':'(.006,.40,.96)','ivory':'(.94,.95,.965)','edge':'(.45,.50,.57)','carbon':'(.075,.095,.13)'}[mat]
        parts.append(f'p{len(parts)} = {shape} | mat("{mat}",color={style},metallic=.38,roughness=.24)')
    for mat,z,w,h,r in [('carbon',-.38,5.66,.55,1.2),('edge',-.055,5.62,.24,1.2),('blue',.29,5.44,.60,1.16)]:
        add(f'box({w},{w-.6},{h}) | bevel(vertical,{r},segs=10) | bevel(top_rim,{h*.42},segs=5) | smooth(angle=65) | move(0,0,{z})',mat)
    for outline in marks:
        add(f'extrude2d({outline},.59,.91) | bevel(all,.079,segs=3) | smooth(angle=55)','ivory')
    Path(name+'.sculta').write_text('\n'.join(parts)+'\n')
    subprocess.run(['sculta','eval','--strict','--scene','--critique','--out',name+'.glb',name+'.sculta'],check=True,stdout=open(name+'.log','w'))
    src=Path('studio.js').read_text().split(' group.rotation.set(')[0].replace('machine.glb',name+'.glb').replace('window.bake?1200','window.bake?320')
    if name=='EcoBadge':
        src=src.replace('0x006fed','0x009758').replace('0x00143f','0x002010')
    if name=='CustomBadge':
        src=src.replace('0x006fed','0x7040da').replace('0x00143f','0x180036')
    Path('badge.js').write_text(src+''' group.rotation.set(-.22,.16,-.025,'YXZ')
 cam.zoom=1.11;cam.updateProjectionMatrix();r.render(s,cam)
 window.result=r.domElement.toDataURL()
}
build().catch(e=>console.error(e))''')
    subprocess.run(['node_modules/.bin/esbuild','badge.js','--bundle','--minify','--loader:.glb=binary','--outfile=badge-bundle.js'],check=True)
    page=b.new_page()
    page.evaluate('window.bake=true')
    page.add_script_tag(path='badge-bundle.js')
    page.wait_for_function("window.result",timeout=18000)
    Path(name+'.png').write_bytes(base64.b64decode(page.evaluate('result').split(',')[1]))
    page.close()
with sync_playwright() as p:
    b=p.chromium.launch(executable_path='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',args=['--enable-unsafe-swiftshader'])
    draw('ConsoleBadge',[[(-1.95,1.1),(-1.48,1.57),(.13,0),(-1.48,-1.57),(-1.95,-1.1),(-.83,0)],[(.02,-1.4),(1.92,-1.4),(1.92,-.77),(.02,-.77)]])
    draw('ThermalBadge',[[(x,-1.37),(x+.73,-1.37),(x+.73,y),(x,y)] for x,y in [(-1.65,-.07),(-.37,1.52),(.91,.69)]])
    draw('EcoBadge',[[(-1.75,-1.43),(-1.27,-.82),(-1.38,-.26),(-1.3,.26),(-1.04,.71),(-.55,1.05),(.06,1.23),(.9,1.37),(1.59,1.66),(1.63,.88),(1.51,.13),(1.28,-.47),(.91,-.9),(.43,-1.17),(-.12,-1.3),(-.75,-1.2),(.76,.68),(.56,.61),(-1.47,-1.68)]])
    draw('PowerBadge',[[(-1.36,-.24),(.03,1.78),(1.13,1.78),(.28,.36),(1.39,.36),(-.52,-1.85),(-.83,-1.85),(-.28,-.24)]])
    sliders=[]
    for x,y in [(-.72,1.15),(.67,0),(-.25,-1.15)]:
        sliders.append([(-1.83,y-.16),(x-.39,y-.16),(x-.39,y-.41),(x+.39,y-.41),(x+.39,y-.16),(1.83,y-.16),(1.83,y+.16),(x+.39,y+.16),(x+.39,y+.41),(x-.39,y+.41),(x-.39,y+.16),(-1.83,y+.16)])
    draw('CustomBadge',sliders)
    b.close()
