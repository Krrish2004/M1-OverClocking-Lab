import * as T from 'three'
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
import letters from './letters.glb'

async function main(){
 const loader=new GLTFLoader(),scene=new T.Scene(),asset='letters'
 const fonts=await Promise.all([letters].map(f=>loader.parseAsync(f.buffer,'')))
 let x=0
 for(const ch of 'M1 OverClocking Lab.'){
  if(ch==' '){x+=25;continue}
  const code=ch.charCodeAt(0)
  const char=new T.Group()
  fonts[0].scene.traverse(o=>{
   if(!o.isMesh||Number(o.name.slice(1).split('_')[0])!=code)return
   const obj=o.clone()
   obj.rotation.x=Math.PI/2;obj.position.set(0,0,0)
   obj.material=new T.ShaderMaterial({
 uniforms:{version:{value:asset==='captions' && code<58},caption:{value:asset==='captions'},blue:{value:code===46 && asset==='letters'}},
 vertexShader:`
 varying vec3 n;
 varying vec3 pt;
 void main(){
  pt=vec3(position.x,-position.z,position.y);
  n=normalMatrix*normal;
  vec4 pos=modelViewMatrix*vec4(position,1.);
  pos.xy+=vec2(.36,-.53)*(9.-pt.z);
  gl_Position=projectionMatrix*pos;
 }`,
 fragmentShader:`
 uniform bool blue,caption,version;
 varying vec3 n;
 varying vec3 pt;
 void main(){
  vec3 N=normalize(n);
  float light=dot(N,normalize(vec3(-.6,.85,.4)));
  float grad=smoothstep(-10.,84.,pt.y-.18*pt.x);
  vec3 face=mix(vec3(.027,.035,.048),vec3(.17,.19,.215),grad);
  float edge=.43+.21*light+.10*cos(pt.z*.55);
  vec3 color=mix(vec3(edge*.91,edge,.045+edge),face,smoothstep(.78,.999,N.z));
  color+=vec3(.42)*pow(max(0.,light),7.);
  if(blue)color=vec3(.0,.28,.69)+color*vec3(.25,.85,1.15);
  if(caption){
    vec3 enamel=mix(vec3(.0,.31,.75),vec3(.04,.58,1.),grad);
    color=mix(vec3(.01,.16,.40),enamel,smoothstep(.6,.99,N.z));
    color+=vec3(.27)*pow(max(0.,light),7.);
  }
  if(version){
    float reflection=exp(-pow(abs(grad-.68)*8.,2.));
    vec3 cobalt=mix(vec3(.0,.26,.74),vec3(.08,.64,1.),grad);
    color=mix(vec3(.01,.17,.46),cobalt+vec3(.37,.27,.09)*reflection,smoothstep(.58,.99,N.z));
    color+=.36*pow(max(0.,light),6.);
  }
  gl_FragColor=vec4(color,1.);
 }`
 })
   char.add(obj)
  })
  const bounds=new T.Box3().setFromObject(char)
  char.position.x=x-bounds.min.x
  x+=bounds.max.x-bounds.min.x+5
  scene.add(char)
 }
 const r=new T.WebGLRenderer({alpha:true,antialias:true,preserveDrawingBuffer:true})
 const cam=new T.OrthographicCamera(-12,x+12,86,-34,.1,1000)
 cam.position.z=500
 r.setSize(Math.round(x+24)*3,360)
 r.render(scene,cam)
 window.data=r.domElement.toDataURL()
}
main()
