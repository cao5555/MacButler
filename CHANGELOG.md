## 2.3.382（2026-12-23）

- 新增 4 套主题（暖砂、青瓷、墨林、暮紫），合计 7 套；主题弹层改为 4 列网格、宽 356pt，锁定浅色/深色的主题在冲突外观下给出提示并禁用切换按钮；锁定主题不再因切换系统外观被重置为经典。
- 三级文字对比度校准，全部主题对卡片底色 ≥ 4.5:1；经典浅色、暖砂、青瓷三级文字色加深。
- 性能模式页内标题改为“档位与曲线”，五档副文案缩短为单行（`62°C 提速 · 96°C 保护` / `全程满转 · 97°C 保护`），主分支卡片外框 128pt、脚注与状态行 13pt；白苹果性能面板同步。
- 修复实时监控频率趋势范围被二次缩放截断（如 `0.0–0.0...`），范围列 78→96pt、字号 15→13pt，完整显示 `3.8–4.8 GHz` 等范围；概览页 GPU 使用率 <0.5% 改用常规次级文字色，不再以告警色显示空闲 0%。
- 全机型适配数据层收口：新增 `ChannelVerification` 通道验证状态，既有 14 条可写档案在 JSON 中标记 `legacyProvisional` 保留原能力，新/未知/不匹配机型缺省只读且确认不解锁写入；适配状态与诊断包统一输出验证状态；五档曲线支持档案 `fanCurves` 断点覆盖与诊断回显。
- App 2.3.382 / build 530；传感器驱动保持 5.9.8；单测 30 组全部通过，正式构建与签名校验通过。

## 2.3.381（2026-12-22）

- 修复雷神猎刃 S 核显名称显示为裸 PCI ID：Intel 名称表补 `A788` → `Intel UHD Graphics`（并收录 A780/A782/A783）；无 Metal 加速的橙色告警保留为真实状态。
- 新增 Uniwill ACPI EC 风扇后端（kext 5.9.8，backend 12）：识别 ACPI `INOU0000`，经 `ECRR/ECRW` 读双风扇 `0x0464/0x046C`，按 `0x0751 bit6 + 0x1804/0x1809` 手动 PWM（0–200，写后回读；失败/60s 超时/卸载自动交还固件；无通道保持只读）。
- 雷神猎刃 S 诊断显示 `FanBackend=none`、`no-MIFS-WMI`，档案由同方 MIFS WMI（backend 11 只读）改为 Uniwill ACPI EC（backend 12 双风扇/可调）。
- App 2.3.381 / build 529；全量单测通过（FanCapability 45、PCIIDMatch 14、ModelMatcher 157）；kext 5.9.8 与正式构建通过；真机 PWM 响应待用户升级后诊断包复测。

## 2.3.380（2026-12-22）

- 修复联想拯救者 Y7000P 2022 纯核显（无独显可见）无法识别机型：独显未命中时按 CPU 世代 +45、电池 +15、内屏 +15 综合评分；同一 CPU 被多条档案共享时，必须电池/屏幕额外命中且严格高于其他同 CPU 档案才认机，否则保持 UNKNOWN。该包指纹回归结果为 Y7000P2022 / 75 分 / 高置信度。
- Legion 曲线备份校验对齐 LenovoLegionLinux：不再直接拒绝速度字节 >100 或当前点索引 >10，保留点数 1–10、两次快照一致、至少一路非零、拒绝整表 0xFF；新增 `LegionCurveWhy` 记录失败步骤，供下一份诊断包定位。
- 全机型识别置信度与冲突判定：识别结果新增 0–100 证据分；EC 固件前缀 / 主板子系统 ID 指向不同档案或同时命中多条时强制 UNKNOWN；诊断包新增 `confidenceScore/profileCoverage/conflicts/profileFile`。
- 统一指标快照由 16 项扩到 25 项，新增 CPU 核心数、内存总量/交换、风扇数量、电池循环/电压/电流/功率/外接电源状态；新增恒零监视器拦截高负载下持续为 0 的 CPU 功耗与频率；诊断包新增 `35-指标快照.json`。
- 风扇五档策略改由能力范围 + 机型档案编译（`FanCoolingPolicy`），默认曲线保持原有档位，范围外钳制，有效 tempMax≥60℃ 时收紧保护温度；`machine.json` 新增 `fanCoolingPolicy`。
- App 2.3.380 / build 528；传感器驱动 5.9.7。GE66 11UE、Y7000P 2020H、Y7000P 2022 等真机曲线写入效果待对应反馈复测。

## 2.3.379（2026-12-22）

- 风扇模块重构为全机型自动能力探测：kext 5.9.6 上报 `mbfanchanmask` / `mbfanwrmask`，App 按后端协议 + 本机位图生成通道数、可读/可写范围、控制类型与五档策略，不再全机型共用固定占空比、不再按机型写死风扇数量。
- 微星 GE66 11UE 档位与回读修复：MSI G2 静音档走原生 `0xD4=0x1D`，全速档走 `0x8D + 表100 + Cooler Boost 0x98.7`，自动模式恢复启动备份的原曲线/模式/Boost 位；写入回读失败立即恢复并交还自动，新增 `mbfanpresetapplied` / `mbfanack` 供 App 确认真实生效；kext 轮询改为手动/已接管 250ms、空闲 750ms。
- 五档卡片去掉单机标定的转速估算，按本机能力显示原生档位或钳制后的占空比；诊断包 33 新增 `fanCapabilities`。
- 风扇适配探针按能力探测通道，支持原生静音 → 原生全速对比测试，延长采样并要求末 3 次稳定且上升 ≥ max(150 rpm, 5%) 才判通过；交还自动等待 kext 回读确认。
- App 2.3.379 / build 527；传感器驱动 5.9.6。GE66 原生档位实际效果及其他后端回归待真机复测。

## 2.3.378（2026-12-22）

- 修复「传感器驱动旧版」误报：启动提醒在 EFI 未挂载时曾读取过期缓存，出现「已加载 5.9.4 / 内置 5.9.4」仍提示需要更新。现区分当前加载旧版（`loadedOutdated`）与 EFI 注入旧版（`efiOutdated`），过期缓存且加载版本正常时不告警；启动提醒改为临时挂载 EFI 实读版本，只有加载驱动确实旧才提示升级，仅 EFI 注入旧时提示同步 EFI。
- 修复 NCT6791D 多路机型风扇手动 / 自动写入失败（`SMC 调用失败：0x10000003`）：传感器驱动 5.9.4 漏注册 `mbfanduty2/3/4`，批量写 `F2Tg` 失败并回落 AppleSMC；5.9.5 已补注册五路，诊断探针同步覆盖 `F0–F4` 五路写入与转速采集。
- 新增 **ASUS ROG STRIX B760-F GAMING WIFI** 机型档案：按主板子系统 ID `1043:8882` 硬指纹锁定（i9-13900KF + GTX 1650 SUPER，NCT679BD / NCT6791D 五路 PWM）；「雷神猎刃 S」CPU 指纹由 `13900` 收紧为 `13900HX`，避免 13900KF 台式机误判。
- App 2.3.378 / build 526；传感器驱动 5.9.5。五路 PWM 实际硬件响应待 B760-F 真机升级后复测。

## 2.3.377（2026-12-22）

- 修复「一键生成诊断包」必然失败的问题：macOS 自带 Info-ZIP 不支持 `-UN=UTF8`，原命令报 `zip error: Invalid command arguments (short option 'N' not supported)`。改用系统自带 `bsdtar -a -cf` 打包 zip，中文目录/文件名自动带 UTF-8 标志位（bit 11），不会乱码；包内仍分类为 `诊断报告 / 适配探针 / 页面截图 / EFI / 日志`。
- App 2.3.377 / build 525；传感器驱动保持 5.9.4。

## 2.3.376（2026-12-22）

- 修复真实菜单栏数值模式两行文字重叠、底部短标签被裁切一半的问题：`numericTitleImage` 由未翻转坐标系改为 `flipped: true` 顺序绘制，上行 10.5pt 读数占 y=0..13，下行 8pt 短标签占 y=13..22，两行互不侵占；分隔线改用 24% 主色、标签亮度提高到 78%，在 1x 菜单栏下也清晰可读。
- 控制面板「未接入的采集通道」不再把 Intel 平台本就不存在的「适配器功率」列为异常：该指标在非 Apple Silicon 且读不到时直接从可显示清单隐藏，已选计数按可见项显示（22/23），其余不可用指标仍如实显示原因。
- App 2.3.376 / build 524；传感器驱动保持 5.9.4。

## 2.3.375（2026-12-22）

- 状态栏样式精简为「数值 / 图标」两项，图标档固定为外星人呼吸灯 / 5GA；标题栏预览每项新增 × 可直接关闭，支持直接拖动排序、自动换行不截断。
- 修复真实菜单栏数值错位：改用 NSImage 按列绘制两行读数 + 短标签，替代带换行符的 attributedTitle；预览与状态栏共用同一份两行拆分，网速上下行完整显示。

- 修复 **拯救者 Y7000P 2020H 风扇偶发不可用**（传感器驱动 5.9.4）：对比确认 2.3.371/2.3.372 内置 kext 5.9.1 MD5 一致，问题来自 IT8227 开机单次探测失败后 backend 停在 0/6 不再重试；新增端口探测 10×5ms 重试、backend 0 时前 20 次 poll（约 60 秒）延迟重试接管、backend 6 曲线备份失败自动重试升级到 7，并写入 `LegionRetry`/`LegionECProbe` 供诊断；仅作用于 Legion 路径，不影响其他已适配机型，待真机复测。
- 新增 **同方 / 雷神 MIFS WMI 风扇通道**（传感器驱动 5.9.4，backend 11，只读）：按 Linux `bitland-mifs-wmi` 同款 GUID `B60BFB48-3E5B-49E4-A0E9-8CFFE1B3434B` 查找 ACPI PNP0C14 的 WMxx 方法，GET 13 读取 CPU/GPU/SYS 三路转速、GET 22 读取 CPU 温度；不写占空比/EC，保持固件自动。
- 新增 **雷神猎刃 S（i9-13900HX + RTX 5060，80Wh）机型档案**：子系统 ID `1D05:5002` 硬锁定，风扇通道标注 TongfangMIFS 只读；诊断包 19/20 新增 `FanTfProbe` 与同方 WMI 探针段，28 号新增最近 15 分钟 `AlienwareFanEC` 内核日志采集。
- 修复本机（Intel 平台）「未接入的采集通道」误报：`adapterPower` 默认集按平台区分，Intel 默认不再勾选并自动迁移移除；原因文案改为如实说明「Intel 无 SMC PDTR，AppleSmartBattery 未上报 AdapterVoltage/AdapterCurrent，仅能读到额定功率」。

## 2.3.374（2026-12-22）

- 驱动更新页：传感器驱动（AlienwareFanEC）移至页面最上方置顶，进入页面第一屏即可看到；白苹果仍不显示该黑苹果专属卡片。
- 系统概览告警条的「去驱动更新 / 更新」及启动驱动异常弹窗直达置顶的传感器驱动区块并短暂高亮。
- App 版本 2.3.374 / build 520；传感器驱动保持 5.9.2。

## 2.3.373（2026-12-22）

- 三份诊断包根因修复（传感器驱动 5.9.2）：X99 Taichi NCT6791D 修正 HWM 基址为 SuperIO 基址 +5 与 bank 读写、模式位清 0x70 保留其余位；Y7000P 2020H Legion 手动前解除 lock 并关闭 minifancurve(0xC536)，恢复时还原曲线与 minifancurve；ASUS B760-F 新增 NCT679BD(0xD42B)/NCT679xD 家族识别，新增 `NCT67Chip`；`Version` 遗留字段同步 5.9.2。以上三项待对应真机复测。
- 诊断包：08 号自动汇总受限/不可用能力项；打包改用 `zip -X -UN=UTF8` 修复中文文件名乱码；新增硬件问题快速识别修复规则文档。
- 菜单栏：图标与数值严格互斥，移除「图标+数值」，旧 `iconText` 回退数值；数值模式改为 PowerMeter 分段两行样式（大号数值+小号灰色标签+细竖线），新增适配器功率/硬盘占用率并调整默认顺序；图标模式保留外星人呼吸灯/5GA 与指标符号。
- 显卡驱动：新增 `GPUDriverRuleBook` 声明式规则表与《显卡驱动通用规则库》文档，统一独显/混合/仅核显下 NVIDIA、Intel、AMD 的角色→后端→动作映射。
- App 版本 2.3.373 / build 519；传感器驱动 5.9.2。

## 2.3.372（2026-12-22）

- 自更新下载新增国内镜像并发测速选路：`UpdateMirrorPolicy` 内置 7 个 GitHub 镜像前缀，支持环境变量覆盖；下载前并发探测定速排序，直连在最快镜像 115% 以内优先直连，当前线路失败 / 校验失败自动换线，保留大小与 SHA256 校验；实测 2.3.371 DMG 自动选中 `gh.monlor.com`，11.71 秒下完 37.8 MB（约 3.2 MB/s）且校验通过。
- 一键诊断包统一为桌面上单个 `<机型诊断包>-<时间>.zip`，包内按 `诊断报告/`、`适配探针/`、`页面截图/`、`EFI/`、`日志/` 分类存放；适配探针改为临时目录输出并随包清理，同时清理旧版桌面遗留探针临时文件；`doctor profile` 兼容 `诊断报告/machine.json` 与旧版结构。
- 取消白苹果自动隐藏驱动更新：驱动更新页默认显示，旧版被自动隐藏的用户一次性恢复；`nvidia` 路由统一进入 `NvidiaView`，白苹果仅隐藏黑苹果专属传感器驱动卡（AlienwareFanEC）。
- 验证：全量单测（`UpdateMirrorPolicyTests` 15 项）通过、`cli_smoke.sh` 12/12、双架构 fast / release 构建与 DMG 校验、诊断包结构 / 机型档案解析实测、白苹果模拟渲染与侧栏恢复实测通过。
- App 版本 2.3.372 / build 518；传感器驱动保持 5.9.1。

## 2.3.371（2026-12-22）

- 统一显卡驱动中心：新增 `GPUDriverCenterModel` / `DriverUpgradeCenter`，统一独显直连与混合模式下 NVIDIA NullMoth、Intel 核显（原生 / WhateverXe）、AMD 独显（内置 / NootRX / 不支持）与 AMD APU 核显 NootedRed 的检测、状态和升级动作；支持合并多卡、集中检查、顺序集中升级与 `register(provider:)` 扩展；NootedRed 下载安装逻辑抽为共用入口；新增 CLI `drivers` / `drivers check`。
- 机型识别层：新增 `ModelMatcher` 置信度与证据链（硬证据优先、同分不认机、未命中回退）、`SensorContract` 传感器数据契约、`AdaptationReadiness` 适配状态分级；诊断包升级 machine.json v2 并附数据源映射与回归夹具。
- SMBIOS / DMI 补强：新增 `SystemIdentity` 解析 SMBIOS Type 0/1/2/3/11、占位符识别、厂商别名库 `vendor_aliases.json`、机箱形态闸门与 SMBIOS 覆盖校验；机型探测与诊断包输出整机 / 主板 / BIOS / 机箱及一致性提示。
- App 版本 2.3.371 / build 517；传感器驱动保持 5.9.1。

## 2.3.370（2026-12-22）

- 传感器驱动 5.9.1：修复 5.9 在非 Legion/MSI/Honor 机型（含 Alienware）启动时 panic。根因是 `honorHwmiProbe()` 中的 `OSDynamicCast(IOACPIPlatformDevice, o)` 通过 GOT 读取 `IOACPIPlatformDevice::metaClass`，而 5.9 的 `Info.plist` 未声明 `com.apple.iokit.IOACPIFamily` 依赖，该 GOT 槽启动早期为无效地址，触发页错误；Legion 因跳过 HWMI 分支未受影响。
- 5.9.1 改为先用 `IOService` 取对象，再用 `metaCast("IOACPIPlatformDevice")` 运行时类名判断，并在 `build-merged.sh` / `Info.plist` 补充 `com.apple.iokit.IOACPIFamily 1.4` 依赖；不再引用 IOACPI 静态元类数据符号。重建产物 MD5 `02ec769b38057100795e4b4d7f20ec96`。
- 本机 Alienware M15R6 实测：EFI 写入 5.9.1（5.7 已备份在 `EFI/OC/Backups/MacButler-2026-12-22T00-16-52Z`）后重启成功；`kmutil showloaded` 显示 `AlienwareFanEC (5.9.1)`，无新增 panic；`FanBackend=AlienwareEC`，双风扇转速正常，CPU 温度 / 频率 / 功耗与 GPU 温度均有读数。
- App 版本 2.3.370 / build 516。

## 2.3.369（2026-12-22）

- 按已修好的 MacBook Pro 15-inch, 2016（MacBookPro13,3）白苹果路径收口 MacBook Air M1（MacBookAir10,1）：原装 Mac 直接采信原装 hw.model 命中机库档案（+130 高置信度），不再走硬件指纹推断；未收录白苹果保持 UNKNOWN 并注明原因；ModelDetection 来源 / 依据如实写「原装 Mac hw.model 直报」，诊断 21 号文件 SMBIOS 对白苹果标「可信」。
- 新增 BatteryCapacityRules：AppleSmartBattery 满充 / 设计容量统一归一到 mAh（MaxCapacity ≤100 且 DesignCapacity >100 时改用 AppleRawMaxCapacity → BatteryData.FullChargeCapacity / FccComp1 / FccComp2；电量优先 StateOfCharge，CurrentCapacity ≤100 按百分比）；按诊断包实测 3725/4382 → 健康度 85%（原 2%）。
- 新增 WhiteMacFanPolicy：白苹果 hw.model 命中档案且 fanCount=0 时统一「不适用（无风扇 · 被动散热）」——概览风扇卡、性能模式页、能力矩阵 / doctor、CLI status / sensors、诊断包 00 摘要 / machine.json / 33 风扇适配均不再显示「不可用 / 未发现风扇通道」。
- MacBookAir10,1 档案对齐实测：gpuHints 改为 ["Apple GPU", "Apple M1"]、batteryWh [60, 75]、cpuTemp 说明按实测 38 个键修正。
- 验证：全量单测（新增电池规则 17 项 + 机型档案 127 项断言）、字阶 / 字体 / 资源检查通过；双架构 release 构建 + DMG 校验；本机以 MACBUTLER_FAKE_PLATFORM=applesilicon / MACBUTLER_FAKE_HWMODEL=MacBookAir10,1 回归 CLI / 诊断包 / 概览快照。M1 真机电池与温度实时读数待机主复测；Apple Silicon 频率 / 功耗曲线本次未改。

## 2.3.368（2026-12-21）

- 概览 CPU 卡「封装功耗」改回「功耗曲线」；实时监控副标题改为「CPU 整颗功耗 · 来源」，界面不再出现「封装功耗」术语；规范 3.2 同步（含数据源量纲、只读/可写文案条款）。
- 传感器驱动 5.9：新增 Intel MSR 数字温度计（IA32_THERM_STATUS）经 `kern.mbcputemp` 暴露，SMC 无 TC* 键时兜底；Legion 曲线校验放宽（不再要求 cur 稳定/单调/固定 127）并在手动前解锁 `0xC4AB`、自动写回；新增 Honor HWMI（ACPI WMI `0x0802`）只读双风扇转速兜底。
- 新增 Y7000P 2022 档案（i7-12700H + RTX 3050 + 80Wh + 15.3″），修复被误判为 Alienware X17 R2 的问题；新增 MacBook Air (M1, 2020) 档案，白苹果直接采信 hw.model 识别，不再显示「未识别机型」。
- Apple Silicon 电池健康度修复：顶层 MaxCapacity 为百分比时改用 AppleRawMaxCapacity / DesignCapacity（实测口径 3725/4382 = 85%，原为 2%）。
- 验证：全量单测、字阶检查、`cli_smoke.sh` 12/12、双架构 release 构建、`codesign --strict` 通过；kext 5.9 构建通过。Legion 解锁后五档/手动、Honor HWMI 转速、MSR 温度/功耗在目标实机的读数未实机验证，待机主更新后复测。

## 2.3.367（2026-12-21）

- 概览顶部内存胶囊格式改为「DDR 代数 + 容量」（如 `DDR4 32G`），不再显示频率。
- 机型状态栏胶囊默认单行：宽度不足时先隐藏 macOS 版本、再隐藏内存容量，CPU / 显卡型号不参与优先隐藏；都隐藏后仍排不下才折成两行。
- 一键生成诊断包：已识别机型直接生成「型号诊断包-时间.zip」到桌面；未识别机型先弹窗填写电脑型号再生成；设置页、反馈窗口、适配弹窗统一规则。

## 2.3.366（2026-12-21）

- 新增华擎 X99 Taichi（Xeon E5-2696 v4 + Radeon VII）机型档案（Radeon VII + 2696 + 27 英寸级屏指纹锁定），不再显示「未收录机型」。
- 传感器驱动 5.8：新增 Nuvoton NCT6791D SuperIO 风扇后端（backend 10，5 路转速 + 5 路 PWM 手动，写前备份 / 回读校验 / 失败整批还原 / 租约超时回自动）；新增 Intel MSR 遥测直读 CPU 频率（APERF/MPERF）与封装功耗（RAPL），经 `kern.mbcpufreq` / `kern.mbcpupower` / `kern.mbmsrvalid` 提供给 App，新增 `KextMSRProbe` 接入传感器链路与「驱动直读」标注。
- 系统负载 / 内核计数器每核编号按字形宽度碰撞检测，间距不足自动跳号，修复 44 线程（1–44）编号重叠。
- GPU 恒报 0 的温度 / 功耗过滤为不可用，不再显示 0°C / 0.0 W / 0 W 上限（Radeon VII）。
- 测试补充 X99 档案与匹配策略断言；README / 规范 / 台账同步。NCT6791D 写入与 MSR 读数未在 E5 实机验证。

## 2.3.365（2026-12-21）

- 全量 UI / 文案走查优化（14 个源码文件）：侧栏分组计数改为形状（1 圆/2 叉/3 三角/4 方/5 五角星/6 六芒星）；概览 GPU 空闲态/封装功耗/瓦数空格/低健康电池标注；灯光整机熄灭态隐藏效果与持续时间控件、关闭与档位切换回执统一「整机灯光已关闭」并同步开关态；实时监控时间窗口/交换未使用/网络副标题两行；手机互联悬浮小窗与连接态文案；一键诊断导流说明；上游发布说明英文标注；菜单栏设置底栏按改动显示；清理页 ≥ 授权说明与自动清理已关闭；性能模式「保护阈值」、负载均值分隔符与 QQ 群号。
- 规范升级 2.9：新增 §6.2 全量走查细则 15 条、验收清单 4 条、变更台账 2.9 条目。H1 标语按要求保持不变。
- 用户反馈补修：实时监控内存卡取消悬停「内存规格」浮层，规格上移到概览顶部胶囊「DDR4 3200 MHz 32 GB」；电池「已接电源」去掉不准确的适配器瓦数（不再显示「· 60 W」，tooltip 去掉「适配器额定」）；系统负载/内核计数器 1–16 编号独占 20pt 文字带不与竖条重叠。
- 实测补修：系统负载卡指标名改为「负载均值」避免「 / 」分隔后被截断；灯光关闭时取消在途下发并停彩虹动画，熄灭态异步回执统一写「整机灯光已关闭。」。
- 测试脚本 `App/Tests/cli_smoke.sh`：修正两条过期断言（CPU 输出「逻辑核心」而非「线程」；kext 加载/EFI 版本改为逐行比对），实测 12/12 通过。
- 验证：字阶/字体/资源检查通过，`App/build.sh` 双架构通过，`codesign --strict` 通过，全量单测通过（0 失败）；已安装 2.3.365/511 到本机并重启逐页实测（概览、监控、灯光关闭/恢复、诊断、驱动、手机互联、性能模式、清理、设置）。

## 2.3.364（2026-12-21）

- 传感器驱动更新提示：概览横幅与启动弹窗新增「忽略更新」（只忽略当前内置版本，App 升级后自动恢复；驱动更新页卡片内可「恢复提示」）。
- 点「更新」/「去驱动更新」直接进入驱动更新页并滚动到「传感器驱动」卡片、短暂高亮。
- 实时监控内存占用卡悬停浮层：移至整页最上层并改为不透明底色，不再被温度曲线压住。
- 顶栏右上角原刷新图标改为「复制当前页面截图到剪贴板」（相机图标，截取 App 当前窗口，PNG/TIFF 写入剪贴板，成功后图标变对勾并提示）。
- 操作说明书中英文与 UI 文案规范同步；验证：全量单测通过，fast x86_64 构建 2.3.364/510，三项改动均以真实窗口截图/剪贴板回读验证。

- 荣耀 MagicBook 14 Pro 2023 风扇适配：AlienwareFanEC.kext 5.6 新增 HonorEC 后端（backend=8，ITE IT5570 扩展 EC RAM 0x0A00/0x0A02 转速，自动探测 0x0A18/0x0A19 档位与 0x0D20/0x0A0E 目标转速两套协议，写前备份/回读校验/失败还原/自动还原）；App 接通 backend 8，诊断包新增荣耀专段与 `fan.kextDebug`。
- 原装 Intel Mac 风扇授权修复：免密规则安装脚本 visudo 路径由 `/usr/bin/visudo` 改为 `/usr/sbin/visudo`（含 `command -v visudo` 兜底）；单次操作直接走系统管理员授权完成，不再被规则安装结果拦死。
- 华硕天选 6 Pro 酷睿版（FX608JM，i7-14650HX + RTX 5060）机型适配：新增机型档案（主板 1043:1084 唯一锁定，ModelCatalog 显示名「华硕天选 6 Pro 酷睿版」）；AlienwareFanEC.kext 5.7 新增 ASUS WMI 后端（backend=9，经 ATKD PNP0C14 的 WMxx 方法：DSTS 0x00110013/14 读双风扇转速 ×100 rpm，DEVS 0x00110024/25 写双路 8 点曲线，切回自动/租约超时/卸载时还原原性能模式，写入失败立即交还并停写）；App 接通 backend 9（五档/逐路手动）；诊断包新增 `FanAsusProbe / FanAsusRegs / FanAsusCtl` 与 ASUS 探针段。协议依据 G-Helper / AsusSMC 公开实现，未在 FX608JM 实机验证。
- 顺带修正荣耀档案仍标「未适配」导致跳过风扇 kext 装载检查的问题。
- 验证：全量单测通过；kext 5.7 合并构建通过（MD5 `bc20b669fdc2d2a9dfbc2e1a67a645ca`）；App fast x86_64 构建通过。

## 2.3.363（2026-12-21）

- 修复联想拯救者 Y7000P 2020H 显示「未收录机型」：`ModelCatalog` 补入 `Y7000P2020H` 与 `MAGICBOOK14PRO2023`。
- AlienwareFanEC.kext 5.5（MD5 `7efeb738486b9e675f57d33dee756cdc`）：IT8227 EC 改用 `0x4E/0x4F` 端口窗口访问（索引 `0x10/0x11/0x12`），`0xFE00D400` MMIO 仅兜底；写入后经 1–6 号转速寄存器回读；探测失败保持只读并标记 `LenovoLegionEC-unavailable`，不回落旧 Alienware / MSI / ThinkPad 通道。
- 荣耀 MagicBook 14 Pro 2023：仅做机型识别与只读提示（IT5570 写入协议未公开，不盲写 EC）。
- 实时监控内存卡片悬停浮层：卡片原尺寸，悬停显示 DDR 类型、标称频率、运行频率、通道；读不到显示「不可用」；修正 SMBIOS Type17 Configured Memory Clock Speed 偏移为 `0x20`。
- 诊断包新增 `33-风扇适配.json`（schema `macbutler.fan-adapt.v1`）。
- 已上线机型风扇参数隔离：新增 `App/Tests/Fixtures/model_fan_snapshot.json` 快照单测，改动已上线机型曲线会直接失败。
- 验证：全量单测通过；kext 5.5 编译签名通过；2.3.363/509 release 构建、DMG 校验通过（包内附 `更新说明-2.3.363.md`）。Y7000P 写入与 MagicBook 只读判定待对应实机复测。

## 2.3.362（2026-12-21）

- 戴尔 Inspiron 15-5568：修复菜单栏弹窗重影 / 字体变大（恢复 13/15/13pt 字号层级，顶部对齐，监听 `preferredContentSize` 动态调整高度，去掉残留文字的展开动画，未就绪超 5 项卡片内滚动）。
- AlienwareFanEC.kext 5.4（MD5 `a6dcd67aabe614ac5eb17c75b1ced6f4`）：Dell SMM（backend=4）接入 `SET_FAN (0x01a3)`，支持 low / high / auto 三态，写入后 `GET_FAN` 回读校验，失败立即交还 BIOS 自动并上报 `FanError`。
- 性能模式页对 5568 显示五档 + 逐路手动：五档与占空比按「>50% → 高速，否则低速」映射到低 2500 / 高 4900 rpm；60 秒租约超时或卸载自动交还 BIOS。
- 原装 Intel Mac：修复手动调速报「固件未接受写入」——`F*Md` 不可写而 `FS!` 可写时，先置对应风扇位再写 `F*Tg`，失败或回读超时恢复原 `FS!` 掩码；白苹果开放五档 UI 与两路独立滑块；首次授权仅写窄范围 `/etc/sudoers.d/macbutler-fan-smc`。
- 验证：全量单测通过；kext 5.4 编译签名通过；2.3.362/508 fast x86_64 构建通过。5568 SMM 写入与白苹果 `FS!` 写入待用户实机复测。

## 2.3.361（2026-12-21）

- AlienwareFanEC.kext 5.3：联想拯救者 Y7000P 2020H 的风扇通道从只读升级为可写五档/逐路手动（新增 backend=7）。启动时先只读备份原 10 点风扇曲线并做合法性校验，通过后再建立读写映射；手动模式保留原温度阈值与加减速参数，只改双风扇 speed1/speed2（按 6500 RPM 折算档位，下限 1000 RPM），写后逐字节回读校验；校验失败立即恢复原曲线并退回自动，切回自动/租约超时/卸载时原样写回备份。曲线校验不通过仍保留 backend=6 只读转速兜底，不写 EC。
- App 侧接通 backend=7：`FanChannel` 识别为 Lenovo Legion EC（五档/手动）并可控制，`FanECBridge` 开放 FMod/F*Tg 写入，`KextConsistency` / 诊断导出 / 机型档案同步为可写口径；五档 UI 复用现有性能模式五档曲线（静音/冷静/均衡/性能/全速），双风扇按同一档位写入，也可逐路给不同占空比。
- 台式机保持现有口径：Z690（NCT6687D）与戴尔 T5810 同款行式风扇 UI，按实际风扇路数（Z690 F0/F1/F4 三路、T5810 四路）提供五档自动曲线与逐路手动调速。
- MagicBook 14 Pro 2023 暂未开放风扇控制：公开资料仅有 Linux `honor-fmi` 通过 ACPI `GFNS` 只读两路转速，未找到 IT5570 风扇写入协议，也没有 nbfc 配置；继续只做机型识别与只读提示，不盲写 EC。
- 验证：全量单测通过（ModelProfileDataTests 46 项、PlatformInfoTests 157 项）；kext 5.3 编译与签名通过（MD5 `6fc93f9f2f022ee64706aa6b386be266`）；fast x86_64 构建 2.3.361/507 通过。Y7000P 五档写入与 MagicBook 控制均待对应实机复测。

## 2.3.360（2026-12-21）

- 新增两个用户诊断包机型档案：联想拯救者 Y7000P 2020H（子系统 `17AA:3FA8`）与荣耀 MagicBook 14 Pro 2023（子系统 `1EE7:203A`），解决显示 UNKNOWN。
- AlienwareFanEC.kext 5.2：按 LenovoLegionLinux EFCN / IT8227 v0 寄存器表新增 Lenovo Legion 只读风扇后端（backend=6）：EC RAM `0xFE00D400` → EC `0xC400`，双风扇转速读 `0xC5E0/0xC5E2`；仅 ITE 芯片 ID=0x8227、EC 0x62/0x66 在位、只读映射与数值校验通过才启用，不写 EC，暂不开放调速。
- App 侧统一 backend=6 只读口径：`FanECBridge` 不暴露 AFWg/不写入，`FanChannelRules.ecCanControl` 排除 6，`FanChannel` / `KextConsistency` / 诊断导出增加 Lenovo Legion 只读通道。
- MagicBook IT5570 只做机型识别与如实提示：性能模式只读卡在未识别 EC 时不再误写「已读取风扇转速」。
- 合并 2.3.359：调色板只切换主题包（移除强调色）；修复驱动更新页下滑卡顿（去掉整层滚动遮罩、窗口 min/max 锁档、不再争抢 `.resizable`、标题栏自检修正、日期格式器复用）。
- 验证：全量单测、ModelProfileDataTests 45 项、PlatformInfoTests 156 项通过；kext 5.2 编译与签名通过；fast x86_64 构建 2.3.360/506 通过。Y7000P 转速后端与 MagicBook EC 通道待用户机复测。

## 2.3.359（2026-12-21）

- 调色板只切换主题包：移除「经典」下的强调色标题与六个强调色按钮，浮层仅保留外观三态与经典 / 粉色 / 黑蓝主题包；底部说明同步更新。
- 修复驱动更新长页下滑周期性卡顿：
  - 去掉滚动视图整层的 `.mask` 渐变遮罩（滚动每帧整层离屏合成，长页掉帧）。
  - 不再与 SwiftUI 争抢 `.resizable`：SwiftUI 每次场景更新都会把 `.resizable` 加回，旧看门狗每秒摘一次导致每秒一次窗口属性/布局重排；改为保留 `.resizable`、把 `minSize`/`maxSize` 同时锁到当前目标档位（1180/1060 × 812），并在侧栏切换时先更新尺寸锁再 `setFrame`。
  - 标题栏自检忽略隐藏标题用的 `NSTextField`，不再把 AppKit 自带的标题文本视图误判成玻璃层、每秒清理重建。
  - 驱动页日期格式器改为静态复用，避免每秒刷新时反复创建。
- 含 2.3.358 全部改动（主题包、收起侧栏、已是最新、应用管理、清理垃圾、搜索、Dell 5568 修复与 kext 5.1）。
- 验证：SwiftUI 周期刷新窗口探针实测修复前 `.resizable` 每次被 SwiftUI 加回、修复后 3.6 秒内 0 次窗口重排；单测与 fast/release 构建通过。更新说明见 `docs/更新说明-2.3.359.md`。

## 2.3.358（2026-12-21）

- 调色板改为主题包：新增「经典 / 粉色 / 黑蓝」三套整窗配色，切换持久化；粉色固定浅色、黑蓝固定深色，经典保留原强调色选择。`ThemePack` + `ThemePackColors` 驱动 `DS` 全部表面/文字令牌动态取色。
- 修复收起左侧工具栏错位：根视图固定 `topLeading`，`WindowAccessor` 同步登记主窗口，`applyWindowFrame` 带主窗口兜底与 0.35 秒后宽度复核。
- 「已是最新」状态去掉括号版本号（关于页与 CLI）。
- 应用管理：扫描逻辑抽为 `AppScanner`，Info.plist 读不到时保留 `.app`，目录枚举失败用 `find` 兜底并显示错误；`.onAppear` + `.task` 双触发。
- 清理垃圾：内存同步初始化读数；`host_statistics64` 失败退回 32 位 `host_statistics`；进程采样失败退回 `/bin/ps`。
- 侧栏搜索：结果改为实时计算，修复输入「备份」显示没有匹配项。
- 包含 2.3.357 Dell 5568 修复与 kext 5.1；版本 2.3.358 / 504。更新说明见 `docs/更新说明-2.3.358.md`；效果图 `docs/效果图/2.3.358-*.png`。

## 2.3.357（2026-12-21）

- 修复 Dell 5568 反馈：AlienwareFanEC.kext 已加载且传感器驱动页显示正常，一键诊断却误报「当前 kext 未加载」。新增 `FanDiagnosisRules`：区分「kext 未加载」与「kext 已加载但本机通道只读（Dell SMM i8k / 未识别 EC）」，风扇读取、风扇曲线/手动转速、性能模式三项文案与诊断建议统一改为「已加载 · 通道只读」。
- 修复 Dell SMM 偶发 0 rpm：AlienwareFanEC.kext 升至 5.1，`pollDellSMM` 对 GET_SPEED 返回 0 原地重试 3 次，SMM 调用瞬时失败保留上次有效值，连续 4 个轮询周期（约 12 秒）为 0 才认定为真实停转；App 侧 `FanProbe` 对 Dell SMM 通道增加 12 秒非零保持兜底（兼容旧版 kext 4.9）。
- 单测新增 `FanDiagnosisRules` 10 项断言；全量单测通过；kext 5.1 编译通过（MD5 `69e0e0c5f45fabc7072ae813d0d6f558`），x86_64 fast 构建 2.3.357 / 503 通过。更新说明见 `docs/更新说明-2.3.357.md`。

## 2.3.356（2026-12-21）

- 微星 MAG Z690 TOMAHAWK 风扇适配升级：AlienwareFanEC.kext 5.0 支持 NCT6687D F0–F4 五通道 RPM/PWM；Z690 的 F0/F1/F4 三路全部显示，支持五档自动曲线与逐路手动占空比（20–100%），写入后逐路回读校验，失败整批回退固件自动。
- Z690 性能模式页改为与戴尔 T5810 相同的风扇行格式：上方五档自动曲线 + 下方每路 − / 10 格条 / +、「应用」「自动」。
- 扩展多通道桥接与 CLI：F2..F4 的 Tg/Ac/Mn/Mx 全部接入；`fan ec <d0>..<d4> <mode>` 支持五路写入，旧两路命令保持兼容。
- 效果图预览模式禁止启动温度闭环/写本机 EC，避免预览误写真实硬件。
- 更新说明见 `docs/更新说明-2.3.356.md`。

## 2.3.355（2026-12-21）

- 新增微星 MAG Z690 TOMAHAWK WIFI DDR4 机型识别：`Z690TOMAHAWK` 档案 + 主板 PCI 子系统 ID 指纹（`1462:7D31`，MSI MS-7D31），解决 OpenCore 覆盖 SMBIOS 后显示「未收录机型」。
- 标准 AppleSMC 只读通道按真实通道展示全部风扇（Z690 为 F0/F1/F4 三路：CPU 风扇 / 系统风扇 / 辅助风扇 2），不再误标 GPU 风扇或虚构通道；只读机型不再误套 Dell EC 提示。
- 明确多风扇口径：集线器/串联风扇共用一路转速，显卡多风扇由显卡统一调速，系统不虚构逐把通道。
- 含 2.3.354 改动（白苹果 F*Tg 手动调速、告警横幅主题跟随、T5810 风扇行按钮防遮挡）。

## 2.3.354（2026-12-21）

- 白苹果性能模式风扇：F*Tg 可写即可手动调速（缺可写 F*Md 模式键时走仅目标键写入路径，不碰模式键）；回读确认 F*Tg，支持「应用」与「自动」（写回进入手动前的固件目标）；`SMCFanWriteAck.waitForTargetOnly` 与单测补齐。
- 告警横幅 / 清理回显卡片显式跟随 App 主题外观（`ThemeMode.nsAppearance` + `preferredColorScheme`），不再在深色 App 上弹白底卡片。
- 戴尔 T5810 风扇行布局：− / +、「应用」「自动」按钮 `fixedSize` 不被滑条挤压遮挡；「交还自动」改名「自动」。
- 规范升至 2.8。

## 2.3.353（2026-12-21）

- 戴尔 Precision Tower 5810 四路风扇改名：界面按真实通道 F0/F2/F3/F4 从上到下显示「CPU 风扇 / 前置上风扇 / 前置中风扇 / 前置下风扇」；诊断报告与诊断包 JSON 输出英文名「CPU Fan / Front Upper Fan / Front Middle Fan / Front Lower Fan」，并附带位置说明（处理器散热器集成风扇、前置三风扇组・上部/中部/下部）。
- 新增 `DellT5810FanNames` 命名表与 `PlatformInfoTests` 覆盖（中英文名、位置、通道顺序与机型判定）；规范升至 2.7，补充 T5810 风扇命名条款。

## 2.3.352（2026-12-21）

- 侧栏品牌区上移：展开态取消额外的 34pt 上留白，品牌行从安全区顶开始（logo 中心 ≈78pt），与右侧页头「一键诊断/系统概览」标题块高度对齐；收起态 logo 行高 36pt 上留 8pt，中心同为 ≈78pt。
- 规范升至 2.6，更新侧栏品牌与页头基线对齐细则。

## 2.3.351（2026-12-21）

- 收起侧栏图标间距放宽：条目高 32→34、组内间距 2→6、分组间距 12→14，选中胶囊 56×34 居中。
- 收起侧栏导航图标列在「品牌 logo — 底部状态点」之间垂直居中；收起态 logo 上留白 34→4、行高 52→36，消除上方大块空白。
- 红绿灯对齐 QQ / 系统标准：三颗均点亮（解除绿灯禁用），标准 12pt 圆点 / 20pt 中心距 / 左侧 8pt 边距；点击绿灯切换展开/收起侧栏（1180 ↔ 1060）。
- 规范升至 2.5，补充收起侧栏排布与红绿灯细则。

## 2.3.350（2026-12-21）

- 侧栏品牌组与底部 AppleSMC 状态展开态居中；收起侧栏绿点上移不贴底。
- 收起侧栏宽 80pt（窗口 1060×836），三颗红绿灯取消左移、完整落在收起栏内。
- 概览页 CPU 固定 228pt，其余三排底卡等高三等分；系统负载不再独自拉高。
- 顶栏调色板按钮改线框 `paintpalette` 15pt Medium。
- 一键诊断每条默认只显示状态点+标题+状态胶囊+箭头；摘要/备注/底层通道点击箭头才展开，箭头固定最右列。
- 设置页：关于卡右侧合并「版本状态 + 检查更新」，删除「复制版本信息」及搜索项；免责声明移到设置页最底部。
- UI 规范升至 2.4，新增 §6.1 页面级布局硬性细则。

## 2.3.349（2026-12-21）

- 启动驱动异常提醒：检测到传感器驱动旧版 / EFI 漂移 / 待重启 / 未加载等异常时优先弹窗，展示 4.8 → 4.9 版本对比，可直达驱动更新页；不自动改 EFI。
- 一键诊断页重建字阶：行标题 15 Semibold、摘要 13 Regular、分组 13 Semibold、状态胶囊 13 Medium，行距放宽，解决整页 15pt 无主次。
- 侧栏品牌字号 15→20 Semibold，搜索框占位改「搜索功能」、⌘K 13pt，不再截断。
- 新增调色板浮层：外观 跟随系统/浅色/深色 + 6 种主题色（系统蓝/石墨/紫/绿/橙/粉），即时换色并持久化，状态色与数据色不变。
- 字体审计：主窗口无 <13pt 文本；记录 18 处 minimumScaleFactor 与独立灯光窗口 103 处旧 FXFont 小字的后续迁移方案。

## 2.3.348（2026-12-21）

- 菜单栏左键面板压缩行距与卡片边距，上限 620→980pt；21 项全选时约 909pt 一屏显示完，不再需要手动滚动；行标签列 84→96pt，磁盘读取速度不再省略。
- 机器名右侧「控制面板」按钮修复：关闭浮层并跳转主窗口「控制面板」页；右键面板与空状态入口复用同一流程。
- 顶栏右上角图标间距收紧为 4pt，顺序与功能不变。
- 全量单测通过；通用二进制 2.3.348 / build 494，DMG 校验通过。

## 2.3.346（2026-12-21）

- 标准 AppleSMC 风扇控制改为每把风扇独立 − / 10 格 / + 调速：调速条横向铺满整行，「应用」「交还自动」紧随其后；应用只写这一路（F*Md=1 + F*Tg），交还自动只释放这一路（F*Md=0）。
- 同名风扇自动追加序号与通道号：Other Fan 1 (F2)、Other Fan 2 (F3)。
- 自动/交还自动后目标预览回到实际转速；新增 FanStepLogic 纯逻辑与 38 项单测。
- 全量单测 20 组 490 项通过；x86_64 release 构建 2.3.346/492。

## 2.3.345（2026-12-20）

- T5810 双显卡标题修正：`GPUProbe.displayName` 取已加速非计算卡（AMD RX 5700 XT），`NvidiaProbe.driverLoaded` 要求真实 NVIDIA 遥测；P40 24GB 计算卡不参与显卡卡片数据源。
- 顶栏按钮固定顺序：状态胶囊 → 刷新 → QQ → GitHub → 主题 → 锁 → 侧栏开关。
- 侧栏收起时红绿灯整组左移 14pt，不再被 64pt 分隔线切开；纳入 1 秒看门狗自愈。
- UI 硬性规范升至 1.5，操作说明书中英文同步。
- AMD 驱动版本对比统一取 `CFBundleVersion`（与 kmutil 同口径），修复 T5810 下载入 7.0.1/磁盘短版本 7.1.8 误报「更新待重启」。
- 全量单测通过；x86_64 release 构建 2.3.345/491。

# 更新说明 2.3.344（2026-12-20）· T5810 实测探针通过 + 诊断误报与 GPU 卡片数据源修正

## 本版改动

1. **T5810 风扇通道实测结论（2.3.342 探针）**
   - 用户回传的 `Mac管家适配探针-风扇-20261220-230748.txt/json`（2.3.342 / build 488）显示四路风扇写入全部通过：F0 CPU Fan 1939 → 4246 rpm、F2 1826 → 5055 rpm、F3 1832 → 4959 rpm、F4 1821 → 5124 rpm，回读 `F*Md=1`、`F*Tg` 与目标一致，探针结束后四路均成功写回 `F*Md=0` 交还自动。
   - 说明 2.3.340 的异步回读确认修复对 T5810 有效，四路风扇控制已可用，无需再改写入协议。

2. **诊断包误报「风扇通道不可写」修复**
   - 旧诊断建议只看 `FanChannelInfo.canControl`：标准 AppleSMC 的 `canControl` 字段只表示 EC 闭环通道，导致 T5810 虽然标准 `F*Md/F*Tg` 可写、探针 4/4 通过，`00-反馈摘要.txt` 和 `machine.json` 仍给出「风扇通道不可写：标准 AppleSMC → EC 在位但通道未识别」的错误建议。
   - 新增纯逻辑 `FanChannelRules.channelWritable(ecCanControl:isAppleSMC:standardSMCWritable:)`：EC 闭环看 `ecCanControl`，标准 AppleSMC 看 `GenericSMCFan.hasWritableControl`。
   - 诊断建议、`20-风扇探针.json`、`machine.json` 的 `fanChannel.canControl` 与 `fan.channel.canControl`、以及「一键生成诊断包」里的风扇适配探针文本/JSON 统一改用该口径。T5810 上现在显示「标准 AppleSMC · 可写」，不再给出「风扇通道不可写」建议。

3. **概览 GPU 卡片数据源与标题修正（AMD 机器被误标 NVIDIA）**
   - T5810 诊断包显示 EFI 注入了 `org.nullmoth.SMCNvidiaGPU (2.6)` 但 NullMoth NVRM 未加载（`kern.mbg*` / `kern.nvg*` 全 0）；旧版 `NvidiaProbe.driverLoaded` 只看 sysctl 键是否存在，误判 NVIDIA 驱动在线，导致概览显卡卡片标题显示 `NVIDIA GPU`、副文案显示 `仅 framebuffer，无加速器`，实际读数来自 AMD RX 5700 XT 的 IOAccelerator。
   - `NvidiaProbe.driverLoaded` 改为必须 `kern.mbgpulive` 或 `kern.nvgpulive` > 0（真正出数）才算在位；`GPUProbe.displayName` 随之回落到 IOAccelerator 选中节点，T5810 显示 `AMD Radeon`。
   - `GPUProbe.stats()` 仅在 NVIDIA 通道真正出数时合并 `NvidiaProbe.snapshot()` 补充字段，避免 AMD/Intel 机器把数据来源误标为 SMCNvidiaGPU。
   - 保留 2.3.343 的 Tesla P40 识别与计算卡过滤：优先由 AMD RX 5700 XT 提供显卡卡片数据，P40 不再触发「独显未绑定」与驱动更新提示，`显卡加速（Metal）` 状态按 AMD 加速判定为正常。
   - **双显卡温度/功耗说明（T5810 实测）**：诊断包 `09-显卡-IOAccelerator-采样1.txt` 只有 AMD 节点（`Temperature(C)=41`、`Total Power(W)=31`、`Device Utilization %=1`），`04-内核扩展.txt` 只有 `org.nullmoth.SMCNvidiaGPU (2.6)`，没有 NVRM 绑定 P40（`27-PCI设备与驱动绑定.txt` 显示 P40 仅绑定 `IONDRVFramebuffer`）；`kern.mbg*` / `kern.nvg*` 全 0。因此菜单栏面板里的显卡温度 44°C、平均功耗 31W 都是 RX 5700 XT 的读数，Tesla P40 在 macOS 下没有可用的温度/功耗数据源，无法显示真实值（本版不做假 0）。要让 P40 出温度/功耗，需要 NVRM（NullMoth）真正绑定到 P40。

4. **包含 2.3.343 / 2.3.342 全部改动**
   - Tesla P40 型号识别与计算卡过滤；MSI GE66 风扇适配（AlienwareFanEC 4.9）；白苹果一键诊断风扇显示修正；应用管理「移到废纸篓」修复；T5810 风扇异步回读确认。

## 验证

- 全量单测 19 组 447 项通过，失败 0 项；`PlatformInfoTests` 新增 4 项 `channelWritable` 断言（标准 AppleSMC 可写/只读、非 SMC 只读、EC 闭环可写）。
- 新增依据：用户 2.3.342 诊断包 `/tmp/t5810_probe/payload`（`00-反馈摘要.txt`、`01-系统概览.png`、`04-性能模式.png`、`09-显卡-IOAccelerator-采样1.txt`、`12-内核扩展与sysctl.txt`、`32-适配探针-风扇.json`）与桌面探针 TXT/JSON 实测。
- x86_64 release 构建，版本 **2.3.344 / build 490**，签名校验通过，内嵌 AlienwareFanEC 4.9。
- 本机不是 T5810 实机：本轮界面与摘要文本修正依据诊断包实证与单元测试验证，T5810 升级后需再生成一次一键诊断包确认摘要中不再出现「风扇通道不可写」、概览显卡标题为 `AMD Radeon`。

---

# 更新说明 2.3.341（2026-12-20）· 一键生成诊断包并入适配探针（全机型风扇通道）

## 本版改动

1. 「一键生成诊断包」一个按钮完成：有可写风扇通道时先运行风扇适配探针（写测试值 → 采样 6 秒 → 自动恢复固件自动），再打包诊断资料、脱敏 EFI 与截图到桌面；只读/无风扇机型自动跳过写入测试。探针结果自动合入诊断包 `32-适配探针-风扇.txt/.json`。
2. 风扇探针覆盖所有机型通道：AlienwareFanEC 多后端（Dell EC / NCT6686D / ThinkPad EC / MSI EC，FMod/F0Tg/F1Tg）与标准 AppleSMC（F*Md/F*Tg）；只读/未识别/无风扇机型记录 `no_writable_channel` 并继续导出诊断包。

## 验证

- 新增 `FanProbeRulesTests` 11 项；全量单元测试 17 组 405 项通过，失败 0 项。
- `x86_64` release 构建成功，生成 `Mac管家-2.3.341.dmg`。

---

# 更新说明 2.3.340（2026-12-20）· Dell Precision T5810 四路风扇写入修复（异步回读确认）

## 本版改动

1. **标准 AppleSMC 风扇写入改为轮询回读确认**
   - 根因：Dell Precision T5810 的 `F*Md / F*Tg` 由 VirtualSMC 的 `SMCDellSensors` 提供，写入进入队列后由后台线程约每 100ms 消费一次。旧实现写完立即回读，读到旧值 `0 / 0` 就误判“固件未接受写入”并写回自动模式，导致四路风扇无法使用。
   - 新增 `SMCFanWriteAck`：写入 `F*Md=1` 与 `F*Tg=目标转速` 后轮询回读，最长等待 1.5 秒，确认手动模式与目标转速均已生效才返回成功；超时才判失败并交还自动模式。
   - `fan smc-auto` 交还固件自动同样改为轮询确认 `F*Md` 回到 0（最长 0.6 秒），失败时如实报错。
   - 失败提示改为显示等待后的实际回读值，不再误报成 Apple Silicon 温控拒绝。

## 验证

- 新增 `SMCFanWriteAckTests` 15 项，覆盖异步延迟生效、±80 rpm 容差、超时失败、交还自动等场景。
- 全量单元测试 16 组 394 项通过，失败 0 项。
- `x86_64` release 构建成功。

## 说明

- 本机无 T5810 实机，已验证写入确认逻辑；若回读确认成功但风扇实际转速不变，说明该机型 SMM 不接受手动控制，需要改用其他控制通道并进一步采集诊断数据。

---

# 更新说明 2.3.339（2026-12-20）· Dell 5568 反馈修复：GPU 利用率 / 只读风扇 / 驱动架构识别 / 无线驱动兼容

## 本版改动

1. **Intel 核显 GPU 利用率误报 100% 修复**
   - `Device Utilization %` 等字段名已带 `%` 的数值按百分数原值处理并钳制到 0–100，只有不带 `%` 的比率值才乘 100；1% 不再被放大成 100%，菜单栏与主界面共用同一口径。

2. **只读风扇通道的能力判定与性能页统一**
   - 新增 `FanChannelRules.ecCanControl(ready:backend:)`：未识别通道与 `Dell SMM (i8k)` 只读通道均判为不可控。
   - 能力页不再把只读通道标成「风扇曲线 / 手动转速 / 性能模式可用」；`FanECBridge` 对 Dell SMM 隐藏 `AFWg` 写入入口，`FMod/F0Tg/F1Tg` 标为不可写，能力页与性能页提示一致。

3. **驱动一致性不再依赖 `lipo`，兼容性增强**
   - 新增纯 Swift `MachOArch` 解析 Mach-O 文件头，支持 thin 32/64 位与 Fat/Fat64 架构识别，不再因未安装 Xcode 命令行工具或可执行文件权限不足而整批报「无法读取架构」。
   - 文件读不到时归类为「不可读」；仅格式非法或架构不匹配才提示冲突，消除 26 条假警告。

4. **Intel 无线驱动兼容 ForbiddenItlwm 等 fork**
   - 无线诊断不再只认 `airportitlwm` 名称：综合网络控制器绑定的驱动 bundle / 类名与已加载驱动识别 `ForbiddenItlwm` 等分支，避免已加载仍提示「未加载 AirportItlwm/itlwm」。

## 验证

- 全量单元测试 15 组 379 项通过，失败 0 项（新增 `MachOArchTests` 8 项、`GPUUtilizationTests` 9 项及风扇可控规则断言）。
- `x86_64` release 构建成功；本机运行新版 `doctor export` 导出诊断包，`25-驱动一致性.txt` 中「无法读取架构」为 0 条，问题汇总为错误 0 / 警告 0 / 提示 0。

## 说明

- Intel 核显 `PerformanceStatistics` 本身不提供显卡温度、功耗、频率等键，这些项目保持「不可用 / 未就绪」是真实状态，不是读数丢失。

---

# 更新说明 2.3.338（2026-12-20）· 一键诊断包适配增强 + Dell 5568 适配 + 机型档案合并

## 本版改动

1. **一键诊断包升级为可自动分析的适配证据包**
   - 新增 `machine.json` 结构化清单（schema `macbutler.machine.v1`），汇总机型识别候选与硬件指纹、CPU / 电池 / 显示器 / USB、驱动版本、风扇通道、能力缺口、适配建议和失败项数；后续可由 `doctor profile` 直接读取，不再只靠人工翻文本。
   - 原有 23–31 项诊断章节补齐并统一进反馈摘要：
     - **23 硬件详单**：CPU 微码 / 缓存 / 特性、电池部件号与循环/健康度、显示器面板 ID 与物理尺寸。
     - **24 USB 设备清单**：按位置列出厂商/产品 ID 与名称，用于 USB 端口映射、蓝牙与无线适配（不读序列号）。
     - **25 驱动一致性与冲突**：已加载 vs 磁盘 / EFI 版本、重复版本、缺失依赖、架构不匹配、EFI config 引用核对。
     - **26 ACPI 设备与 EC 拓扑**：EC / 电池 / PCI 根桥 / SMC / 背光等设备清单，以及 ACPI 表与 config.plist 的一致性。
     - **27 PCI 设备与驱动绑定**：全量 PCI 设备及驱动绑定状态，重点标出未绑定驱动的显示 / 网络 / 多媒体 / 输入 / 无线 / 存储 / USB 设备。
     - **28 内核启动与异常摘要**：最近 15 分钟内核 error/fault 去重与分组、系统负载、panic 文件列表。
     - **29 音频与布局 ID**：HDEF / HDAS 属性、`layout-id` / `alc-layout-id`、HDA codec、AppleALC / AppleHDA 绑定。
     - **30 无线与蓝牙适配**：IO80211 控制器与驱动、PCI 无线网卡绑定、蓝牙控制器 / USB / 固件与相关补丁加载状态（不含 SSID / MAC / 已配对设备）。
     - **31 睡眠唤醒与电源**：最近 7 天 pmset 睡眠 / 唤醒 / DarkWake 统计、失败样本、慢响应驱动、`hibernatemode` 与 X86PlatformPlugin / 电池管理驱动状态。
   - `00-反馈摘要.txt` 与 `machine.json` 的适配建议统一汇总上述异常项；诊断内容继续保持只读，不修改系统设置。

2. **机型档案工具链 `doctor profile` / `--merge`**
   - `doctor profile <诊断包.zip | 已解压目录>`：从诊断包 `machine.json` 生成 schema=2 的单条机型档案草案，并输出与现有 `model_profiles.json` 的代码 / EC 固件 / 硬件指纹对比报告。
   - 新增 `doctor profile --merge <草案.json>`：默认 dry-run 预览；加 `--apply` 时先写 `.bak-<时间>` 备份，再原子写入 `model_profiles.json` 并做字节回读与 `ModelProfileStore` 解码复核，失败自动回滚。
   - 合并前校验：草案只允许 1 条、`verification=unsupported`、`curvePoints=0`、`modelCodes` 非空且无 `TBD-` 占位、硬件指纹至少一项非空；遇到重复机型代码默认拒绝，明确人工确认后可用 `--replace` 替换。

3. **Dell Inspiron 15-5568 适配（群友诊断包反馈）**
   - **只读风扇通道收口**：`Dell SMM (i8k)` 这类只读通道不再显示「静音 / 冷静 / 均衡 / 性能 / 全速」五档和自动 / 全速按钮，也不会把温度估算值标成「使用中 / 现在均衡」；改为只读说明卡，展示当前通道与驱动版本，并注明软件不写入。CPU ≥70°C 且风扇读数为 0 rpm 时显示「确认风扇是否实际转动 / 检查 BIOS 设置」警示。
   - **CLI 风扇文案同步**：只读通道 `fan telemetry` 改为输出「只读通道，未接管风扇」，标注温度值仅为估算参考，不再声称与当前档位一致。
   - **电池状态区分**：`AppleSmartBattery` 节点存在但 `BatteryInstalled=No` 时，概览显示「未检测到电池 / 未安装或已断开」，不再误报「读数中断 / 重载电池驱动」。
   - **Intel 核显显存口径修正**：新增统一 `GPUVRAMPolicy`；Intel 核显 `inUseVidMemoryBytes=0` 时回退读取 `gartUsedBytes`，显存总量补充扫描 `IOAccelerator` 的 `VRAM,totalMB`。以 Dell 5568 为例，显存从错误的 `0 MB` 修正为约 `66 / 1536 MB`；非 Intel 显卡的 0 仍保留为真实空闲。
   - 新增 `GPUVRAMPolicyTests` 7 项覆盖上述口径与异常值处理。

4. **未改动的部分**
   - 「控制面板」与「网络修复」保持原样，导航与页面均未改。
   - 本版包含 2.3.337 的全部改进：白苹果默认隐藏驱动更新页、手机互联无线连接修复、顶栏 QQ 群 / GitHub 标志、MSI GE66 11UE 识别、诊断记录 Lilu / VirtualSMC 版本等。

## 验证

- 全量单测通过：374 项（含 `GPUVRAMPolicyTests` 7 项、`ModelProfileDraftTests` 44 项），失败 0 项。
- `./App/build.sh x86_64 --dmg` release 构建与 DMG 校验通过；本机更新后回读版本 2.3.338 / Build 484，`codesign --deep --strict` 校验通过。
- 本机 CLI `macbutler status`、`fan telemetry`、`doctor export --shots` 回归正常；诊断包包含 `machine.json` 与 23–31 新章节。
- Dell 5568 适配基于群友诊断包实测数据：只读风扇通道、`BatteryInstalled=No`、`gartUsedBytes=69,685,248` / `VRAM,totalMB=1536` 均按真实读数显示。
- 已知待确认：Dell 5568 风扇转速由 BIOS SMM 返回 0，软件无法判断是物理停转、SMM 读数异常还是其他硬件问题，已在高温 0 rpm 时明确提示；仍需群友确认风扇物理状态及 Windows / Linux 读数。

---

# 更新说明 2.3.337（2026-12-20）· 白苹果适配 + 手机互联修复 + 机型识别/诊断增强

## 本版改动

1. **白苹果默认关闭「驱动更新」**
   - 白苹果（含 Intel 原装 Mac / OCLP、Apple Silicon）首次运行新版本时，自动在侧栏隐藏黑苹果专属页「驱动更新」。
   - 一次性迁移：之后仍可在侧栏编辑里手动打开，不会被反复藏回去；黑苹果侧栏不受影响。

2. **手机互联无线连接修复**
   - **mDNS 发现加重试**：实测内置 adb 刚启动时 `adb mdns services` 可能只返回表头，约 1–3 秒后才出现手机；自动发现改为多轮等待（最多约 3.6 秒），不再一次查不到就判失败。配对后的连接循环与「连接手机」都会重试。
   - **配对卡新增「连接端口（可选）」**：填手机「无线调试」页显示的 IP 端口。配对成功后依次尝试 mDNS → 手填连接端口 → 5555，覆盖 Android 11+ 无线调试随机端口与 mDNS 读不到的情况。
   - **配对卡新增「本地网络设置」**：直达系统「本地网络」隐私页，方便白苹果用户确认 Mac管家授权。
   - **内置 adb 升级**：Android Platform-Tools `37.0.1` → `37.0.3`（universal x86_64 + arm64）。
   - **诊断包手机互联段更准确**：mDNS 为空时等待两轮再写入，避免把刚启动尚未发现误报为「0 条」。

3. **顶栏恢复 QQ 群与 GitHub 标志**
   - 2.3.336 去重时移走的 QQ 群、GitHub 两个图标重新放回顶栏（采样状态胶囊左侧），点击可直接进 QQ 群或打开 GitHub 仓库。
   - 设置页反馈入口与反馈窗口内的 QQ 群 / GitHub 按钮保持不变。

4. **机型识别：MSI GE66 11UE 不再误认成 Alienware M15R6**
   - 群友反馈包（i7-11800H + UHD + RTX 3060，EC 固件 `1543EMS1.113`）此前仅凭独显 + CPU 指纹被高置信度判成 Alienware M15R6。
   - 新增 EC 固件前缀识别：从风扇桥接 kext 的 `kern.mbfanecver` 读取固件版本，`1543EMS1` 命中时优先锁定「MSI GE66 11UE」（130 分，高于指纹满分），并收录该机型档案；本机 Alienware M15R6 的识别不变。
   - 该机型 MSI EC 1543EMS1 的风扇寄存器尚未实测，本版仍保持只读不写（不强写未知 EC）。

5. **诊断报告记录 Lilu / VirtualSMC 版本**
   - 单文件诊断报告新增「引导驱动 Lilu x.y.z · VirtualSMC x.y.z」；诊断包的 00 反馈摘要「已加载的关键驱动」纳入 Lilu / VirtualSMC，后续可直接区分 Lilu 1.7.2 / 1.7.3 的反馈。

6. **未改动的部分**
   - 「控制面板」与「网络修复」保持原样，导航与页面均未改。

## 验证

- 全量单测通过：112 项 + 15 项，失败 0 项。
- 新 adb 37.0.3 实测连接真实手机 SM-S9380：mDNS 发现 `192.168.3.25:38579`、`adb connect`、`adb shell echo`、`getprop ro.product.model` 均成功；测试版手机互联页自动显示「SM-S9380 · 无线」。
- 模拟白苹果测试版界面核对：侧栏「维护」下不显示「驱动更新」，偏好写入 `sidebar.hiddenPages=nvidia`；配对卡新增输入框与「本地网络设置」按钮布局完整。
- EC 固件识别实测：`MACBUTLER_FAKE_ECFW=1543EMS1.113 macbutler model` 输出「MSI GE66 11UE · 高置信度」（候选 GE6611UE 130 分、M15R6 100 分）；不注入假固件时本机仍识别为「Alienware M15R6 · 高置信度」。
- `./App/build.sh x86_64 --dmg` release 构建与 DMG 校验通过；本机更新回读版本 2.3.337 / Build 483，`codesign --deep --strict` 校验通过。

---

# 更新说明 2.3.336（2026-12-20）· 概览留白修复 + 反馈简化 + 一键生成诊断包

## 本版改动

1. **系统概览底部留白修复**
   - 最后一行「系统负载」卡片改为弹性填充，窗口底部的剩余空间由卡片的负载柱状图吸收，不再在页面底部留出一大块空白。
   - 「16 线程」统一改为「16 逻辑核心」。

2. **反馈窗口简化**
   - 去掉顶部「我要反馈 / 社区问题」双标签和「类型」选择，改为单页表单。
   - 表单只保留「一句话描述（必填）」「具体情况（可选）」「附件（截图、日志、崩溃文件）」；附件按钮统一为「添加附件」，支持拖拽。
   - 诊断摘要收成一行「自动附带诊断摘要」，保留开关与「查看」展开。
   - 底部新增 **「一键生成诊断包」**：直接生成包含脱敏 EFI 与关键页面截图的诊断包到桌面，并打开所在文件夹，无需先勾选项。
   - 社区已知问题入口保留在窗口右上角「先看看已知问题 →」。

3. **设置页反馈入口精简**
   - 反馈卡改为单行入口：标题「遇到问题？」，主按钮「一键生成诊断包」，次按钮「反馈问题」。
   - 不再在卡片上放 EFI / 截图复选框和长段说明，导出时固定包含脱敏 EFI 与关键页面截图。

4. **顶栏去重**
   - 移除顶栏重复的 QQ 群与 GitHub 图标；反馈和社区入口统一放在反馈窗口内。
   - 顶栏保留采样状态胶囊、刷新、主题、侧栏收合与侧栏编辑锁。

5. **未改动的部分**
   - 「控制面板」与「网络修复」保持原样，导航与页面均未改。

## 验证

- 全量单测通过：112 项 + 15 项，失败 0 项。
- `./App/build.sh x86_64 --dmg` release 构建通过。
- 实际界面截图核对：系统概览「系统负载」卡撑满窗口底部；简化反馈窗口单页布局、底部按钮完整显示。
- 一键生成诊断包已实测成功：EFI 文件夹附带 150 个文件 / 23.9 MB，`config.plist` 已脱敏（序列号 / MLB / SystemUUID / ROM → REDACTED）。
- 本机更新后回读版本 2.3.336 / Build 482，`codesign` 校验通过。
