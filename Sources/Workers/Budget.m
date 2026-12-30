#import <Foundation/Foundation.h>
#import "Power.h"
#import "Sensors.h"
#include <notify.h>
#include <signal.h>
#include <unistd.h>

#define Q 16777216LL
static volatile sig_atomic_t quitFlag;
static void stopNow(int n){quitFlag=1;}
static BOOL change(int channel,int64_t *current,int64_t target){
    if(powerRead(channel)!=*current)return NO;
    if(*current==target)return YES;
    int r=powerWrite(channel,target);
    if(r){fprintf(stderr,"Driver error 0x%x\n",r);return NO;}
    *current=target;
    usleep(80000);
    return powerRead(channel)==target;
}
static BOOL restore(int channel,int64_t current,int64_t original){
    if(current==original)return YES;
    for(int i=0;i<3;i++){
        int64_t actual=powerRead(channel);
        if(actual==original)return YES;
        if(actual!=current)return NO;
        powerWrite(channel,original);
        usleep(100000);
    }
    return powerRead(channel)==original;
}
static int direction(double mhz,int target){
    if(!target || !isfinite(mhz) || mhz<100 || fabs(mhz-target)<100)return 0;
    return mhz>target?-1:1;
}
static int nextBudget(int watts,double p,int pTarget,double e,int eTarget,int ceiling){
    // Opposing requests cancel. Two votes in the same direction still step by 1 W.
    int vote=direction(p,pTarget)+direction(e,eTarget);
    return MAX(5,MIN(ceiling,watts+(vote>0)-(vote<0)));
}
static BOOL validEfficiency(int n){
    return n==0||n==600||n==972||n==1332||n==1704||n==2064;
}
int main(int argc,char **argv){@autoreleasepool{
    if(argc==2&&!strcmp(argv[1],"check")){
        return !(nextBudget(8,3204,2184,0,0,12)==7 &&
                 nextBudget(8,3204,0,2064,1332,12)==7 &&
                 nextBudget(8,0,0,972,1704,12)==9 &&
                 nextBudget(8,3204,1956,972,1704,12)==8 &&
                 nextBudget(8,1728,2772,2064,972,12)==8 &&
                 nextBudget(8,1728,2772,972,1704,12)==9 &&
                 nextBudget(8,3204,1956,2064,972,12)==7 &&
                 nextBudget(8,0,3204,-1,600,12)==8 &&
                 nextBudget(8,0,0,1280,1332,12)==8 &&
                 nextBudget(5,0,0,2064,600,12)==5 &&
                 nextBudget(8,0,0,600,2064,8)==8 &&
                 validEfficiency(2064)&&!validEfficiency(2200));
    }
    // The previous app can still launch this helper during an in-place update.
    if(argc!=7&&argc!=8)return 2;
    int eTarget=argc==8?atoi(argv[7]):0;
    if(!validEfficiency(eTarget))return 2;
    int gpu=atoi(argv[1]), watts=atoi(argv[2]), target=atoi(argv[3]);
    pid_t parent=atoi(argv[4]); int threshold=atoi(argv[5]);
    NSString *token=[NSString stringWithUTF8String:argv[6]];
    if((gpu && (gpu<2000||gpu>19740))||(watts && (watts<5||watts>12))||
       (target && (target<1500||target>3204))||parent<=1||
       threshold<70||threshold>90||![[NSUUID alloc]initWithUUIDString:token])return 2;
    int handle=-1,changed=0;
    NSString *key=[@"local.krrish.clock.stop." stringByAppendingString:token];
    if(notify_register_check(key.UTF8String,&handle)!=NOTIFY_STATUS_OK)return 3;
    notify_check(handle,&changed);
    signal(SIGTERM,stopNow);signal(SIGINT,stopNow);signal(SIGHUP,stopNow);
    int64_t g0=powerRead(0),t0=powerRead(1),g=g0,t=t0;
    BOOL adaptive=target||eTarget;
    BOOL thermal=watts||adaptive;
    if((gpu && (g0<gpu||g0>19740))||(thermal && t0!=-Q))return 4;
    int ceiling=watts?:12, budget=adaptive?MIN(8,ceiling):ceiling;
    double v[6]={};
    int result=0;
    for(uint64_t i=0;!quitFlag;i++){@autoreleasepool{
        if(notify_check(handle,&changed)!=NOTIFY_STATUS_OK||changed||kill(parent,0)!=0)break;
        if(i%4==0){
            readSensors(v);
            if(v[3]<=0||v[4]<=0||v[5]<=0||MAX(v[3],v[4])>=threshold||v[5]>=40||
               NSProcessInfo.processInfo.thermalState>=NSProcessInfoThermalStateSerious){result=5;break;}
            if(adaptive&&i&&i%12==0)budget=nextBudget(budget,v[0],target,v[2],eTarget,ceiling);
            if(thermal&&!change(1,&t,budget*Q)){result=6;break;}
            if(gpu&&!change(0,&g,gpu)){result=7;break;}
        }
        usleep(250000);
    }}
    BOOL okG=restore(0,g,g0),okT=restore(1,t,t0);
    notify_cancel(handle);
    if(!okG||!okT)return 8;
    return result;
}}
