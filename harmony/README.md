# 满格 · 鸿蒙端（ArkTS / ArkUI）

鸿蒙原生客户端，按 `client/`（TypeScript + React + Vite 蓝本）和 `docs/设计/产品v1/`（特别是 `08-工程与服务端.md`、`10-前端设计逻辑与交互准则.md`）逐页移植。Stage 模型，API 22（HarmonyOS 6.0.2），严格模式 ArkTS，状态管理 ArkUI V2（`@ComponentV2` / `@ObservedV2` / `@Trace`）。设备类型：phone / tablet / 2in1。

当前状态：全部页面和交互已写完，**已用本机 DevEco Studio 26.0.1.450 编译通过**（产出 `entry/build/default/outputs/default/entry-default-unsigned.hap`，未签名）；尚未在模拟器运行（缺模拟器系统镜像和签名配置）。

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

1. 用 DevEco Studio 打开 `harmony/` 目录，等待 Sync 完成（`ohpm install`）。
2. 命令行构建（第一次跑通后把实际命令替换到 `AGENTS.md`）：

   ```
   ohpm install
   hvigorw assembleHap -p buildMode=debug
   ```

   在 Git Bash 等命令行里手动构建时，需要让 DevEco 的 `tools/node`、`tools/ohpm/bin`、`tools/hvigor/bin` 在 `PATH` 中，并设置 `DEVECO_SDK_HOME` 指向 DevEco 的 `sdk` 目录（例如 `D:\DevEco\DevEco Studio\sdk`）。产物是未签名 HAP：`build-profile.json5` 没有配置 `signingConfigs`，装到模拟器或真机前要在 DevEco 里配置签名。

3. 在 DevEco 的 Device Manager 里启动手机模拟器，选择 `entry` 点 Run。

### 连接服务端

鸿蒙端只实现客户端，**没有**移植 `client/src/mock/` 演示后端，需要先启动服务端 v1：

```
python -m server.v1 --mock-model
```

应用启动后在「我的 → 数据 → 服务端地址」填写地址（默认 `http://127.0.0.1:8765/api/v1`，保存后立即生效）：

- 模拟器访问电脑上的服务端：一般是 `http://10.0.2.2:8765/api/v1`；不通时改用电脑局域网 IP。
- 真机：填电脑局域网 IP（如 `http://192.168.1.20:8765/api/v1`），服务端监听地址和电脑防火墙要放行 8765 端口。
- 开发模式演示账号 `13800000000`，随机验证码在登录页显示（同 `client/README.md`）。

`module.json5` 只申请了 `ohos.permission.INTERNET`。明文 HTTP 如果被目标 SDK 拦截，需要补网络安全配置（未验证）。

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
- 模拟器运行与截图（`local/证据/`）：**未验证**。本机 `DevEco Studio/tools/emulator` 有模拟器程序，但 `sdk/system-image` 下没有系统镜像，需要在 Device Manager 里下载；且 `build-profile.json5` 未配置签名。
- 真机：**未在真机验证**（没有真机）。
- 编译期已修正的 ArkTS 严格模式问题：`Record`/`Json` 对象字面量键名改为字符串引号；与系统组件同名的自定义组件改名为 `RichTxt` / `NumStepper` / `ItemRow`；与 `CustomComponent` 同名属性改为 `dim` / `btnSize` / `txtAlign` / `barHeight` / `boxHeight` / `zoom` / `chartHeight` 等；`Course.readiness` 类型改为 `CourseReadiness { mastered, total }`；`rcp.Response.toString()` 可空判断；`ClickEffectLevel.NONE` 改为 `LIGHT`；`@Builder` 内补 `this.`。
- `harmony/` 之外未改接口、schema、依赖清单或 CI。
