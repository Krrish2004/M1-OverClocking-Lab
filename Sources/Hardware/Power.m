#import <Foundation/Foundation.h>
#import <IOKit/IOKitLib.h>
#import "Power.h"
static NSString *const thermal=@"`pkg-avg-therm-power-target";
static io_service_t service(int c){
    return IOServiceGetMatchingService(0,IOServiceMatching(c==1?"AppleCLPC":"AGXAccelerator"));
}
int64_t powerRead(int c){@autoreleasepool{
    io_service_t s=service(c); if(!s)return INT64_MIN;
    NSString *name=c==0?@"MaxGPUAbsolutePower":c==1?thermal:@"FilteredGPUPower";
    id n=CFBridgingRelease(IORegistryEntryCreateCFProperty(s,(__bridge CFStringRef)name,0,0));
    IOObjectRelease(s);
    return [n isKindOfClass:NSNumber.class]?[n longLongValue]:INT64_MIN;
}}
int powerWrite(int c,int64_t v){@autoreleasepool{
    if(c<0||c>1)return -1;
    io_service_t s=service(c); if(!s)return -1;
    NSDictionary *d=c==0?@{@"SetMaxGPUAbsolutePower":@YES,@"AbsoluteTarget":@(v)}:@{thermal:@(v)};
    int r=IORegistryEntrySetCFProperties(s,(__bridge CFDictionaryRef)d);
    IOObjectRelease(s);
    return r;
}}
#include <notify.h>
void cancelBudget(const char *token){
 @autoreleasepool{notify_post([@"local.krrish.clock.stop." stringByAppendingString:[NSString stringWithUTF8String:token]].UTF8String);}
}
