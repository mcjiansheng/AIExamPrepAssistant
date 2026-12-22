# 满格 · 鸿蒙端（ArkTS / ArkUI）

鸿蒙原生客户端，按 `client/`（TypeScript + React + Vite 蓝本）和 `docs/设计/产品v1/`（特别是 `08-工程与服务端.md`、`10-前端设计逻辑与交互准则.md`）逐页移植。Stage 模型，API 22（HarmonyOS 6.0.2），严格模式 ArkTS，状态管理 ArkUI V2（`@ComponentV2` / `@ObservedV2` / `@Trace`）。设备类型：phone / tablet / 2in1。

已在 DevEco Studio 6.1.1 的 Pura 90 模拟器上验证登录、学习、快练、日程和助手撤销。详见[手机模拟器测试记录](../docs/实施记录/2026-12-22-鸿蒙手机模拟器测试.md)。

## 目录

```
harmony/
├── AppScope/                     应用级配置（包名 com.fullgrid.app，应用名「满格」）
├── entry/                        主模块
│   └── src/main/
│       ├── module.json5          deviceTypes、INTERNET 权限、EntryAbility
│       ├── resources/            color / string / float 资源与图标（media/ic_*.svg）
│       └── ets/
│           ├── entryability/     UIAbility，加载 pages/Index
│           ├── api/              Http.ets（rcp 封装、基地址）、Api.ets（全部接口）、Events.ets（SSE）
│           ├── common/           Format.ets（日期/时长/金额）、Strings.ets（全部文案）、Theme.ets
│           ├── model/            Types.ets（与接口合同 v1.1 对应的类型）
│           ├── store/            Stores.ets（会话、路由、断点、数据版本与失效、撤销、api 基地址）
│           ├── ui/               Kit.ets（按钮/输入/分段/步进等基础件）、Icons.ets、List.ets、
│           │                     Charts.ets、Question.ets、Blocks.ets、KnowledgeMap.ets、TaskCard.ets、Dialogs.ets
│           ├── features/         Start（开考/开始任务）、Start 与 TaskCard 联动、today/、course/、materials/、
│           │                     session/（答题页与结果）、practice/、assistant/（对话面板与卡片）、ai/（连接引导）、auth/
│           ├── shell/AppShell.ets  底部/侧边导航与页面容器
│           └── pages/            全部路由页：Today、Courses、NewCourse、CourseHome、Kp、Materials、
│                                 Focus、CoursePractice、Practice、Mistakes、Session、Result、Insight、
│                                 Schedule、Notifications、PageViewer、Chat、Me、
│                                 me/AiPages（AiModelsPage、UsagePage）、
│                                 me/PluginPages（PluginsPage、PluginDetailPage）、
│                                 me/SettingsPages（RemindersPage、IntensityPage、AppearancePage、
│                                 AssistantSettingsPage、AccountPage、DataPage、AboutPage、FeedbackPage）
├── scripts/                      资源生成脚本（Node）：tokens.mjs → color.json，icons.mjs → ic_*.svg，app_icon.mjs
└── code-linter.json5 / build-profile.json5 / oh-package.json5 / hvigor*
```

## 构建与运行

需要 DevEco Studio（项目目标 `targetSdkVersion` / `compatibleSdkVersion` 为 HarmonyOS 6.0.2 / API 22；2026-12-22 用 DevEco Studio 26.0.1.450 自带的 HarmonyOS 26.0.1 / API 26 SDK 编译通过）和随附的 `ohpm`、`hvigorw`。

1. 在英文路径下用 DevEco Studio 打开 `harmony/`，等待 Sync 完成。本机 6.1.1 的 hvigor 遇到中文工程路径会报 00306003。
2. 在设备管理器中下载 HarmonyOS 6.1.1 手机镜像并启动 Pura 90。
3. 按下文启动服务端。配置好 [DevEco 命令行环境](../docs/实施记录/2026-12-22-鸿蒙手机模拟器测试.md) 后，在 `harmony/` 目录执行以下命令。只连接一台模拟器时可以省略设备编号。

   ```sh
   ohpm install && hvigorw assembleHap -p buildMode=debug --no-daemon
   hdc rport tcp:8765 tcp:8765
   hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap
   hdc shell aa start -b com.fullgrid.app -a EntryAbility
   ```

Pura 90（API 24）实测可安装未签名的调试包。工程没有配置真机签名。

### 连接服务端

鸿蒙端只实现客户端，**没有**移植 `client/src/mock/` 演示后端，需要先启动服务端 v1：

```
python -m server.v1 --mock-model
```

模拟器通过 `hdc rport` 连接本机服务端，保留默认地址 `http://127.0.0.1:8765/api/v1` 即可。开发模式可用演示账号 `13800000000`，验证码在登录页显示。登录后可在「我的 → 数据 → 服务端地址」修改地址。

### 重新生成资源

改了设计令牌或图标清单后（见 `scripts/`）：

```
node scripts/tokens.mjs
node scripts/icons.mjs
node scripts/app_icon.mjs
```

## 已移植的功能

与 `client/` 对齐：欢迎/登录/引导、今天（简报、继续、任务列表、全部完成）、课程列表与新建（上传资料、重点、考试形式、确认整理）、课程主页（知识地图、复习状态、考试、资料、练习入口）、知识点页（讲解、掌握度、练习/复习）、资料（上传照片/文档、整理确认、页面浏览）、复习强度与日程（考试周视图、调每日时长/强度、重建、挪日期、跳过、开始）、专项练习（课程练习、模拟卷、错题本）、答题（选择/填空/计算/证明等题型、提示、看过答案、自评、批改、结果与掌握度变化）、学情（趋势、章节表、薄弱点、时间分布）、通知、对话与助手（流式回复、卡片、引用、撤销）、我的（AI 连接与模型角色、用量与限额、插件安装/权限/作用范围、提醒、强度、外观、助手记忆、账号与设备、数据导出/注销/恢复、关于与协议、反馈）。

## 与原版（`client/`）的差异

- **没有演示后端**：必须连服务端 v1。
- **主题与动效**：跟随 `appearance` 状态切换颜色；`reduce_motion` 为 `system` 时按未减少处理；动效做了简化。
- **拖拽**：日程和资料不实现拖拽；日程挪日期统一走任务弹层（与原版手机上一致）。
- **提醒**：不申请浏览器式通知权限，只保存服务端提醒设置。
- **数据导出**：导出链接显示为可复制的文本，由用户在浏览器下载（应用内没有直接下载的能力）。
- **API 模式**：原版的「演示/真实」切换改为直接填服务端地址。
- **设备信息**：时区固定上报 `Asia/Shanghai`；设备类型按断点取 phone / tablet。
- **登录**：扫码登录二维码为本地生成的占位图案（同原版）；华为一键登录未实现（原版也只有界面和接口）。
- **答题页**：不支持外接键盘快捷键和振动反馈；知识点页的助手对话改为统一走助手面板。
- **对话框**：确认框使用系统 `AlertDialog`。

## 验证状态

- 构建（`ohpm install`、`hvigorw assembleHap -p buildMode=debug --no-daemon`）：**通过**（2026-12-22，DevEco Studio 26.0.1.450，编译 SDK HarmonyOS 26.0.1.130 / API 26，`BUILD SUCCESSFUL`，产出未签名 HAP 约 4.1 MB；ArkTS 警告 13 条，为异常未显式处理与 `getContext` 已废弃，无错误）。
- 手机模拟器走查通过（DevEco Studio 6.1.1，Pura 90，HarmonyOS 6.1.1，API 24）。本机截图在 `local/证据/DevEco-20261222/`。

- 真机：**未在真机验证**（没有真机）。
- 编译期已修正的 ArkTS 严格模式问题：`Record`/`Json` 对象字面量键名改为字符串引号；与系统组件同名的自定义组件改名为 `RichTxt` / `NumStepper` / `ItemRow`；与 `CustomComponent` 同名属性改为 `dim` / `btnSize` / `txtAlign` / `barHeight` / `boxHeight` / `zoom` / `chartHeight` 等；`Course.readiness` 类型改为 `CourseReadiness { mastered, total }`；`rcp.Response.toString()` 可空判断；`ClickEffectLevel.NONE` 改为 `LIGHT`；`@Builder` 内补 `this.`。
- `harmony/` 之外未改接口、schema、依赖清单或 CI。
