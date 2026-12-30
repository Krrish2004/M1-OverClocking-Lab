#include <arm_neon.h>
#include <unistd.h>
int main(){
alarm(65);
float32x4_t a[16];
for(int j=0;j<16;j++)a[j]=vdupq_n_f32(j+1);
while(getppid()!=1){
for(int i=0;i<100000;i++){
#pragma clang loop unroll(full)
for(int j=0;j<16;j++)a[j]=vfmaq_n_f32(vdupq_n_f32(0.001f),a[j],0.999999f);
}
asm volatile(""::"m"(a):"memory");
}}
