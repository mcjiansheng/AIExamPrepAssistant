// 全局状态（对应 Web 端的 state/session.ts、state/ui.ts、state/breakpoint.ts、api/hooks.ts、api/setup.ts、api/events.ts）。
// 用 V2 的全局单例（@ObservedV2 + @Trace），组件在 build 里直接读属性即可自动刷新。
import { ConfigurationConstant } from '@kit.AbilityKit';
import { Change, ChatContext, Estimate, ServerEvent, Tokens, Undo, User } from '../model/Types';
import { KEY_API_BASE, KEY_APPEARANCE, KEY_ASSISTANT_COLLAPSED, KEY_SESSION, prefs } from './Prefs';
import { ApiError, configureClient, setBaseUrl } from '../api/Http';
import { refresh as apiRefresh, undo as apiUndo } from '../api/Api';
import { connectEvents } from '../api/Events';

// ---------------- 会话 ----------------

interface SavedSession {
  access: string;
  refresh: string;
  user: User | null;
}

@ObservedV2
export class SessionStore {
  @Trace access: string | null = null;
  @Trace refresh: string | null = null;
  @Trace user: User | null = null;

  load(): void {
    const raw = prefs.getString(KEY_SESSION);
    if (raw === '') return;
    try {
      const saved = JSON.parse(raw) as SavedSession;
      this.access = saved.access;
      this.refresh = saved.refresh;
      this.user = saved.user;
    } catch (e) {
      // 缓存损坏就当作未登录
    }
  }

  signIn(tokens: Tokens): void {
    this.access = tokens.access_token;
    this.refresh = tokens.refresh_token;
    this.user = tokens.user;
    this.persist();
  }

  setUser(user: User): void {
    this.user = user;
    if (this.access !== null && this.refresh !== null) this.persist();
  }

  signOut(): void {
    this.access = null;
    this.refresh = null;
    this.user = null;
    prefs.remove(KEY_SESSION);
  }

  private persist(): void {
    const access = this.access;
    const refresh = this.refresh;
    const user = this.user;
    if (access === null || refresh === null || user === null) return;
    const saved: SavedSession = { access: access, refresh: refresh, user: user };
    prefs.set(KEY_SESSION, JSON.stringify(saved));
  }
}

export const session = new SessionStore();

// ---------------- 界面状态 ----------------

export class ContextChip {
  key: string;
  label: string;

  constructor(key: string, label: string) {
    this.key = key;
    this.label = label;
  }
}

export class PageContext {
  route: string = '/';
  course_id?: string;
  kp_id?: string;
  session_id?: string;
  question_id?: string;
  material_id?: string;
  page?: number;
  selection?: string;
  chips: ContextChip[] = [];
}

export function chatContextOf(ctx: PageContext): ChatContext {
  const out: ChatContext = { route: ctx.route };
  if (ctx.course_id !== undefined) out.course_id = ctx.course_id;
  if (ctx.kp_id !== undefined) out.kp_id = ctx.kp_id;
  if (ctx.session_id !== undefined) out.session_id = ctx.session_id;
  if (ctx.question_id !== undefined) out.question_id = ctx.question_id;
  if (ctx.material_id !== undefined) out.material_id = ctx.material_id;
  if (ctx.page !== undefined) out.page = ctx.page;
  if (ctx.selection !== undefined) out.selection = ctx.selection;
  return out;
}

export class Ask {
  text: string;
  command?: string;
  context?: ChatContext;

  constructor(text: string, command?: string, context?: ChatContext) {
    this.text = text;
    this.command = command;
    this.context = context;
  }
}

export class ToastItem {
  id: number = 0;
  text: string = '';
  tone: string = 'default';
}

export class UndoState {
  id: string = '';
  label: string = '';
  expires_at: string = '';
  key: number = 0;
}

export class Highlight {
  areas: string[] = [];
  key: number = 0;
}

@ObservedV2
export class UiStore {
  @Trace assistantOpen: boolean = false;
  @Trace assistantCollapsed: boolean = false;
  @Trace threadId: string | null = null;
  @Trace context: PageContext = new PageContext();
  @Trace ask: Ask | null = null;

  @Trace undo: UndoState | null = null;
  @Trace toasts: ToastItem[] = [];
  @Trace offline: boolean = false;

  @Trace loginOpen: boolean = false;
  @Trace connectOpen: boolean = false;
  @Trace connectReason: string | null = null;
  @Trace estimateOpen: boolean = false;
  @Trace estimate: Estimate | null = null;

  @Trace highlight: Highlight | null = null;

  private loginResolve: ((ok: boolean) => void) | null = null;
  private connectResolve: ((ok: boolean) => void) | null = null;
  private estimateResolve: ((ok: boolean) => void) | null = null;
  private seq: number = 0;

  /** 偏好就绪后调用（EntryAbility 在 prefs.init 之后） */
  load(): void {
    this.assistantCollapsed = prefs.getBool(KEY_ASSISTANT_COLLAPSED, false);
  }

  openAssistant(threadId?: string | null): void {
    this.assistantOpen = true;
    this.assistantCollapsed = false;
    if (threadId !== undefined) this.threadId = threadId;
  }

  closeAssistant(): void {
    this.assistantOpen = false;
  }

  setCollapsed(collapsed: boolean): void {
    prefs.set(KEY_ASSISTANT_COLLAPSED, collapsed ? '1' : '0');
    this.assistantCollapsed = collapsed;
    this.assistantOpen = !collapsed && this.assistantOpen;
  }

  setThread(threadId: string | null): void {
    this.threadId = threadId;
  }

  setContext(context: PageContext): void {
    this.context = context;
  }

  /** 页面发起的提问进当前课程的线程（threadId 置空 = 跟随页面） */
  sendToAssistant(ask: Ask): void {
    this.ask = ask;
    this.threadId = null;
    this.assistantOpen = true;
    this.assistantCollapsed = false;
  }

  takeAsk(): Ask | null {
    const ask = this.ask;
    if (ask !== null) this.ask = null;
    return ask;
  }

  showUndo(undo: Undo | null): void {
    if (undo === null) {
      this.undo = null;
      return;
    }
    this.seq += 1;
    const state = new UndoState();
    state.id = undo.id;
    state.label = undo.label;
    state.expires_at = undo.expires_at;
    state.key = this.seq;
    this.undo = state;
    setTimeout(() => {
      if (this.undo?.key === state.key) this.clearUndo();
    }, 5000);
  }

  clearUndo(): void {
    this.undo = null;
  }

  toast(text: string, tone: string = 'default'): void {
    this.seq += 1;
    const id = this.seq;
    const item = new ToastItem();
    item.id = id;
    item.text = text;
    item.tone = tone;
    const next = this.toasts.slice(-2);
    next.push(item);
    this.toasts = next;
    setTimeout(() => this.dismissToast(id), 3200);
  }

  dismissToast(id: number): void {
    this.toasts = this.toasts.filter((t) => t.id !== id);
  }

  setOffline(offline: boolean): void {
    if (this.offline !== offline) this.offline = offline;
  }

  requestLogin(): Promise<boolean> {
    if (this.loginResolve !== null) {
      const prev = this.loginResolve;
      this.loginResolve = null;
      prev(false);
    }
    return new Promise<boolean>((resolve) => {
      this.loginResolve = resolve;
      this.loginOpen = true;
    });
  }

  finishLogin(ok: boolean): void {
    const resolve = this.loginResolve;
    this.loginResolve = null;
    this.loginOpen = false;
    if (resolve !== null) resolve(ok);
  }

  requestConnect(reason: string | null = null): Promise<boolean> {
    if (this.connectResolve !== null) {
      const prev = this.connectResolve;
      this.connectResolve = null;
      prev(false);
    }
    this.connectReason = reason;
    return new Promise<boolean>((resolve) => {
      this.connectResolve = resolve;
      this.connectOpen = true;
    });
  }

  finishConnect(ok: boolean): void {
    const resolve = this.connectResolve;
    this.connectResolve = null;
    this.connectOpen = false;
    this.connectReason = null;
    if (resolve !== null) resolve(ok);
  }

  requestEstimate(estimate: Estimate): Promise<boolean> {
    if (this.estimateResolve !== null) {
      const prev = this.estimateResolve;
      this.estimateResolve = null;
      prev(false);
    }
    return new Promise<boolean>((resolve) => {
      this.estimateResolve = resolve;
      this.estimate = estimate;
      this.estimateOpen = true;
    });
  }

  finishEstimate(ok: boolean): void {
    const resolve = this.estimateResolve;
    this.estimateResolve = null;
    this.estimateOpen = false;
    this.estimate = null;
    if (resolve !== null) resolve(ok);
  }

  flash(areas: string[]): void {
    this.seq += 1;
    const key = this.seq;
    const h = new Highlight();
    h.areas = areas;
    h.key = key;
    this.highlight = h;
    setTimeout(() => {
      if (this.highlight !== null && this.highlight.key === key) this.highlight = null;
    }, 1400);
  }

  /** 页面高亮：区域命中返回本次高亮的键（>0），否则 0 */
  highlightKey(areas: string[]): number {
    const h = this.highlight;
    if (h === null) return 0;
    for (const a of areas) {
      if (h.areas.includes(a)) return h.key;
    }
    return 0;
  }
}

export const ui = new UiStore();

// ---------------- 断点 ----------------

export function breakpointOf(width: number): string {
  if (width >= 1440) return 'xl';
  if (width >= 840) return 'lg';
  if (width >= 600) return 'md';
  if (width >= 320) return 'sm';
  return 'xs';
}

/** sm 及以下是手机布局 */
export function isCompactBp(bp: string): boolean {
  return bp === 'xs' || bp === 'sm';
}

export function isWideBp(bp: string): boolean {
  return bp === 'lg' || bp === 'xl';
}

@ObservedV2
export class BreakpointStore {
  @Trace width: number = 0;
  @Trace bp: string = 'lg';

  setWidth(width: number): void {
    this.width = width;
    const next = breakpointOf(width);
    if (this.bp !== next) this.bp = next;
  }
}

export const breakpoint = new BreakpointStore();

// ---------------- 外观 ----------------

interface SavedAppearance {
  theme?: string;
  motion?: string;
}

@ObservedV2
export class AppearanceStore {
  @Trace theme: string = 'system';
  @Trace motion: string = 'system';

  /** 减少动效：显式打开时生效；'system' 在鸿蒙端按未减少处理（见 README 差异说明） */
  get reduced(): boolean {
    return this.motion === 'on';
  }

  load(): void {
    const raw = prefs.getString(KEY_APPEARANCE);
    if (raw !== '') {
      try {
        const saved = JSON.parse(raw) as SavedAppearance;
        if (saved.theme !== undefined) this.theme = saved.theme;
        if (saved.motion !== undefined) this.motion = saved.motion;
      } catch (e) {
        // 缓存损坏用默认值
      }
    }
    this.applyColorMode();
  }

  set(theme: string, motion: string): void {
    this.theme = theme;
    this.motion = motion;
    const saved: SavedAppearance = { theme: theme, motion: motion };
    prefs.set(KEY_APPEARANCE, JSON.stringify(saved));
    this.applyColorMode();
  }

  applyColorMode(): void {
    const ctx = prefs.applicationContext();
    if (ctx === null) return;
    let mode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    if (this.theme === 'light') mode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
    else if (this.theme === 'dark') mode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    try {
      ctx.setColorMode(mode);
    } catch (e) {
      // 忽略
    }
  }
}

export const appearance = new AppearanceStore();

// ---------------- 数据失效 ----------------

/** 操作返回的 area → 需要重新拉取的页面数据前缀（同 Web 端 hooks.ts 的 AREA_PREFIXES） */
export const AREA_PREFIXES: Record<string, string[]> = {
  'today': ['today'],
  'schedule': ['schedule'],
  'courses': ['courses'],
  'course': ['course', 'courseHome'],
  'map': ['courseHome', 'map', 'kp', 'courses'],
  'kp': ['kp'],
  'materials': ['materials', 'pages', 'page', 'courseHome'],
  'focus': ['focus', 'examFormat', 'kp', 'courseHome'],
  'practice': ['practice'],
  'session': ['session', 'result'],
  'mistakes': ['mistakes', 'practice'],
  'insight': ['insight'],
  'threads': ['threads', 'thread'],
  'settings': ['settings', 'me'],
  'providers': ['providers', 'models'],
  'plugins': ['plugins', 'plugin'],
  'notifications': ['notifications'],
};

export interface Subscription {
  id: number;
  prefixes: string[];
  cb: () => void;
}

@ObservedV2
export class DataStore {
  /** 每次失效自增；页面的 ForEach 键里带上它，列表随失效重建 */
  @Trace version: number = 0;

  private subs: Subscription[] = [];
  private seq: number = 0;

  /** 订阅数据前缀（如 ['kp']），返回订阅号，页面 aboutToDisappear 时退订 */
  subscribe(prefixes: string[], cb: () => void): number {
    this.seq += 1;
    const sub: Subscription = { id: this.seq, prefixes: prefixes, cb: cb };
    this.subs.push(sub);
    return sub.id;
  }

  unsubscribe(id: number): void {
    this.subs = this.subs.filter((s) => s.id !== id);
  }

  invalidate(areas: string[]): void {
    const prefixes: string[] = [];
    for (const area of areas) {
      const mapped = AREA_PREFIXES[area];
      if (mapped !== undefined) {
        for (const p of mapped) {
          if (!prefixes.includes(p)) prefixes.push(p);
        }
      } else if (!prefixes.includes(area)) {
        prefixes.push(area);
      }
    }
    this.version += 1;
    const snapshot = this.subs.slice();
    for (const sub of snapshot) {
      let hit = false;
      for (const p of sub.prefixes) {
        if (prefixes.includes(p)) {
          hit = true;
          break;
        }
      }
      if (hit) sub.cb();
    }
  }
}

export const data = new DataStore();

// ---------------- 写操作封装（同 hooks.ts 的 useApply / useAction / useUndo） ----------------

export function errorText(err: Object | null): string {
  if (err instanceof ApiError) return err.message;
  return '操作没有完成，请重试';
}

/** 执行返回 Change<T> 的操作：刷新受影响的数据、显示撤销条；失败提示并返回 null */
export async function applyChange<R>(run: () => Promise<Change<R>>, undo: boolean = true): Promise<R | null> {
  try {
    const change = await run();
    data.invalidate(change.affects);
    if (change.undo !== null && undo) ui.showUndo(change.undo);
    return change.result;
  } catch (err) {
    if (!(err instanceof ApiError && err.code === 'network')) ui.toast(errorText(err), 'danger');
    return null;
  }
}

/** 普通写操作：失败时给出原因，成功后刷新指定区域（areas 为空则只提示不刷新） */
export async function runAction<R>(run: () => Promise<R>, areas: string[] = []): Promise<R | null> {
  try {
    const result = await run();
    if (areas.length > 0) data.invalidate(areas);
    return result;
  } catch (err) {
    ui.toast(errorText(err), 'danger');
    return null;
  }
}

export async function runUndo(id: string): Promise<void> {
  try {
    const res = await apiUndo(id);
    data.invalidate(res.affects);
    ui.toast(res.summary);
  } catch (err) {
    ui.toast(errorText(err), 'danger');
  }
}

// ---------------- 服务端事件 ----------------

function handleServerEvent(ev: ServerEvent): void {
  if (ev.type === 'changed') {
    data.invalidate(ev.areas !== undefined ? ev.areas : []);
  } else if (ev.type === 'job') {
    const job = ev.job;
    if (job === undefined) return;
    if (job.kind === 'ingest') data.invalidate(['materials', 'course', 'courses', 'map']);
    else if (job.kind === 'focus') data.invalidate(['focus', 'map']);
    else if (job.kind === 'session') data.invalidate(['session']);
  } else if (ev.type === 'question') {
    data.invalidate(['session']);
  } else if (ev.type === 'notification') {
    data.invalidate(['notifications']);
    const n = ev.notification;
    if (n !== undefined) ui.toast(n.title);
  } else if (ev.type === 'resume') {
    data.invalidate(['today']);
  }
}

export const RECONNECT_AREAS: string[] = ['today', 'courses', 'course', 'map', 'materials', 'practice', 'notifications'];

class EventsClient {
  private stop: (() => void) | null = null;
  private token: string | null = null;

  /** 按当前会话令牌连接事件流；令牌为 null 时断开 */
  sync(token: string | null): void {
    if (token === this.token) return;
    if (this.stop !== null) {
      this.stop();
      this.stop = null;
    }
    this.token = token;
    if (token === null) return;
    this.open(token);
  }

  /** 服务端地址变化后重连 */
  restart(): void {
    const token = this.token;
    if (this.stop !== null) {
      this.stop();
      this.stop = null;
    }
    this.token = null;
    if (token !== null) this.sync(token);
  }

  private open(token: string): void {
    const handle = connectEvents(token, {
      onEvent: (ev: ServerEvent) => handleServerEvent(ev),
      onReconnect: () => data.invalidate(RECONNECT_AREAS),
      onAuthLost: () => {
        refreshSession().then((ok: boolean) => {
          const access = session.access;
          if (ok && access !== null && this.token === token) {
            if (this.stop !== null) this.stop();
            this.stop = null;
            this.token = null;
            this.sync(access);
          }
        });
      },
    });
    if (this.token === token) {
      this.stop = handle;
    } else {
      handle();
    }
  }
}

export const eventsClient = new EventsClient();

// ---------------- 请求层接线 ----------------

async function refreshWith(token: string): Promise<boolean> {
  try {
    const tokens = await apiRefresh(token);
    session.signIn(tokens);
    return true;
  } catch (e) {
    return false;
  }
}

let refreshing: Promise<boolean> | null = null;

/** 令牌刷新单飞：并发 401 只发一次 /auth/refresh */
export function refreshSession(): Promise<boolean> {
  if (refreshing !== null) return refreshing;
  const token = session.refresh;
  if (token === null) return Promise.resolve(false);
  const p = refreshWith(token).then((ok: boolean) => {
    refreshing = null;
    return ok;
  });
  refreshing = p;
  return p;
}

/** 启动时调用一次：读服务端地址、把请求层拦截器接到全局状态上 */
export function setupClient(): void {
  const savedBase = prefs.getString(KEY_API_BASE);
  if (savedBase !== '') setBaseUrl(savedBase);
  configureClient({
    accessToken: () => session.access,
    refresh: () => refreshSession(),
    signedOut: () => session.signOut(),
    loginRequired: () => ui.requestLogin(),
    aiRequired: () => ui.requestConnect(null),
    confirmEstimate: (estimate: Estimate) => ui.requestEstimate(estimate),
    network: (online: boolean) => ui.setOffline(!online),
  });
}

/** 设置页保存服务端地址：立即生效并重连事件流 */
export function saveApiBase(base: string): void {
  const trimmed = base.trim();
  prefs.set(KEY_API_BASE, trimmed);
  setBaseUrl(trimmed);
  eventsClient.restart();
}

export function savedApiBase(): string {
  return prefs.getString(KEY_API_BASE);
}

// ---------------- 导航 ----------------

export class RouteParam {
  /** 去掉查询串后的路径（如 /c/abc/kp/xyz），供助手上下文与日志用 */
  path?: string;
  cid?: string;
  kid?: string;
  mid?: string;
  page?: number;
  sid?: string;
  pid?: string;
  tid?: string;
  task?: string;
  q?: string;
  first?: boolean;
  settings?: boolean;
  filterC?: string;
  hash?: string;
}

export class RouteTarget {
  name: string;
  param: RouteParam;

  constructor(name: string, param: RouteParam) {
    this.name = name;
    this.param = param;
  }
}

function optStr(v: string | undefined): string | undefined {
  return v === undefined || v === '' ? undefined : v;
}

/** 把 Web 端风格的路径（router.tsx 的表）解析成路由名 + 参数 */
export function parseRoute(raw: string): RouteTarget {
  let path = raw;
  let hash = '';
  let queryStr = '';
  const hashIdx = path.indexOf('#');
  if (hashIdx >= 0) {
    hash = path.slice(hashIdx + 1);
    path = path.slice(0, hashIdx);
  }
  const qIdx = path.indexOf('?');
  if (qIdx >= 0) {
    queryStr = path.slice(qIdx + 1);
    path = path.slice(0, qIdx);
  }
  const query: Record<string, string> = {};
  if (queryStr !== '') {
    for (const pair of queryStr.split('&')) {
      const eq = pair.indexOf('=');
      const k = eq >= 0 ? pair.slice(0, eq) : pair;
      const v = eq >= 0 ? pair.slice(eq + 1) : '';
      if (k !== '') query[decodeURIComponent(k)] = decodeURIComponent(v);
    }
  }
  const parts: string[] = [];
  for (const seg of path.split('/')) {
    if (seg !== '') parts.push(decodeURIComponent(seg));
  }
  const param = new RouteParam();
  param.path = path;
  if (hash !== '') param.hash = hash;

  let name = 'notFound';
  const p0 = parts.length > 0 ? parts[0] : '';
  if (parts.length === 0) {
    name = 'today';
  } else if (parts.length === 1 && (p0 === 'welcome' || p0 === 'login' || p0 === 'onboarding' || p0 === 'courses' ||
    p0 === 'schedule' || p0 === 'practice' || p0 === 'notifications' || p0 === 'me')) {
    name = p0;
  } else if (parts.length === 2 && p0 === 'courses' && parts[1] === 'new') {
    name = 'newCourse';
    param.first = query['first'] === '1' || query['first'] === 'true';
  } else if (parts.length === 2 && p0 === 'c') {
    name = 'courseHome';
    param.cid = parts[1];
    param.settings = query['settings'] === '1';
  } else if (parts.length === 4 && p0 === 'c' && parts[2] === 'kp') {
    name = 'kp';
    param.cid = parts[1];
    param.kid = parts[3];
    param.task = optStr(query['task']);
  } else if (parts.length === 3 && p0 === 'c' && parts[2] === 'materials') {
    name = 'materials';
    param.cid = parts[1];
  } else if (parts.length === 3 && p0 === 'c' && parts[2] === 'focus') {
    name = 'focus';
    param.cid = parts[1];
  } else if (parts.length === 3 && p0 === 'c' && parts[2] === 'practice') {
    name = 'coursePractice';
    param.cid = parts[1];
  } else if (parts.length === 3 && p0 === 'c' && parts[2] === 'insight') {
    name = 'insight';
    param.cid = parts[1];
  } else if (parts.length === 4 && p0 === 'm' && parts[2] === 'p') {
    name = 'page';
    param.mid = parts[1];
    param.page = Number(parts[3]);
    param.cid = optStr(query['c']);
    param.q = optStr(query['q']);
  } else if (parts.length === 2 && p0 === 'practice' && parts[1] === 'mistakes') {
    name = 'mistakes';
    param.filterC = optStr(query['c']);
  } else if (parts.length === 2 && p0 === 'session') {
    name = 'session';
    param.sid = parts[1];
  } else if (parts.length === 3 && p0 === 'session' && parts[2] === 'result') {
    name = 'result';
    param.sid = parts[1];
  } else if (parts.length === 2 && p0 === 'chat') {
    name = 'chat';
    param.tid = parts[1];
  } else if (p0 === 'me') {
    if (parts.length === 2) {
      const names: Record<string, string> = {
        'ai': 'meAi', 'plugins': 'mePlugins', 'reminders': 'meReminders', 'intensity': 'meIntensity',
        'appearance': 'meAppearance', 'assistant': 'meAssistant', 'account': 'meAccount', 'data': 'meData',
        'about': 'meAbout', 'feedback': 'meFeedback',
      };
      const mapped = names[parts[1]];
      if (mapped !== undefined) name = mapped;
    } else if (parts.length === 3 && parts[1] === 'ai' && parts[2] === 'usage') {
      name = 'meUsage';
    } else if (parts.length === 3 && parts[1] === 'plugins') {
      name = 'mePlugin';
      param.pid = parts[2];
    }
  }
  return new RouteTarget(name, param);
}

@ObservedV2
export class NavStore {
  stack: NavPathStack = new NavPathStack();
  /** 当前页面的路由名（根页为 today） */
  @Trace current: string = 'today';
  @Trace param: RouteParam = new RouteParam();

  private history: RouteTarget[] = [];

  go(raw: string): void {
    const target = parseRoute(raw);
    // 四个一级入口与根页平级：清栈后进入，返回键不会再回到上一页
    if (target.name === 'today') {
      this.resetHome();
      return;
    }
    if (target.name === 'courses' || target.name === 'practice' || target.name === 'me') {
      this.stack.clear();
      this.history = [];
      this.pushTarget(target, false);
      return;
    }
    this.pushTarget(target, false);
  }

  replace(raw: string): void {
    const target = parseRoute(raw);
    if (target.name === 'today' || target.name === 'courses' || target.name === 'practice' || target.name === 'me') {
      this.go(raw);
      return;
    }
    this.pushTarget(target, true);
  }

  /** 返回上一页（由 Navigation 触发 onPop 回调恢复 current） */
  back(): void {
    this.stack.pop();
  }

  /** 清栈回到根（今天页） */
  resetHome(): void {
    this.stack.clear();
    this.history = [];
    this.current = 'today';
    this.param = new RouteParam();
  }

  private pushTarget(target: RouteTarget, replace: boolean): void {
    if (replace && this.history.length > 0) {
      this.stack.replacePathByName(target.name, target.param);
      this.history[this.history.length - 1] = target;
    } else {
      this.stack.pushPathByName(target.name, target.param, (info: PopInfo) => {
        this.handlePop();
      });
      this.history.push(target);
    }
    this.current = target.name;
    this.param = target.param;
  }

  private handlePop(): void {
    this.history.pop();
    const top = this.history.length > 0 ? this.history[this.history.length - 1] : undefined;
    if (top !== undefined) {
      this.current = top.name;
      this.param = top.param;
    } else {
      this.current = 'today';
      this.param = new RouteParam();
    }
  }
}

export const nav = new NavStore();
