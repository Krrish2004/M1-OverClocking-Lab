from pathlib import Path
import base64,subprocess
from playwright.sync_api import sync_playwright
subprocess.run(['node_modules/.bin/esbuild','studio.js','--bundle','--loader:.glb=binary','--minify','--outfile=scene.js'],check=True)
Path('studio.html').write_text('<!doctype html><meta charset="utf-8"><style>body{margin:0;overflow:hidden;background:transparent}</style><body><script>'+Path('scene.js').read_text().replace('</script','<\\/script')+'</script>')
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',args=['--enable-unsafe-swiftshader'])
 page=b.new_page()
 page.on('pageerror',lambda e: print(e))
 page.on('console',lambda e: print(e.text[:250]))
 page.add_init_script('window.bake=true')
 page.goto(Path('studio.html').absolute().as_uri())
 page.wait_for_function('window.ready || window.problem',timeout=20000)
 print(page.evaluate('window.problem'))
 for name,cmd in [('Hero','shot(false)'),('Icon','shot(true)')]:
  Path(name+'.png').write_bytes(base64.b64decode(page.evaluate(cmd).split(',')[1]))
 b.close()
