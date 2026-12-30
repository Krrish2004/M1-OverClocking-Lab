#import <Foundation/Foundation.h>
extern void *IOHIDEventSystemClientCreate(CFAllocatorRef);
extern int IOHIDEventSystemClientSetMatching(void*,CFDictionaryRef);
extern NSArray *IOHIDEventSystemClientCopyServices(void*);
extern NSString *IOHIDServiceClientCopyProperty(id,NSString*);
extern void *IOHIDServiceClientCopyEvent(id,int,int,int);
extern double IOHIDEventGetFloatValue(void*,int);
#import <Foundation/Foundation.h>
#import <unistd.h>
extern NSDictionary *IOReportCopyChannelsInGroup(NSString*,NSString*,long,long,long);
extern void *IOReportCreateSubscription(void*,NSDictionary*,NSDictionary**,long,id);
extern NSDictionary *IOReportCreateSamples(void*,NSDictionary*,id);
extern NSDictionary *IOReportCreateSamplesDelta(NSDictionary*,NSDictionary*,id);
extern NSString *IOReportChannelGetChannelName(id);
extern int IOReportStateGetCount(id);
extern NSString *IOReportStateGetNameForIndex(id,int);
extern long IOReportStateGetResidency(id,int);
double sample(NSString *group,NSString *sub,int idx){
 static void *s[3];static NSDictionary *ch[3],*old[3];
 if(!s[idx]){
 ch[idx]=IOReportCopyChannelsInGroup(group,sub,0,0,0);
 if(!ch[idx])return -1;
 NSDictionary *out=nil;
 s[idx]=IOReportCreateSubscription(NULL,ch[idx],&out,0,nil);
 if(!s[idx])return -1;
 }
 NSDictionary *n=IOReportCreateSamples(s[idx],ch[idx],nil);
 if(!n)return -1;
 NSDictionary *d=old[idx]?IOReportCreateSamplesDelta(old[idx],n,nil):nil;
 [old[idx] release];old[idx]=n;
 double total=0,weighted=0;
 for(id a in d[@"IOReportChannels"]){
 NSString *name=IOReportChannelGetChannelName(a);
 if(![name hasPrefix:(idx==0?@"PCPU":idx==1?@"GPU":@"ECPU")])continue;
 static int mhz[3][15]={{600,828,1056,1284,1500,1728,1956,2184,2388,2592,2772,2988,3096,3144,3204},{396,528,720,924,1128,1278},{600,972,1332,1704,2064}};
 for(int i=0;i<IOReportStateGetCount(a);i++){
 NSString *state=IOReportStateGetNameForIndex(a,i);
 long ticks=IOReportStateGetResidency(a,i);
 if(!i || ticks<=0)continue;
 if(i>15 || !mhz[idx][i-1] || ![state hasPrefix:(idx==1?@"P":@"V")]){[d release];return -1;}
 weighted+=mhz[idx][i-1]*(double)ticks; total+=ticks;
 }

 }
 [d release];return total?weighted/total:0;
}

void readSensors(double *v){@autoreleasepool{
 static void *client;
 static NSArray *services;
 if(!client){
 client=IOHIDEventSystemClientCreate(NULL);
 if(!client)return;
 IOHIDEventSystemClientSetMatching(client,(CFDictionaryRef)@{@"PrimaryUsagePage":@0xff00,@"PrimaryUsage":@5});
 services=IOHIDEventSystemClientCopyServices(client);
 }
 v[0]=sample(@"CPU Stats",@"CPU Core Performance States",0);
 v[1]=sample(@"GPU Stats",@"GPU Performance States",1);
 v[2]=sample(@"CPU Stats",@"CPU Core Performance States",2);
 v[3]=v[4]=v[5]=0;
 for(id service in services){
 NSString *p=IOHIDServiceClientCopyProperty(service,@"Product");
 int pos=([p hasPrefix:@"pACC"]||[p hasPrefix:@"eACC"])?3:[p hasPrefix:@"GPU MTR"]?4:[p hasPrefix:@"gas gauge"]?5:-1;
 [p release];
 if(pos<0)continue;
 void *event=IOHIDServiceClientCopyEvent(service,15,0,0);
 if(!event)continue;
 double value=IOHIDEventGetFloatValue(event,15<<16);
 CFRelease(event);
 if(isfinite(value)&&value>v[pos])v[pos]=value;
 }
}}
