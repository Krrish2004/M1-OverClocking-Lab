import * as T from 'three'
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
import {RoomEnvironment} from 'three/examples/jsm/environments/RoomEnvironment.js'
import {mergeGeometries} from 'three/examples/jsm/utils/BufferGeometryUtils.js'
import chip from './machine.glb'
async function build(){
 const size=window.bake?1200:Math.min(800,Math.round(innerWidth*devicePixelRatio))
 const s=new T.Scene(),cam=new T.OrthographicCamera(-3.42,3.42,3.42,-3.42,.1,80)
 cam.position.z=18
 const r=new T.WebGLRenderer({alpha:true,antialias:true,preserveDrawingBuffer:!!window.bake})
 r.setSize(size,size,false)
 r.domElement.style='width:100%;height:100%;display:block;touch-action:none;cursor:grab'
 document.body.append(r.domElement)
 const pm=new T.PMREMGenerator(r), room=new RoomEnvironment()
 s.environment=pm.fromScene(room,.025).texture
 s.environmentIntensity=.67
 room.dispose();pm.dispose()
 const g=(await new GLTFLoader().parseAsync(chip.buffer,'')).scene
 g.rotation.x=Math.PI/2;g.updateMatrixWorld(true)
 const group=new T.Group(),bins={}
 let hand
 g.traverse(o=>{
   if(!o.isMesh)return
   const geo=o.geometry.clone().applyMatrix4(o.matrixWorld)
   const k=o.material.name
   if(o.name.startsWith('hand')){ hand=new T.Mesh(geo,o.material);group.add(hand);return }
   const b=bins[k]??={mat:o.material,geos:[]};b.geos.push(geo)
 })
 for(const [k,{mat,geos}] of Object.entries(bins)){
  if(k=='ivory'){mat.color.setHex(0xd4dae3);mat.metalness=.18}
  if(k=='carbon'){mat.color.setHex(0x0a1120);mat.roughness=.33}
  if(k=='blue'){mat.color.setHex(0x0085ff);mat.metalness=.42;mat.emissive.setHex(0x002ba2)}
  if(k=='edge'){mat.color.setHex(0xaab5c5);mat.roughness=.24}
  group.add(new T.Mesh(mergeGeometries(geos),mat))
 }
 s.add(group)
 for(const [x,y,z,i,col] of [[-3,5,5,1.24,0xfffcf8],[5,1,2,.48,0xdcecff],[0,-2,-1,.55,0xcedcff]]){
  const l=new T.DirectionalLight(col,i);l.position.set(x,y,z);s.add(l)
 }
 r.shadowMap.enabled=true
 r.shadowMap.type=T.PCFShadowMap
 const key=s.children.find(o=>o.isDirectionalLight)
 key.castShadow=true;key.shadow.mapSize.set(1024,1024)
 Object.assign(key.shadow.camera,{near:.1,far:18,left:-3.5,right:3.5,top:3.5,bottom:-3.5})
 key.shadow.normalBias=.012;key.shadow.bias=-.0002;key.shadow.radius=3
 group.children.forEach(o=>o.castShadow=o.receiveShadow=true)
 group.rotation.set(-.59,.33,-.21,'YXZ')
 function render(){r.render(s,cam)}
 window.setSpeed=x=>{
   const a=(130-260*Math.min(1,Math.max(0,x)))*Math.PI/180
   if(hand&&Math.abs(hand.rotation.z-a)>.007){hand.rotation.z=a;render()}
 }
 window.shot=(icon)=>{
   group.rotation.set(...(icon?[-.45,.295,-.225]:[-.59,.33,-.21]),'YXZ')
   cam.zoom=icon?.976:1.02;cam.updateProjectionMatrix()
   window.setSpeed(.695);render()
   if(!icon)return r.domElement.toDataURL()
   const canvas=document.createElement('canvas');canvas.width=canvas.height=1024
   const ctx=canvas.getContext('2d')
   const fill=(inset,radius,colors)=>{
    const grad=ctx.createLinearGradient(0,inset,0,1024-inset)
    colors.forEach((c,i)=>grad.addColorStop(i/(colors.length-1),c))
    ctx.fillStyle=grad;ctx.beginPath();ctx.roundRect(inset,inset,1024-inset*2,1024-inset*2,radius);ctx.fill()
   }
   ctx.shadowColor='#0005';ctx.shadowBlur=28;ctx.shadowOffsetY=18
   fill(91,195,['#aab3bf','#1f2530','#090a0d']);ctx.shadowColor='transparent'
   fill(97,189,['#9ed8ff','#2767a4','#08234c','#3a73a9'])
   fill(106,181,['#247ae5','#043fa7','#041e57'])
   ctx.shadowColor='#000f';ctx.shadowBlur=25;ctx.shadowOffsetY=25
   ctx.drawImage(r.domElement,43,23,946,946)
   return canvas.toDataURL()
 }
 const el=r.domElement
 el.onpointerdown=e=>{el.setPointerCapture(e.pointerId);el.style.cursor='grabbing'}
 el.onpointermove=e=>{if(el.hasPointerCapture(e.pointerId)){group.rotation.y+=e.movementX*.014;group.rotation.x=Math.min(1.45,Math.max(-1.45,group.rotation.x+e.movementY*.014));render()}}
 el.onpointerup=()=>{el.style.cursor='grab'}
 el.ondblclick=()=>{group.rotation.set(-.59,.33,-.21,'YXZ');render()}
 window.setSpeed(.695);render();window.ready=true
}
build().catch(e=>{window.problem=String(e);console.error(e)})
