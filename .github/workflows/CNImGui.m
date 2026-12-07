// CNImGui.m —— 王者荣耀插件 ImGui 菜单汉化 + 标题替换（永久生效）
// 编译：
//   xcrun -sdk iphoneos clang -arch arm64 -miphoneos-version-min=15.0 \
//     -isysroot $(xcrun --sdk iphoneos --show-sdk-path) \
//     -framework Foundation -dynamiclib CNImGui.m -o CNImGui.dylib \
//     -install_name @executable_path/Frameworks/CNImGui.dylib
// 注入：TrollFools → 王者荣耀 → + → CNImGui.dylib
#import <Foundation/Foundation.h>
#import <mach/mach.h>
#import <string.h>
#import <unistd.h>
#import <dispatch/dispatch.h>

#pragma mark - 规则表（长串在前）

static const char *kPairs[][2] = {
    {"Map Hack + High Camera + AntiBan", "透视+高视角+防封"},
    {"Good Luck - Enjoy the Cheats!",    "祝你好运-享受作弊！"},
    {"This is Paid Version!",            "付费版本！"},
    {"Hack Function",                    "破解功能"},
    {"Aim Skill",                        "自瞄"},
    {"Map Hack",                         "透视"},
    {"Camera",                           "相机"},
    {"Info",                             "INF"},
};
static const int kCount = (int)(sizeof(kPairs) / sizeof(kPairs[0]));

#pragma mark - 标题（带长度检查）

static const char *kTitleOld  = "王者荣耀 1.0";
static const char *kTitleNew  = "科技源于生活";   // 18B，需要 2B 额外空间
static const char *kTitleSafe = "科技即生活";     // 15B，必定安全

static int PatchTitle(void) {
    size_t olen = strlen(kTitleOld);
    size_t nlen = strlen(kTitleNew);
    size_t slen = strlen(kTitleSafe);
    int extra = (int)nlen - (int)olen;   // 2
    int total = 0;

    vm_address_t addr = 0;
    while (1) {
        vm_size_t size = 0;
        vm_region_basic_info_data_64_t info;
        mach_msg_type_number_t cnt = VM_REGION_BASIC_INFO_COUNT_64;
        mach_port_t obj = MACH_PORT_NULL;
        kern_return_t kr = vm_region_64(mach_task_self(), &addr, &size,
                                        VM_REGION_BASIC_INFO_64,
                                        (vm_region_info_t)&info, &cnt, &obj);
        if (kr != KERN_SUCCESS) break;
        if ((info.protection & VM_PROT_READ) && (info.protection & VM_PROT_WRITE)) {
            char *base = (char *)addr;
            if (size > olen) {
                char *q = base, *end = base + size - olen;
                while (q < end) {
                    char *hit = memmem(q, (size_t)(end - q), kTitleOld, olen);
                    if (!hit) break;
                    // 判断后面有没有 extra 字节的空位
                    BOOL room = YES;
                    for (int i = 0; i < extra; i++) {
                        if (hit[olen + i] != 0) { room = NO; break; }
                    }
                    const char *dst = room ? kTitleNew : kTitleSafe;
                    size_t dlen = room ? nlen : slen;
                    memset(hit, 0, olen);
                    memcpy(hit, dst, dlen);
                    NSLog(@"[CN] 标题 -> %s (%zuB)", dst, dlen);
                    total++;
                    q = hit + olen;
                }
            }
        }
        addr += size;
        if (addr == 0) break;
    }
    return total;
}

#pragma mark - 菜单文本替换

static int PatchMenu(void) {
    int total = 0;
    for (int p = 0; p < kCount; p++) {
        const char *from = kPairs[p][0];
        const char *to   = kPairs[p][1];
        size_t flen = strlen(from), tlen = strlen(to);
        if (tlen > flen) continue;

        vm_address_t addr = 0;
        while (1) {
            vm_size_t size = 0;
            vm_region_basic_info_data_64_t info;
            mach_msg_type_number_t cnt = VM_REGION_BASIC_INFO_COUNT_64;
            mach_port_t obj = MACH_PORT_NULL;
            kern_return_t kr = vm_region_64(mach_task_self(), &addr, &size,
                                            VM_REGION_BASIC_INFO_64,
                                            (vm_region_info_t)&info, &cnt, &obj);
            if (kr != KERN_SUCCESS) break;
            if ((info.protection & VM_PROT_READ) && (info.protection & VM_PROT_WRITE)) {
                char *base = (char *)addr;
                if (size > flen) {
                    char *q = base, *end = base + size - flen;
                    while (q < end) {
                        char *hit = memmem(q, (size_t)(end - q), from, flen);
                        if (!hit) break;
                        memset(hit, 0, flen);
                        memcpy(hit, to, tlen);
                        total++;
                        q = hit + flen;
                    }
                }
            }
            addr += size;
            if (addr == 0) break;
        }
    }
    return total;
}

static int PatchAll(void) { return PatchTitle() + PatchMenu(); }

__attribute__((constructor))
static void CNImGuiInit(void) {
    NSLog(@"[CN] loaded: %d menu rules + 1 title rule", kCount);
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        // 前 3 分钟高频扫描，覆盖菜单打开与标签切换
        for (int i = 0; i < 45; i++) {
            sleep(4);
            int n = PatchAll();
            if (n) NSLog(@"[CN] patched %d", n);
        }
        // 之后低频维持（切标签页会重建字符串）
        while (1) {
            sleep(30);
            int n = PatchAll();
            if (n) NSLog(@"[CN] repatched %d", n);
        }
    });
}
