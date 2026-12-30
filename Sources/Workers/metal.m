#import <Foundation/Foundation.h>
#import <Metal/Metal.h>
#include <unistd.h>
int main(){@autoreleasepool{
alarm(65);
id<MTLDevice> d=MTLCreateSystemDefaultDevice();
NSError *err=nil;
NSString *src=@"#include <metal_stdlib>\nusing namespace metal;\nkernel void heat(device float4 *o [[buffer(0)]],uint i [[thread_position_in_grid]]){float4 a=float4(float(i)*0.000001f,0.2f,0.3f,0.4f);float4 b=a.wxyz; for(int j=0;j<1024;j++){a=fma(a,b,0.013f); b=fma(b,0.9999f,a*0.0001f);}o[i]=a+b;}";
id<MTLLibrary> lib=[d newLibraryWithSource:src options:nil error:&err];
if(!lib){NSLog(@"%@",err);return 1;}
id<MTLComputePipelineState> p=[d newComputePipelineStateWithFunction:[lib newFunctionWithName:@"heat"] error:&err];
if(!p){NSLog(@"%@",err);return 1;}
id<MTLCommandQueue> q=[d newCommandQueue];
id<MTLBuffer> buf=[d newBufferWithLength:262144*16 options:MTLResourceStorageModePrivate];
while(getppid()!=1){@autoreleasepool{
id<MTLCommandBuffer> c=[q commandBuffer];
id<MTLComputeCommandEncoder> e=[c computeCommandEncoder];
[e setComputePipelineState:p];[e setBuffer:buf offset:0 atIndex:0];
[e dispatchThreadgroups:MTLSizeMake(1024,1,1) threadsPerThreadgroup:MTLSizeMake(256,1,1)];
[e endEncoding];[c commit];[c waitUntilCompleted];
if(c.status!=MTLCommandBufferStatusCompleted)return 2;
}}
}}
