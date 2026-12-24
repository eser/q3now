// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Private Apple Silicon diagnostic. Never suspend the renderer or symbolize
// on the sampling path. A racing frame-pointer chain may be truncated.
#pragma once
#include <mach/mach.h>
#include <mach/mach_vm.h>
#include <pthread.h>
#include <pthread/qos.h>
#include <dlfcn.h>
#include <unistd.h>
#include <string.h>
#include <stdio.h>
#include <atomic>
#include <ptrauth.h>

namespace {
struct wired_stack_sample {
    uint64_t at, done, cpu;
    int state, count, priority, base;
    uintptr_t pc[24];
};
static wired_stack_sample samples[4096];
static unsigned usedSamples;
static std::atomic<uint64_t> heartbeat{0};
static std::atomic<bool> stopping{false};
static pthread_t observer;
static thread_t target;
static uintptr_t lowStack, highStack;

static void *wired_watch_stack(void *) {
    while (!stopping.load()) {
        usleep(750);
        uint64_t last = heartbeat.load();
        uint64_t now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
        if (!last || now < last + 5000000 || now > last + 150000000) continue;
        thread_basic_info_data_t info{};
        mach_msg_type_number_t n = THREAD_BASIC_INFO_COUNT;
        if (thread_info(target, THREAD_BASIC_INFO, (thread_info_t)&info, &n)) break;
        arm_thread_state64_t regs{};
        n = ARM_THREAD_STATE64_COUNT;
        if (thread_get_state(target, ARM_THREAD_STATE64, (thread_state_t)&regs, &n)) break;
        auto &s = samples[usedSamples++ % 4096];
        s.at = now;
        s.cpu = (uint64_t)(info.user_time.seconds + info.system_time.seconds)*1000000
            + info.user_time.microseconds + info.system_time.microseconds;
        s.state = info.run_state;
        thread_extended_info_data_t ext{};
        n = THREAD_EXTENDED_INFO_COUNT;
        const bool valid = thread_info(target, THREAD_EXTENDED_INFO,
            (thread_info_t)&ext, &n) == KERN_SUCCESS && n == THREAD_EXTENDED_INFO_COUNT;
        s.priority = valid ? ext.pth_curpri : -1;
        s.base = valid ? ext.pth_priority : -1;
        s.count = 1;
        s.pc[0] = arm_thread_state64_get_pc(regs);
        uintptr_t fp = arm_thread_state64_get_fp(regs);
        while (s.count < 24 && fp >= lowStack && fp <= highStack - 16 && !(fp & 15)) {
            uintptr_t pair[2];
            mach_vm_size_t size = 0;
            if (mach_vm_read_overwrite(mach_task_self(), fp, sizeof pair,
                    (mach_vm_address_t)pair, &size) || size != sizeof pair) break;
            if (!pair[1]) break;
            s.pc[s.count++] = (uintptr_t)ptrauth_strip((void *)pair[1], ptrauth_key_return_address);
            if (pair[0] <= fp) break;
            fp = pair[0];
        }
        s.done = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    }
    return nullptr;
}

static void wired_start_stack() {
    if (target || !pthread_main_np()) return;
    highStack = (uintptr_t)pthread_get_stackaddr_np(pthread_self());
    lowStack = highStack - pthread_get_stacksize_np(pthread_self());
    fprintf(stderr, "TASK280 main_qos=%u\n", (unsigned)qos_class_self());
    target = mach_thread_self();
    stopping.store(false);
    heartbeat.store(0);
    usedSamples = 0;
    if (pthread_create(&observer, nullptr, wired_watch_stack, nullptr)) {
        mach_port_deallocate(mach_task_self(), target);
        target = 0;
    }
}

static void wired_end_stack() {
    if (!target) return;
    stopping.store(true);
    pthread_join(observer, nullptr);
    mach_port_deallocate(mach_task_self(), target);
    target = 0;
    FILE *out = fopen("hitch-stacks.tsv","w");
    if (!out) return;
    for (unsigned i = usedSamples > 4096 ? usedSamples - 4096 : 0; i < usedSamples; ++i) {
        const auto &s = samples[i % 4096];
        fprintf(out,"%llu\t%llu\t%d\t%llu",s.at,s.done,s.state,s.cpu);
        if (s.priority >= 0) fprintf(out,"\tpri=%d/%d",s.priority,s.base);
        for (int j = 0; j < s.count; ++j) {
            Dl_info d{};
            uintptr_t pc = s.pc[j] - (j ? 4 : 0);
            if (dladdr((void *)pc,&d) && d.dli_fname)
                fprintf(out,"\t%s+%lx:%s",strrchr(d.dli_fname,'/') ? strrchr(d.dli_fname,'/')+1 : d.dli_fname,
                    pc-(uintptr_t)d.dli_fbase,d.dli_sname ? d.dli_sname : "?");
        }
        fputc('\n',out);
    }
    fclose(out);
}
}
