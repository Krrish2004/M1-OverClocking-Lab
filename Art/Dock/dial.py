from math import *
from pathlib import Path
import subprocess
lines=[]
def v(a):return '('+','.join('%.6f'%n for n in a)+')'
def part(name,g,mat,p=(0,0,0),angle=0):
 c,m,r={'ivory':('.94,.95,.965',.24,.27),'edge':('.45,.50,.57',.87,.24),'blue':('.006,.4,.96',.48,.21),'carbon':('.075,.095,.13',.55,.29),'light':('.48,.84,1',.26,.24)}[mat]
 lines.append(f'{name}_{len(lines)} = {g} | rot(0,0,{angle}) | move{v(p)} | mat("{mat}",color=({c}),metallic={m},roughness={r})')
def plate(name,w,d,h,z,r,b,mat):
 part(name,f'box{v((w,d,h))} | bevel(vertical,{r},segs=10) | bevel(top_rim,{b},segs=4) | bevel(bottom_rim,{b},segs=4) | smooth(angle=65)',mat,(0,0,z))
def disk(name,r,h,z,m):
 part(name,f'cyl({r},{h},segs=112) | bevel(top_rim,{min(.045,h*.4)},segs=4) | smooth(angle=50)',m,(0,0,z))
def ring(r,t,z,m):
 part('rim',f'torus({r},{t},segs=128,rings=16) | smooth(angle=60)',m,(0,0,z))
plate('back',4.45,4.45,.38,-.57,.51,.11,'carbon')
plate('frame',4.61,4.61,.16,-.354,.54,.05,'edge')
plate('seam',4.49,4.49,.27,-.17,.54,.067,'blue')
plate('lid',4.55,4.55,.34,.12,.53,.1,'ivory')
for a in range(0,360,90):
 for k in range(-2,3):
  p=(k*.62,2.43)
  x,y=cos(radians(a)),sin(radians(a))
  part('pin','box(.376,.74,.25) | bevel(all,.052,segs=4) | smooth(angle=60)','edge',(x*p[0]-y*p[1],y*p[0]+x*p[1],-.42),a)
for x in [-1.82,1.82]:
 for y in [-1.82,1.82]:
  part('socket','cyl(.132,.03,segs=32)','carbon',(x,y,.3))
  part('screw','cyl(.107,.055,segs=32) | bevel(top_rim,.02,segs=3)','edge',(x,y,.317))
  part('slot','box(.12,.029,.01)','carbon',(x,y,.346),45)
disk('housing',2.035,.135,.347,'carbon')
ring(1.95,.088,.416,'edge')
ring(1.835,.05,.433,'blue')
disk('face',1.80,.098,.43,'carbon')
for j in range(17):
 a=radians(213-246*j/16)
 major=j%2==0
 r=1.48 if major else 1.54
 part('scale',('box(.145,.37,.085)' if major else 'box(.088,.19,.066)')+' | bevel(all,.019,segs=3)', 'light' if j>=12 else 'ivory',(r*cos(a),r*sin(a),.515),degrees(a)-90)
pts=[(1.17*cos(radians(t)),1.17*sin(radians(t)),.513) for t in range(213,-34,-3)]
part('arc','tube(['+','.join(map(v,pts))+'],r=.071,segs=12) | smooth(angle=65)','blue')
part('hand','extrude2d([(-.22,-.42),(-.235,.05),(-.042,1.42),(0,1.51),(.042,1.42),(.235,.05),(.22,-.42)],.61,.756) | bevel(all,.024,segs=3)','blue')
disk('post',.315,.24,.621,'carbon')
disk('cap',.265,.105,.79,'ivory')
disk('lamp',.168,.068,.855,'blue')
for outline in [[(-.53,-1.58),(-.53,-1.04),(-.39,-1.04),(-.245,-1.36),(-.1,-1.04),(.04,-1.04),(.04,-1.58),(-.077,-1.58),(-.077,-1.25),(-.2,-1.52),(-.29,-1.52),(-.41,-1.25),(-.41,-1.58)],[(.16,-1.14),(.32,-1.04),(.44,-1.04),(.44,-1.58),(.305,-1.58),(.305,-1.18),(.16,-1.267)]]:
 part('label','extrude2d(['+','.join(map(v,[(x*1.45+.05,(y+1.31)*1.37-1.14) for x,y in outline]))+'],.48,.57) | bevel(all,.016,segs=3)','ivory')
Path('machine.sculta').write_text('\n'.join(lines)+'\n')
subprocess.run(['sculta','eval','--strict','--critique','--scene','--out','machine.glb','--render','quad.png','--view','quad','--size','720','machine.sculta'],check=True,stdout=open('model.log','w'))
