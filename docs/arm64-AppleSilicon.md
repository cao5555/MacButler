# Mac管家 · Apple Silicon (arm64) 原生适配说明

分支：`arm64`（fork 仓库 `cao5555/MacButler`，上游 `yimaochem/MacButler`）

## 一、为什么是重写而不是改动原工程

上游仓库 `main` 分支只有 `README`、`CHANGELOG` 与 `docs/` 说明文档，**不包含任何 App 源码、工程文件或构建脚本**，也没有 LICENSE；`Releases` 只提供已签名的 DMG 成品。因此无法在原有代码上做「删除 x86 代码 / 追加 arm64 功能」的修改。

本分支的做法是：依据上游 README 与 2.3.x 更新说明中描述的能力边界，为 Apple Silicon 从零实现一个**只产出 arm64 的原生 SwiftUI 应用**（版本号 `3.2.0-arm64` / build `300`，Bundle ID `com.macbutler.applesilicon`）。功能取舍如下。

## 二、删除了什么（x86 / 黑苹果 / Alienware 专属）

| 原功能 | 处理 | 原因 |
| --- | --- | --- |
| AlienFX 灯光控制 | 删除 | 依赖 Alienware 私有 ACPI/WMI 通道与 x86 驱动 |
| 性能模式（五档 EC 风扇曲线） | 删除，替换为「风扇与散热」 | 依赖 24 个 x86 机型档案与 EC/SMM 写入后端；Apple Silicon 只有标准 AppleSMC 通道 |
| 驱动更新（NullMoth / WhateverXe / NootedRed / NootRX） | 删除 | OpenCore / kext 生态，仅 x86 黑苹果使用 |
| 高级功能（显示/启动/性能/输入修复项） | 删除 | OpenCore 配置与 NVRAM 修复，Apple Silicon 不适用 |
| 备份中心（OC-ESP EFI 备份） | 删除 | 仅黑苹果 EFI 分区场景 |
| 手机互联（有线/无线投屏、电脑模式） | 删除 | 依赖 x86 侧 wex/scrcpy 二进制与驱动，非本机管理核心能力 |
| 24 个 Alienware/联想/戴尔/荣耀/华硕机型档案与传感器驱动 | 删除 | 仅保留 AppleSMC 原生读取 |
| `x86_64` 构建与通用二进制打包 | 删除 | 构建脚本强制要求宿主为 arm64，并校验 `lipo -archs` 只输出 `arm64` |
| 侧栏自定义显隐 | 删除 | 新架构下仅有 10 个页面，固定分组更清晰 |

## 三、保留并重写的通用能力

全部为原生 arm64 Swift/SwiftUI，无第三方依赖：

- **系统概览**：机型/芯片/核心簇/内存/系统版本、CPU 温度环形仪表、负载与温度曲线、GPU、风扇、内存、存储、电源、网络、每核心负载柱状图。
- **实时监控**：5 分钟窗口的趋势图（CPU 温度 / 负载 / 内存 / GPU / 网络下行），实时读数，进程排行（libproc `proc_pid_rusage` 采样 CPU% 与物理内存）。
- **系统诊断**：逐项检查 AppleSMC、温度簇、风扇、IOAccelerator、AppleSmartBattery、pmset、host 统计通道；导出 JSON 诊断包（含全部浮点 SMC 键值）或复制摘要；不包含序列号。
- **存储清理**：扫描 `~/Library/Caches`、`~/Library/Logs`、`~/Library/Developer/Xcode/DerivedData`、`~/.npm/_cacache`、`~/.gradle/caches`，仅「移入废纸篓」，带路径白名单与危险目录黑名单。
- **应用管理**：扫描 `/Applications` 与 `~/Applications`，按体积排序、搜索、访达定位、移入废纸篓卸载。
- **硬盘健康**：只读读取 NVMe / SATA 的 SMART 健康日志（smartctl JSON），显示整体健康判定、温度、剩余寿命估算（100% − Percentage Used）、可用备用空间与阈值、累计读写量、通电时间与次数、不安全关机、介质错误、关键告警位与错误日志条目；外接盘或不支持 SMART 的接口回退显示 DiskArbitration 设备元数据并说明原因；概览页存储卡片同步显示内置盘 SMART 摘要。
- **网络工具**：`getifaddrs` 网卡字节计数差分实时网速、公网 IP、Cloudflare 带宽测速（下载 25 MB / 上传 3 MB / 延迟）、逐项网络诊断（默认路由、DNS、网关、国内/国际连通、HTTPS、出口 IP）。
- **屏幕检测**：全屏纯色坏点 / 漏光 / 残影检查，内置 10 个色块：纯黑、纯白、纯红、纯绿、纯蓝、纯青、纯品红、纯黄、中灰、深灰；点击色块或「全屏开始检测（从纯黑开始）」进入覆盖所选显示器的无边框全屏窗口（`screenSaver` 层级、隐藏鼠标指针、阻止显示器与系统休眠、不修改分辨率）。按键与鼠标：Esc 退出，空格 / → / ↓ / 左键 / 中键下一色，← / ↑ / 右键 / 滚轮上一色，数字键 1–9、0 直达第 1–10 色，⌘Q 退出应用；多显示器时可选择目标屏幕。
- **菜单栏面板**：`MenuBarExtra` 常驻显示 CPU 温度 / 风扇转速 / 负载 / 网速，菜单内实时读数与风扇预设。
- **设置**：深浅/跟随系统外观、5 种强调色、采样间隔（0.5/1/2/5 s）、高温告警阈值、登录时启动（`SMAppService.mainApp`）。

## 四、为 Apple Silicon / MacBook 新增或强化的能力

1. **AppleSMC 温度簇直读（无需 root）**
   启动时枚举全部 `T*` 浮点键，按前缀归类为：`Tp*` CPU 性能核、`Ts*` 能效核、`Tg*` GPU、`TH*` 机身与 SSD、`TB*` 电池、`TW*` 无线与环境；每簇给出均值、峰值与传感器路数（本机实测 21 / 9 / 18 / 4 / 1 路）。满载对比实验确认 `Tp*` 随 CPU 负载上升最明显，因此主温度取性能核均值。
2. **核心簇识别**
   读取 `hw.perflevel0/1/2.name/physicalcpu/logicalcpu`，在概览与诊断中显示「2 超级核 + 4 性能核 + 6 能效核」这类真实拓扑。
3. **风扇读取与管理员授权调速**
   读取 `F0Ac/F0Mn/F0Mx/F0Tg`，显示实际/目标转速、范围与自动或手动状态；支持滑块与静音/均衡/性能/全速预设。写入通过 `osascript ... with administrator privileges` 调用应用自身的 `--helper fan <index> <rpm>` 子命令以 root 写入 `F{i}Tg`，450 ms 后回读目标与实际转速；回读偏差超过容差判定为被系统温控接管，自动把目标交还最低档并提示，不显示假成功。
4. **被动散热机型适配**
   无风扇通道（如 MacBook Air）不报错：概览显示「被动散热」，散热页说明无风扇并禁用调速，温度簇与热压力照常工作。
5. **MacBook 电池健康**
   通过 IOKit `AppleSmartBattery` 读取电量、充电/外接/充满状态、设计容量、当前最大容量、健康度、循环次数、电池状态、电压、电流、实时功率（W）、电池温度、预计剩余/充满时间；无电池的台式 Mac 明确标注「不适用 / 台式 Mac」，不使用占位数据。
6. **低电量模式与电源策略**
   解析 `pmset -g` 显示空闲睡眠、显示器睡眠、磁盘睡眠与低电量模式；切换低电量模式走管理员授权助手（`pmset -a lowpowermode 0|1`）并回读校验，并提供「打开系统设置 › 电池」入口。
7. **统一内存与 GPU 统计**
   通过 `IOAccelerator` 的 `PerformanceStatistics` 读取 GPU 使用率、已用/已分配统一内存；内存采用 `host_statistics64` 计算应用内存、联动内存、压缩内存、缓存文件与交换用量。
8. **硬盘健康度查看（Apple Silicon 内置 SSD 免 root）**
   通过 smartctl 7.4+ 读取 Apple Fabric 内置 NVMe 的 SMART / Health Log (0x02)，无需管理员权限：健康判定 PASSED/FAILED、温度、寿命消耗（Percentage Used）、可用备用空间与厂商阈值、累计读写量（NVMe 数据单元换算为字节）、主机读写命令数、通电时间/次数、不安全关机次数、介质与数据完整性错误、错误日志条目与 Critical Warning 位。剩余寿命按 100% − Percentage Used 计算并按 ≥80% 已用 / ≥95% 已用 / 备用空间低于阈值 / 介质错误 / 关键告警位分级为「良好 / 需关注 / 风险」。磁盘型号、容量、接口、内置/外接等元数据改用 DiskArbitration 读取，不探测卷内文件，因此不会触发「访问可移除宗卷」权限弹窗而卡住；未安装 smartctl 时给出 `brew install smartmontools` 安装提示与一键复制，外接 USB 硬盘盒未透传 SMART 时如实说明并展示设备信息。概览页存储卡片与诊断包同步包含硬盘健康摘要。
9. **屏幕坏点检测（纯色全屏）**
   除控制页的 10 个色块外，全屏窗口使用独立 `NSWindow`（无边框、`screenSaver` 窗口层级、`canJoinAllSpaces + fullScreenAuxiliary`）铺满目标屏幕，用 Core Animation 图层直接填充纯色，因此纯黑/纯白都是精确的 `#000000` / `#FFFFFF`，没有 HUD、文字或半透明遮罩干扰像素判断；窗口内容视图直接处理键盘、鼠标与滚轮事件，退出后恢复鼠标指针、结束后台防休眠活动并把焦点交还主窗口。
10. **菜单栏与故障隔离**
   采样在独立串行队列执行，主线程只接收快照；所有采集通道失败时返回空值并在界面标注原因。

## 五、工程结构

```
Package.swift                   SwiftPM 可执行目标（macOS 13+，链接 IOKit/AppKit/SwiftUI/ServiceManagement）
build.sh                        一键构建：编译 → 图标 → 组装 App → 校验仅 arm64 → 签名 → 自检 → zip/dmg
scripts/make_icon.swift         程序化生成 AppIcon.iconset → icns
App/Resources/Info.plist        Bundle 元数据（arm64 优先、本地网络权限说明）
App/Sources/
  MacButlerApp.swift            入口、WindowGroup + MenuBarExtra、--selftest/--nettest/--cleantest/--helper
  Hardware/
    SMCEndpoint.swift           AppleSMC 80 字节结构体读写、枚举键
    SensorReader.swift          温度簇、风扇、CPU、内存、磁盘、网络、GPU、电池采集
    SensorModels.swift          数据模型
    SystemInfo.swift            sysctl 硬件/核心簇信息
    MonitorStore.swift          定时采样、历史环形缓冲、进程采样调度
    ProcessSampler.swift        libproc 进程 CPU/内存采样
    PowerSettingsReader.swift   pmset 解析
    DiskHealthReader.swift      SMART 读取、DiskArbitration 设备元数据、物理盘枚举与 DiskHealthStore
    PrivilegedHelper.swift      管理员授权执行与 root 子命令
    NetworkTool.swift           测速、ping、诊断、公网 IP
    CleanupEngine.swift         du 超时保护的缓存扫描与废纸篓清理
    AppInventory.swift          应用清单与卸载
    SystemDiagnostics.swift     JSON 诊断包与文本摘要
  Support/
    AppSettings.swift           偏好设置与调色板（含 EnvironmentKey）
    Formatters.swift            字节/速率/温度/百分比格式化
  UI/
    ContentView.swift           侧栏、页头、页面路由
    Components.swift            Card / Pill / RingGauge / Sparkline / CoreBars / InfoRow
    MenuBarContent.swift        菜单栏菜单与标题
  Views/                        12 个功能页（含 DiskHealthView.swift、ScreenTestView.swift）
```

## 六、构建与验证

要求：Apple Silicon Mac、完整 Xcode（SwiftUI 宏插件由 Xcode 提供；仅装 Command Line Tools 无法编译 `@State` 等宏）、macOS 13+。

```bash
./build.sh
# 产物：App/dist/Mac管家.app、MacButler-3.2.0-arm64.zip、MacButler-3.2.0-arm64.dmg
```

脚本会自动寻找 `/Applications/Xcode*.app` 并设置 `DEVELOPER_DIR`，执行 `swift build -c release --arch arm64`，校验 `lipo -archs` 为 `arm64`，ad-hoc 签名后运行内置自检。

可用命令行自检：

```bash
"App/dist/Mac管家.app/Contents/MacOS/MacButler" --version   # 3.2.0-arm64
"App/dist/Mac管家.app/Contents/MacOS/MacButler" --selftest  # 真实硬件采集自检
"App/dist/Mac管家.app/Contents/MacOS/MacButler" --cleantest # 仅扫描缓存，不删除
"App/dist/Mac管家.app/Contents/MacOS/MacButler" --diskhealthtest # 只读查询硬盘 SMART
"App/dist/Mac管家.app/Contents/MacOS/MacButler" --nettest   # 测速 + 网络诊断
```

本机（Mac mini M6 / Mac18,5 / 12 核 2S+4P+6E / 16 GB / macOS 27.3）实测：

- `--selftest`：SMC 打开、5 个温度簇、1 路风扇（999–1001 rpm，范围 1000–4900）、GPU、内存、磁盘、12 线程负载、en1 IPv4、pmset 全部 PASS。
- `--cleantest`：扫描 5.5 秒，命中 20 项、5.2 GB；对单个超大/异常缓存目录使用 `du -x` 与超时终止，避免卡死。
- `--nettest`：下载 13.0 Mbps、上传 93.7 Mbps、延迟 196 ms；默认路由/DNS/国内/国际/HTTPS/公网 IP 均通过，网关 ICMP 被拦截时如实给出 WARN。
- `--diskhealthtest`：内置 APPLE SSD AP0256Z 读取到 SMART PASSED、温度 44–50°C、寿命已用 0%、备用空间 100%/阈值 99%、累计写入约 2.3 TB、通电 95 小时 / 120 次、不安全关机 7 次、介质错误 0；外接 Realtek RTL9210 NVMe（USB）识别为「USB 未透传」，仅展示设备信息并说明原因。
- 屏幕检测：通过 `MACBUTLER_PAGE=screenTest` 与 `MACBUTLER_SCREENTEST_START=<色块序号>` 自动化入口在真机核对——全屏窗口为 2560×1440（窗口层级 1000）覆盖整屏，纯白帧与纯黑帧均为无 HUD 的单色画面；控制页 10 个色块与按键说明截图核对通过。
- 真机逐页截图核对了概览、实时监控、风扇与散热、电池与电源、硬盘健康、存储清理、应用管理、网络工具、屏幕检测、菜单栏面板、设置、系统诊断共 12 页的深色主题（清理页在改用 du 超时方案后再次复核），并核对了概览页的浅色主题；概览页存储卡片已显示「SMART 良好 · 温度」。
- 显示面板含 4 个 CPU 温度簇、风扇转速、GPU、内存、磁盘、网络与负载柱状图，采样每秒刷新；进程列表每 2 秒更新。

## 七、已知边界

- **风扇写入需要交互授权**：本机无人值守环境无法完成系统授权对话框，因此 `--helper fan` 的 root 写入链路已实现并参与编译、只读与权限分支已验证，但未在本机实际完成一次授权写入；首次点击「应用目标转速」时请确认对话框，并留意回读结果提示。若系统温控守护接管，界面会明确提示并交还自动。
- **CPU 频率/功耗未显示**：Apple Silicon 需要私有 IOReport 才能拿到簇频率与功耗，未纳入本版；不显示假数据。
- **登录时启动**：ad-hoc 签名的应用注册登录项可能被系统提示到「系统设置 › 通用 › 登录项」手动允许，界面会给出结果提示。
- **清理缓存时个别目录可能被跳过**：`du` 超过 5 秒的目录会返回 0 并在列表中不出现，这是为了防止一个异常目录拖死整个扫描。
- **硬盘 SMART 的边界**：完整健康字段依赖 smartctl（smartmontools），未安装时页面会提示安装命令；USB 硬盘盒 / 转接器通常不透传 SMART（本机外接 Realtek RTL9210 NVMe 即如此），此时仅显示容量、接口等设备信息并注明原因。ATA 属性表解析为兼容旧硬盘的尽力实现，本机（均为 NVMe）未实测；剩余寿命是厂商固件估算值，不等于保修判定；查询全程只读，不触发磁盘自检。
- **本地网络权限**：首次启动时系统可能弹出「访问本地网络」授权（用于读取本机网卡/网关信息），已提供用途说明，拒绝后不影响核心监控功能。
- 本应用为独立实现，不包含上游任何二进制或私有驱动，也未修改上游 `main` 分支文档与既有 Release。
