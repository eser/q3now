// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Standalone lab sensor only. IOReport is private and never linked into Wired.
#import <Foundation/Foundation.h>
#import <IOKit/IOKitLib.h>
#include <sys/sysctl.h>
#include <unistd.h>
#include <mach/mach.h>
#include <stdlib.h>

// Compare system activity over the GPU sampling interval. One-minute load
// alone responds too slowly for short ABBA legs.
static void wired_cpu_sample(bool emit) {
    static host_cpu_load_info_data_t last;
    static bool valid;
    host_cpu_load_info_data_t now;
    mach_msg_type_number_t count = HOST_CPU_LOAD_INFO_COUNT;
    mach_port_t host = mach_host_self();
    bool ok = host_statistics(host, HOST_CPU_LOAD_INFO, (host_info_t)&now, &count)
        == KERN_SUCCESS && count == HOST_CPU_LOAD_INFO_COUNT;
    mach_port_deallocate(mach_task_self(), host);
    if (emit) {
        double load;
        putchar(',');
        if (getloadavg(&load, 1) == 1) printf("%.2f", load);
        putchar(',');
        if (valid && ok) {
            uint64_t total = 0;
            for (int i = 0; i < CPU_STATE_MAX; ++i)
                total += (uint32_t)(now.cpu_ticks[i] - last.cpu_ticks[i]);
            uint32_t idle = now.cpu_ticks[CPU_STATE_IDLE] - last.cpu_ticks[CPU_STATE_IDLE];
            if (total) printf("%.2f", 100.0 * (total - idle) / total);
        }
    }
    if (ok) last = now;
    valid = ok;
}

extern NSDictionary *IOReportCopyChannelsInGroup(NSString *, NSString *, uint64_t, uint64_t, uint64_t);
extern void *IOReportCreateSubscription(void *, NSMutableDictionary *, NSMutableDictionary **, uint64_t, void *);
extern NSDictionary *IOReportCreateSamples(void *, NSMutableDictionary *, void *);
extern NSDictionary *IOReportCreateSamplesDelta(NSDictionary *, NSDictionary *, void *);
extern NSString *IOReportChannelGetChannelName(id);
extern int IOReportStateGetCount(id);
extern NSString *IOReportStateGetNameForIndex(id, int);
extern long long IOReportStateGetResidency(id, int);

static bool wired_gpu_rates(double rates[16]) {
    // The pmgr domain and table layout are specific to this lab machine.
    char model[128];
    size_t size = sizeof(model);
    if (sysctlbyname("machdep.cpu.brand_string", model, &size, NULL, 0) ||
        strcmp(model, "Apple M4 Max")) return false;
    io_service_t pmgr = IOServiceGetMatchingService(0, IOServiceNameMatching("pmgr"));
    if (!pmgr) return false;
    NSData *data = (id)IORegistryEntryCreateCFProperty(pmgr, CFSTR("voltage-states9-sram"), NULL, 0);
    IOObjectRelease(pmgr);
    bool valid = [data isKindOfClass:NSData.class] && data.length == 32 * sizeof(uint32_t);
    if (valid) {
        uint32_t table[32];
        [data getBytes:table length:sizeof(table)];
        for (int j = 0; j < 16; ++j) {
            rates[j] = table[2*j] / 1e6;
            if ((rates[j] > 0) != (j > 0)) valid = false;
        }
    }
    [data release];
    return valid;
}

static bool wired_gpu_sample(NSDictionary *delta, uint64_t ns, const double rates[16], int *missing) {
    double weighted = 0, active = 0, off = 0, zone = 0, power = 0, cltm = 0, control = 0;
    double boost = 0, top = 0, fastDie = 0;
    double zoneTotal = 0, slow = 0, discrete = 0, ppmTotal = 0, fullTarget = 0;
    for (id row in delta[@"IOReportChannels"]) {
        NSString *name = IOReportChannelGetChannelName(row);
        int count = IOReportStateGetCount(row);
        if ([name isEqual:@"GPUPH"] && count != 16) return false;
        for (int j = 0; j < count; ++j) {
            NSString *state = IOReportStateGetNameForIndex(row, j);
            double ticks = IOReportStateGetResidency(row, j);
            if ([name isEqual:@"GPUPH"]) {
                if (![state isEqual:(j ? [NSString stringWithFormat:@"P%d", j] : @"OFF")]) return false;
                if (!j) off += ticks;
                else {
                    active += ticks;
                    weighted += ticks * rates[j];
                }
            } else if ([name isEqual:@"BSTGPUPH"]) {
                boost += ticks;
                if ([state isEqual:@"P10"]) top += ticks;
            } else if ([name isEqual:@"PZRSDNCY"]) {
                zoneTotal += ticks;
                if ([state isEqual:@"SLOWCLTM"]) slow += ticks;
                if ([state hasPrefix:@"ZONE"]) discrete += ticks;
            } else if ([name isEqual:@"GPU_PPM"]) {
                ppmTotal += ticks;
                if ([state isEqual:@"100%"]) fullTarget += ticks;
            } else if ([name isEqual:@"PWRCTRL"]) {
                power += ticks;
                if ([state isEqual:@"FAST_DIE"]) fastDie += ticks;
                if ([state isEqual:@"PWR_ZONE"]) zone += ticks;
            } else if ([name isEqual:@"GPU_CLTM"]) {
                control += ticks;
                if (![state isEqual:@"NO_CLTM"]) cltm += ticks;
            }
        }
    }
    if (power <= 0 || boost <= 0 || control <= 0 || active + off <= 0) {
        // Keep the gap visible. The reader rejects intervals over 1.5 s.
        fprintf(stderr, "Incomplete GPU counters at %llu ns\n", ns);
        wired_cpu_sample(false);
        return ++*missing < 3;
    }
    *missing = 0;
    printf("%llu,%.2f,%.2f,%.2f,%.2f,%.2f,%ld,", ns, active ? weighted / active : 0,
           100 * zone / power, 100 * cltm / control, 100 * off / (active + off),
           100 * top / boost, (long)NSProcessInfo.processInfo.thermalState);
    printf("%.2f,", 100 * fastDie / power);
    if (zoneTotal > 0) printf("%.2f,%.2f,", 100 * slow / zoneTotal, 100 * discrete / zoneTotal);
    else printf(",,");
    if (ppmTotal > 0) printf("%.2f", 100 * fullTarget / ppmTotal);
    wired_cpu_sample(true);
    putchar('\n');
    fflush(stdout);
    return true;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        int missing = 0;
        double rates[16];
        if (argc != 2 || !wired_gpu_rates(rates)) return 1;
        NSMutableDictionary *channels = [IOReportCopyChannelsInGroup(@"GPU Stats", nil, 0, 0, 0) mutableCopy];
        NSMutableDictionary *out = nil;
        void *sub = channels ? IOReportCreateSubscription(NULL, channels, &out, 0, NULL) : NULL;
        NSDictionary *prev = sub ? IOReportCreateSamples(sub, channels, NULL) : nil;
        if (!prev) return 1;
        puts("ns,mhz,zone,cltm,off,boost_p10,thermal,fast_die,slow_cltm,discrete,ppm_full,load1,cpu_busy_pct");
        wired_cpu_sample(false);
        for (int i = 0; i < atoi(argv[1]); ++i) @autoreleasepool {
            sleep(1);
            NSDictionary *now = IOReportCreateSamples(sub, channels, NULL);
            uint64_t ns = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
            if (!now) return 1;
            NSDictionary *delta = IOReportCreateSamplesDelta(prev, now, NULL);
            if (!wired_gpu_sample(delta, ns, rates, &missing)) return 1;
            [delta release];
            [prev release];
            prev = now;
        }
        [prev release];
    }
    return 0;
}
