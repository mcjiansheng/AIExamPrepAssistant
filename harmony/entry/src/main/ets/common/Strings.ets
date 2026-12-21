// 全部界面文案（移植自 client/src/strings/zh-CN.ts）。标题用名词，按钮用动词，前后一致（10 第 6 节）。

class Str {
  // app
  appName: string = '满格';
  appSlogan: string = '复习到满格';
  appIntro: string = '把课件交给它，它帮你排好复习、陪你练会';

  // nav
  navToday: string = '今天';
  navCourses: string = '课程';
  navPractice: string = '练习';
  navMe: string = '我的';
  navSchedule: string = '日程';
  navAssistant: string = '助手';
  navNotifications: string = '通知';

  // action
  actionStart: string = '开始';
  actionContinue: string = '继续';
  actionDone: string = '完成';
  actionNext: string = '下一题';
  actionSubmit: string = '提交';
  actionConfirm: string = '确认';
  actionCancel: string = '取消';
  actionClose: string = '关闭';
  actionBack: string = '返回';
  actionRetry: string = '重试';
  actionUndo: string = '撤销';
  actionDelete: string = '删除';
  actionSave: string = '保存';
  actionSkip: string = '跳过';
  actionLater: string = '稍后再说';
  actionAdd: string = '添加';
  actionEdit: string = '修改';
  actionMore: string = '更多';
  actionSend: string = '发送';
  actionStop: string = '停止';
  actionOpen: string = '打开';
  actionView: string = '查看';
  actionChange: string = '改';
  actionLogin: string = '登录';
  actionLogout: string = '退出登录';
  actionUnderstood: string = '懂了';
  actionHelp: string = '求助';
  actionReport: string = '报错';
  actionFinish: string = '完成';
  actionHandIn: string = '交卷';
  actionStartQuick: string = '开始快练';
  actionAddMaterial: string = '添加资料';
  actionAddCourse: string = '新建课程';
  actionAddFocus: string = '添加原话';
  actionConnect: string = '连接';
  actionReupload: string = '重新上传';

  // 枚举文案
  kpStateNew: string = '未学';
  kpStateLearned: string = '学过';
  kpStateShaky: string = '不稳';
  kpStateMastered: string = '掌握';

  levelEmphasized: string = '强调';
  levelConflict: string = '待确认';
  levelMentioned: string = '提及';
  levelNone: string = '未提及';
  levelExcluded: string = '不考';

  modeMemory: string = '记忆';
  modeUnderstand: string = '理解';
  modeCompute: string = '计算';
  modeDesign: string = '设计';
  modeProof: string = '证明';
  modeLinked: string = '联动';
  modeMajor: string = '大题';

  qtypeSingle: string = '单选';
  qtypeFill: string = '填空';
  qtypeCalc: string = '计算';
  qtypeShort: string = '简答';
  qtypeProof: string = '证明';
  qtypeDesign: string = '设计';

  kindSlides: string = '课件';
  kindHomework: string = '作业';
  kindNotes: string = '笔记';
  kindReview: string = '复习提纲';
  kindPastPaper: string = '往年卷';
  kindPhoto: string = '照片';
  kindOther: string = '其他';

  sessionQuick: string = '快练';
  sessionKp: string = '按知识点练';
  sessionReview: string = '到期复习';
  sessionMistakes: string = '错题重做';
  sessionMock: string = '模拟卷';

  doneQuick: string = '快练完成';
  doneKp: string = '练习完成';
  doneReview: string = '复习完成';
  doneMistakes: string = '错题重做完成';
  doneMock: string = '模拟卷完成';

  taskLearn: string = '学习';
  taskPractice: string = '快练';
  taskReview: string = '复习';
  taskMock: string = '模拟卷';
  taskMistakes: string = '错题';

  intensityEasy: string = '轻松';
  intensityStandard: string = '标准';
  intensitySprint: string = '冲刺';
  intensityEasyNote: string = '复习间隔长一些，适合时间宽裕';
  intensityStandardNote: string = '按记忆规律安排';
  intensitySprintNote: string = '间隔更短，考前冲刺';

  basisTeacher: string = '老师';
  basisPastPaper: string = '往年卷';
  basisReview: string = '老师的复习材料';
  basisDefault: string = '默认';
  basisUser: string = '你设置的';

  reportWrongAnswer: string = '答案错了';
  reportWrongSolution: string = '解析错了';
  reportOutOfScope: string = '超纲';
  reportUnclear: string = '题意不清';
  reportWrongRef: string = '出处不对';

  markFull: string = '得分';
  markPartial: string = '部分';
  markNone: string = '没得分';

  featureChat: string = '对话';
  featureOrganize: string = '整理资料';
  featureGenerate: string = '出题';
  featureVerify: string = '核对';
  featureVision: string = '看图';
  featurePlugin: string = '插件';

  checkConnect: string = '连接成功';
  checkModels: string = '拉取模型列表';
  checkJson: string = '整理资料、出题';
  checkTools: string = '对话里直接操作页面';
  checkVision: string = '看图';

  themeSystem: string = '跟随系统';
  themeLight: string = '浅色';
  themeDark: string = '深色';
  motionSystem: string = '跟随系统';
  motionOn: string = '减少';
  motionOff: string = '正常';

  // today
  todayTitle: string = '今天';
  todayTasks: string = '今日任务';
  todayDone: string = '已完成';
  todayAdjust: string = '调整';
  todayAllDone: string = '今天的任务完成了';
  todayTomorrow: string = '明天';
  todayMoreQuick: string = '再练一会儿';
  todayResume: string = '继续';
  todayEmpty: string = '添加第一门课';
  todaySample: string = '看看示例课程';
  todayTimeTitle: string = '今天能学多久';
  todayMoveTomorrow: string = '挪到明天';
  todaySkip: string = '跳过';
  todayGoCourse: string = '去这门课';
  todayWhy: string = '为什么排它';

  // course
  courseList: string = '课程';
  courseHome: string = '课程主页';
  courseReadiness: string = '准备度';
  courseNext: string = '下一步';
  courseWeak: string = '薄弱处';
  courseMaterials: string = '资料';
  courseFocus: string = '老师重点';
  coursePractice: string = '本课练习';
  courseInsight: string = '学情';
  courseSettings: string = '课程设置';
  courseOrganizing: string = '整理中';
  courseWaitingAi: string = '等待连接 AI 后整理';
  courseWaitingConfirm: string = '等待确认后整理';
  courseStartOrganize: string = '开始整理';
  courseExamDate: string = '考试日期';
  courseUnknownDate: string = '还不确定';
  courseDailyCap: string = '每天给这门课的时间';
  courseAuto: string = '自动分配';
  courseColor: string = '颜色';
  courseDeleteBody: string = '资料、知识点、练习记录和对话会一起删掉，不能恢复。';
  courseNoKps: string = '还没有知识点';
  courseAddMaterialFirst: string = '先添加资料，整理好后这里会出现知识点地图';
  courseSampleTag: string = '示例';

  // map legend
  mapLegendNew: string = '未学';
  mapLegendLearned: string = '学过';
  mapLegendShaky: string = '不稳';
  mapLegendMastered: string = '掌握';
  mapLegendEmphasis: string = '老师强调';
  mapLegendExcluded: string = '不考';

  // kp
  kpTeacher: string = '老师说';
  kpHow: string = '怎么考';
  kpPages: string = '课件原页';
  kpQuiz: string = '小测';
  kpSimplify: string = '讲简单点';
  kpExample: string = '举个例子';
  kpQuizMe: string = '考考我';
  kpCompare: string = '和相邻知识点比较';
  kpMarkShaky: string = '还不熟';
  kpMarkMastered: string = '已掌握';
  kpPrev: string = '上一个';
  kpNext: string = '下一个';

  // practice
  practiceTitle: string = '练习';
  practiceQuick: string = '快练';
  practiceReview: string = '到期复习';
  practiceMistakes: string = '错题本';
  practiceMock: string = '模拟卷';
  practiceMockNote: string = '按考试形式出一整套';
  practiceHistory: string = '练习记录';
  practiceRedo: string = '再做一遍';
  practiceSimilar: string = '来一道同类的';
  practiceRemove: string = '移出错题本';
  practiceAll: string = '全部';

  // session
  sessionChecking: string = '核对中';
  sessionUnchecked: string = '未经核对';
  sessionFlagged: string = '这道题有问题，不计分';
  sessionReplaced: string = '这道题换成了新题';
  sessionFailed: string = '没出成';
  sessionPreparing: string = '出题中';
  sessionCorrect: string = '答对了';
  sessionWrong: string = '答错了';
  sessionPartial: string = '部分正确';
  sessionSelfGrade: string = '对照评分点自评';
  sessionAnswer: string = '答案';
  sessionSolution: string = '解析';
  sessionYourAnswer: string = '你的答案';
  sessionFill: string = '填写答案';
  sessionCalc: string = '最终答案（可选）';
  sessionText: string = '写下你的答案（可以不写，直接看评分点）';
  sessionHint1: string = '方向';
  sessionHint2: string = '关键一步';
  sessionHint3: string = '完整解析';
  sessionMoreHint: string = '再给一点提示';
  sessionFullSolution: string = '看完整解析';
  sessionPeekWarn: string = '看完整解析后，这道题会记为“看过答案”，答对也不计入掌握。';
  sessionStuck: string = '要不要提示？';
  sessionReportTitle: string = '这道题哪里有问题？';
  sessionReportDone: string = '已报错，这道题不计分';
  sessionTimeUp: string = '时间到';
  sessionKeepGoing: string = '继续做';
  sessionScratch: string = '草稿';
  sessionGrid: string = '题号';
  sessionExit: string = '离开（进度已保存）';
  sessionPeeked: string = '看过答案';

  // result
  resultTitle: string = '结果';
  resultScore: string = '得分';
  resultDuration: string = '用时';
  resultAccuracy: string = '正确率';
  resultChanges: string = '掌握度变化';
  resultMistakes: string = '错题';
  resultReview: string = '复盘';
  resultBackToday: string = '回到今天';
  resultReviewMistakes: string = '回看错题';

  // materials
  materialsTitle: string = '资料';
  materialsUpload: string = '添加资料';
  materialsPhoto: string = '拍照';
  materialsPhone: string = '用手机拍';
  materialsSuperseded: string = '旧版本';
  materialsWaitingAi: string = '等待连接 AI 后整理';
  materialsWaitingConfirm: string = '等待确认后整理';
  materialsKindTitle: string = '资料类型';
  materialsEmpty: string = '还没有资料';

  // focus
  focusTitle: string = '老师重点';
  focusSaid: string = '老师说的';
  focusMapped: string = '对应的知识点';
  focusMaybe: string = '可能也包括';
  focusNotFound: string = '课件里没找到';
  focusPlaceholder: string = '照原话粘贴老师说的：哪些考、哪些不考、题型是什么';
  focusFormat: string = '考试形式';
  focusDuration: string = '时长';
  focusOpenBook: string = '开卷';
  focusClosedBook: string = '闭卷';
  focusPerScore: string = '每题';
  focusCount: string = '道';
  focusConflict: string = '两句说法不一致';
  focusPick: string = '选一个';
  focusEmptySaid: string = '还没有记录老师说的话';

  // schedule
  scheduleTitle: string = '日程';
  scheduleDaily: string = '每天可用';
  scheduleIntensity: string = '复习强度';
  scheduleRebuild: string = '按现在的情况重排';
  scheduleExam: string = '考试';
  scheduleWeek: string = '查看整周';
  scheduleMoveTo: string = '挪到……';
  scheduleFree: string = '空闲';

  // insight
  insightTitle: string = '学情';
  insightTrend: string = '准备度趋势';
  insightChapters: string = '各章掌握';
  insightWeak: string = '薄弱知识点';
  insightTime: string = '学习时间';

  // assistant
  assistantTitle: string = '助手';
  assistantPlaceholder: string = '问点什么，或说说你今天的情况';
  assistantGlobal: string = '全局';
  assistantNewThread: string = '新对话';
  assistantHistory: string = '对话记录';
  assistantModel: string = '模型';
  assistantSuggestions: string = '可以这样问';
  assistantStopped: string = '已停止';
  assistantUnsent: string = '未发送';
  assistantResend: string = '重发';
  assistantUndone: string = '这次改动已撤销';
  assistantExpired: string = '已无法撤销';
  assistantAccepted: string = '已确认';
  assistantDeclined: string = '已取消';
  assistantConnectFirst: string = '连接 AI 模型';

  // ai
  aiTitle: string = 'AI 模型';
  aiStep1: string = '选一个服务商';
  aiStep2: string = '填写密钥';
  aiStep3: string = '检查连接';
  aiMore: string = '更多服务商';
  aiCustom: string = '自定义（OpenAI 兼容接口）';
  aiKeyLabel: string = '密钥';
  aiKeyHelp: string = '怎么获取密钥';
  aiPrivacy: string = '课件和对话内容会发送给你选择的服务商处理。';
  aiChecking: string = '正在检查';
  aiAddVision: string = '添加看图模型';
  aiDefaultModel: string = '默认模型';
  aiVision: string = '看图模型';
  aiOcr: string = '文字识别';
  aiSpeech: string = '语音转文字';
  aiBuiltin: string = '内置 · 免费';
  aiSpeechOff: string = '这一版暂未启用';
  aiUsage: string = '用量';
  aiLimits: string = '上限';
  aiConfirmAt: string = '单次超过这么多 token 先确认';
  aiDaily: string = '每日上限';
  aiAdvanced: string = '按角色指定';
  aiChatRole: string = '对话';
  aiOrganizeRole: string = '整理资料';
  aiGenerateRole: string = '出题与核对';
  aiVisionRole: string = '看图';
  aiBaseUrl: string = '接口地址';
  aiModelName: string = '模型名';
  aiName: string = '名称';
  aiAddProvider: string = '添加服务商';

  // auth
  authStart: string = '开始使用';
  authSample: string = '先看看示例';
  authPhone: string = '手机号';
  authCode: string = '验证码';
  authGetCode: string = '获取验证码';
  authAgree: string = '我已阅读并同意';
  authTerms: string = '《用户协议》';
  authPrivacy: string = '《隐私政策》';
  authAgreeFirst: string = '请先阅读并同意协议';
  authQr: string = '扫码登录';
  authCodeLogin: string = '验证码登录';
  authQrWaiting: string = '用手机上的满格扫一扫';
  authQrScanned: string = '已扫码，请在手机上确认';
  authQrExpired: string = '二维码已过期';
  authRefreshQr: string = '刷新';
  authGuestBanner: string = '示例模式';
  authLoginToSave: string = '登录后保存你的课程';

  // onboarding
  onboardingConnect: string = '连接 AI';
  onboardingFirstCourse: string = '建第一门课';
  onboardingSkip: string = '跳过';
  onboardingSkipAll: string = '先看看示例课程';

  // wizard
  wizardTitle: string = '新建课程';
  wizardName: string = '课程名';
  wizardNamePlaceholder: string = '例如：操作系统';
  wizardDate: string = '考试日期';
  wizardUnknown: string = '还不确定';
  wizardMaterials: string = '把资料交给我';
  wizardMaterialsNote: string = '课件、作业、笔记、复习提纲都可以';
  wizardFocus: string = '老师说的重点';
  wizardFocusNote: string = '照原话写就行';
  wizardFormat: string = '考试形式';
  wizardFormatNote: string = '题型和分值';
  wizardTime: string = '每天能给这门课多少时间';
  wizardDone: string = '正在整理，好了通知你';
  wizardEnter: string = '进入课程';

  // me
  meTitle: string = '我的';
  meWeek: string = '本周学习';
  meAi: string = 'AI 模型';
  mePlugins: string = '插件';
  meReminders: string = '提醒';
  meIntensity: string = '复习强度';
  meAppearance: string = '外观';
  meAssistant: string = '助手';
  meAccount: string = '账号与安全';
  meData: string = '数据';
  meAbout: string = '关于与协议';
  meFeedback: string = '反馈';
  meUsage: string = '用量';

  // reminders
  remDaily: string = '每日学习提醒';
  remExam: string = '考试临近';
  remJobs: string = '整理和出题完成';
  remTime: string = '提醒时间';

  // data
  dataExport: string = '导出全部数据';
  dataExporting: string = '正在打包';
  dataDownload: string = '下载';
  dataDelete: string = '注销账号';
  dataDeleteTitle: string = '注销账号？';
  dataDeleteBody: string = '7 天内重新登录可以恢复；之后会删除全部数据，包括模型密钥。';
  dataRestore: string = '撤销注销';
  dataReset: string = '重置演示数据';
  dataApi: string = '数据来源';

  // account
  accountPhone: string = '手机号';
  accountHuawei: string = '华为账号';
  accountUnbound: string = '未绑定';
  accountHuaweiNote: string = '在鸿蒙设备上可以一键绑定';
  accountDevices: string = '登录设备';
  accountCurrent: string = '本机';
  accountSignOutDevice: string = '退出';

  // state
  stateLoading: string = '正在加载';
  stateSlow: string = '还在加载，稍等一下';
  stateOffline: string = '离线，显示的是缓存内容';
  stateErrorRetry: string = '重试';

  confirmIngest(range: string): string {
    return `整理这些资料约需 ${range} token`;
  }

  courseDeleteTitle(name: string): string {
    return `删除《${name}》？`;
  }

  kpTaskStep(i: number, n: number): string {
    return `任务 ${i}/${n}`;
  }

  quickNote(n: number): string {
    return `${n} 道，按薄弱和到期挑`;
  }

  reviewNote(n: number): string {
    return n > 0 ? `今天到期 ${n} 道` : '今天没有到期的题';
  }

  mistakesNote(n: number): string {
    return n > 0 ? `${n} 道` : '还没有错题';
  }

  practiceStreak(n: number): string {
    return `做对 ${n}/2`;
  }

  unanswered(n: number): string {
    return `还有 ${n} 道没做，完成吗？`;
  }

  pagesNote(n: number): string {
    return `${n} 页`;
  }

  kpsNote(n: number): string {
    return `${n} 个知识点`;
  }

  skippedPages(pages: number[]): string {
    return `第 ${pages.join('、')} 页没读出来`;
  }

  materialDeleteTitle(name: string): string {
    return `删除《${name}》？`;
  }

  materialDeleteBody(kps: number, qs: number): string {
    return `会删掉 ${kps} 个知识点和 ${qs} 道题，不能恢复。`;
  }

  basisNote(b: string): string {
    return `依据：${b}`;
  }

  remembered(t: string): string {
    return `已记住：${t}`;
  }

  connected(name: string): string {
    return `已连接 ${name}`;
  }

  resend(n: number): string {
    return `${n} 秒后重发`;
  }

  devCode(c: string): string {
    return `开发环境验证码：${c}`;
  }

  streak(n: number): string {
    return `连续 ${n} 天`;
  }

  disabledCount(n: number): string {
    return `${n} 天`;
  }

  priceTierLabel(tier: number): string {
    if (tier === 1) return '便宜';
    if (tier === 2) return '中等';
    if (tier === 3) return '较贵';
    return '';
  }
}

export const str = new Str();

export function kpStateText(state: string): string {
  if (state === 'learned') return str.kpStateLearned;
  if (state === 'shaky') return str.kpStateShaky;
  if (state === 'mastered') return str.kpStateMastered;
  return str.kpStateNew;
}

export function levelText(level: string): string {
  if (level === 'emphasized') return str.levelEmphasized;
  if (level === 'conflict') return str.levelConflict;
  if (level === 'mentioned') return str.levelMentioned;
  if (level === 'excluded') return str.levelExcluded;
  return str.levelNone;
}

export function modeText(mode: string): string {
  if (mode === 'memory') return str.modeMemory;
  if (mode === 'understand') return str.modeUnderstand;
  if (mode === 'compute') return str.modeCompute;
  if (mode === 'design') return str.modeDesign;
  if (mode === 'proof') return str.modeProof;
  if (mode === 'linked') return str.modeLinked;
  return str.modeMajor;
}

export function qtypeText(type: string): string {
  if (type === 'single') return str.qtypeSingle;
  if (type === 'fill') return str.qtypeFill;
  if (type === 'calc') return str.qtypeCalc;
  if (type === 'short') return str.qtypeShort;
  if (type === 'proof') return str.qtypeProof;
  return str.qtypeDesign;
}

export function materialKindText(kind: string): string {
  if (kind === 'slides') return str.kindSlides;
  if (kind === 'homework') return str.kindHomework;
  if (kind === 'notes') return str.kindNotes;
  if (kind === 'review') return str.kindReview;
  if (kind === 'past_paper') return str.kindPastPaper;
  if (kind === 'photo') return str.kindPhoto;
  return str.kindOther;
}

export function sessionKindText(kind: string): string {
  if (kind === 'quick') return str.sessionQuick;
  if (kind === 'kp') return str.sessionKp;
  if (kind === 'review') return str.sessionReview;
  if (kind === 'mistakes') return str.sessionMistakes;
  return str.sessionMock;
}

export function sessionDoneText(kind: string): string {
  if (kind === 'quick') return str.doneQuick;
  if (kind === 'kp') return str.doneKp;
  if (kind === 'review') return str.doneReview;
  if (kind === 'mistakes') return str.doneMistakes;
  return str.doneMock;
}

export function taskKindText(kind: string): string {
  if (kind === 'learn') return str.taskLearn;
  if (kind === 'practice') return str.taskPractice;
  if (kind === 'review') return str.taskReview;
  if (kind === 'mock') return str.taskMock;
  return str.taskMistakes;
}

export function intensityText(v: string): string {
  if (v === 'easy') return str.intensityEasy;
  if (v === 'sprint') return str.intensitySprint;
  return str.intensityStandard;
}

export function intensityNoteText(v: string): string {
  if (v === 'easy') return str.intensityEasyNote;
  if (v === 'sprint') return str.intensitySprintNote;
  return str.intensityStandardNote;
}

export function basisText(b: string): string {
  if (b === 'teacher') return str.basisTeacher;
  if (b === 'past_paper') return str.basisPastPaper;
  if (b === 'review') return str.basisReview;
  if (b === 'user') return str.basisUser;
  return str.basisDefault;
}

export function reportText(kind: string): string {
  if (kind === 'wrong_answer') return str.reportWrongAnswer;
  if (kind === 'wrong_solution') return str.reportWrongSolution;
  if (kind === 'out_of_scope') return str.reportOutOfScope;
  if (kind === 'unclear') return str.reportUnclear;
  return str.reportWrongRef;
}

export function markText(m: string): string {
  if (m === 'full') return str.markFull;
  if (m === 'partial') return str.markPartial;
  return str.markNone;
}

export function featureText(f: string): string {
  if (f === 'chat') return str.featureChat;
  if (f === 'organize') return str.featureOrganize;
  if (f === 'generate') return str.featureGenerate;
  if (f === 'verify') return str.featureVerify;
  if (f === 'vision') return str.featureVision;
  return str.featurePlugin;
}

export function checkText(id: string): string {
  if (id === 'connect') return str.checkConnect;
  if (id === 'models') return str.checkModels;
  if (id === 'json') return str.checkJson;
  if (id === 'tools') return str.checkTools;
  return str.checkVision;
}

export function roleText(role: string): string {
  if (role === 'chat') return str.aiChatRole;
  if (role === 'organize') return str.aiOrganizeRole;
  if (role === 'generate') return str.aiGenerateRole;
  return str.aiVisionRole;
}

export function themeText(v: string): string {
  if (v === 'light') return str.themeLight;
  if (v === 'dark') return str.themeDark;
  return str.themeSystem;
}

export function motionText(v: string): string {
  if (v === 'on') return str.motionOn;
  if (v === 'off') return str.motionOff;
  return str.motionSystem;
}
