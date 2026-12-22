// 助手面板：线程、当前模型、消息与卡片、上下文标签、/ 命令、发送与停止（移植自 client/src/features/assistant/AssistantPanel.tsx）。
import { createThread, models as apiModels, providers as apiProviders, thread as apiThread, threads as apiThreads, updateThread } from '../../api/Api';
import { CardHandlers, ChatCard } from './Cards';
import { ChatController, FailedSend, LiveReply } from './Chat';
import { Card, ChatContext, Connection, MemoryItem, Message, Models, Ref, Thread, ThreadDetail } from '../../model/Types';
import { chatContextOf, ContextChip, data, errorText, nav, ui } from '../../store/Stores';
import { str } from '../../common/Strings';
import { RefChip } from '../../ui/Blocks';
import { Btn, Chip, fsOf, Icon, IconBtn, lhOf, RichTxt, Skeleton } from '../../ui/Kit';

class CommandItem {
  cmd: string = '';
  label: string = '';
  kind: string = '';

  constructor(cmd: string, label: string, kind: string) {
    this.cmd = cmd;
    this.label = label;
    this.kind = kind;
  }
}

class ModelChoice {
  value: string = '';
  label: string = '';

  constructor(value: string, label: string) {
    this.value = value;
    this.label = label;
  }
}

const COMMANDS: CommandItem[] = [
  new CommandItem('/今天', '今天先做什么', 'today'),
  new CommandItem('/出题', '来 5 道题', ''),
  new CommandItem('/讲解', '讲讲当前知识点', ''),
  new CommandItem('/复盘', '复盘最近的练习', 'review'),
];

@ComponentV2
export struct AssistantPanel {
  @Param embedded: boolean = false;
  @Param threadOverride: string = '';
  @Param canCollapse: boolean = false;
  @Param canClose: boolean = false;
  @Event onClose: () => void = () => {};
  @Event onCollapse: () => void = () => {};

  @Local threadList: Thread[] = [];
  @Local thread: Thread | null = null;
  @Local detail: ThreadDetail | null = null;
  @Local loading: boolean = true;
  @Local models: Models | null = null;
  @Local providers: Connection[] = [];
  @Local text: string = '';
  @Local hidden: string[] = [];
  @Local cmdIndex: number = 0;
  @Local historyOpen: boolean = false;
  @Local modelOpen: boolean = false;
  @Local handlers: CardHandlers = new CardHandlers();

  private chat: ChatController = new ChatController();
  private activeId: string = '';
  private sub = -1;
  private subModel = -1;
  private syncTimer = -1;
  private lastChosen: string = '';
  private lastCourse: string = '';
  private lastRoute: string = '';
  private lastOverride: string = '';
  private scroller: Scroller = new Scroller();

  aboutToAppear(): void {
    const h = new CardHandlers();
    h.ask = (text: string, command: string, kpId: string) => {
      this.send(text, command, kpId);
    };
    h.resend = () => {
      this.resendLast();
    };
    h.leave = () => {
      this.onClose();
    };
    this.handlers = h;
    this.sub = data.subscribe(['threads'], () => {
      void this.refreshAll();
    });
    this.subModel = data.subscribe(['models', 'providers'], () => {
      void this.loadModels();
    });
    void this.loadThreads(true);
    void this.loadModels();
    this.syncTimer = setInterval(() => {
      this.tick();
    }, 250);
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
    if (this.subModel >= 0) data.unsubscribe(this.subModel);
    if (this.syncTimer >= 0) {
      clearInterval(this.syncTimer);
      this.syncTimer = -1;
    }
    this.chat.setThread('');
  }

  async loadThreads(initial: boolean): Promise<void> {
    try {
      this.threadList = await apiThreads();
    } catch (e) {
      if (initial) this.threadList = [];
    }
    if (initial) {
      this.sync(true);
    } else {
      this.tick();
    }
  }

  async refreshAll(): Promise<void> {
    try {
      this.threadList = await apiThreads();
    } catch (e) {
      // 保留旧列表
    }
    this.tick();
    if (this.activeId !== '') void this.loadDetail(this.activeId);
  }

  async loadDetail(id: string): Promise<void> {
    if (id === '') return;
    try {
      const d = await apiThread(id);
      if (this.activeId === id) {
        this.detail = d;
        this.loading = false;
      }
    } catch (e) {
      if (this.activeId === id) this.loading = false;
    }
  }

  async loadModels(): Promise<void> {
    try {
      const list = await apiProviders();
      this.providers = list;
    } catch (e) {
      this.providers = [];
    }
    try {
      this.models = await apiModels();
    } catch (e) {
      this.models = null;
    }
  }

  pickThread(list: Thread[], chosen: string, courseId: string): Thread | null {
    if (chosen !== '') {
      for (const t of list) {
        if (t.id === chosen) return t;
      }
    }
    if (courseId !== '') {
      for (const t of list) {
        if (t.kind === 'course' && t.course_id === courseId) return t;
      }
    }
    for (const t of list) {
      if (t.kind === 'global') return t;
    }
    return list.length > 0 ? list[0] : null;
  }

  // 页面上下文或选中线程改变时切换；用轻量定时器感知全局状态（ui 是全局单例，无法在本组件里 @Monitor）
  tick(): void {
    const courseId = ui.context.course_id !== undefined ? ui.context.course_id : '';
    const chosen = this.threadOverride === '' && ui.threadId !== null ? ui.threadId : '';
    const route = ui.context.route;
    if (courseId !== this.lastCourse || chosen !== this.lastChosen || this.threadOverride !== this.lastOverride || route !== this.lastRoute) {
      if (route !== this.lastRoute) {
        this.hidden = [];
        this.historyOpen = false;
        this.modelOpen = false;
      }
      this.lastCourse = courseId;
      this.lastChosen = chosen;
      this.lastOverride = this.threadOverride;
      this.lastRoute = route;
      this.applyThread(this.threadOverride !== '' ? this.threadOverride : chosen, courseId);
    }
    if (ui.ask !== null && this.activeId !== '') {
      const taken = ui.takeAsk();
      if (taken !== null) {
        const ctx = this.mergeContext(this.buildBaseContext([]), taken.context);
        this.chat.send(taken.text, taken.command !== undefined ? taken.command : '', ctx);
      }
    }
  }

  sync(force: boolean): void {
    const courseId = ui.context.course_id !== undefined ? ui.context.course_id : '';
    const chosen = this.threadOverride === '' && ui.threadId !== null ? ui.threadId : '';
    if (force || courseId !== this.lastCourse || chosen !== this.lastChosen || this.threadOverride !== this.lastOverride) {
      this.lastCourse = courseId;
      this.lastChosen = chosen;
      this.lastOverride = this.threadOverride;
      this.lastRoute = ui.context.route;
      this.applyThread(this.threadOverride !== '' ? this.threadOverride : chosen, courseId);
    }
  }

  applyThread(chosenId: string, courseId: string): void {
    const t = this.pickThread(this.threadList, chosenId, courseId);
    this.thread = t;
    const id = t !== null ? t.id : '';
    this.handlers.threadId = id;
    if (id !== this.activeId) {
      this.activeId = id;
      this.text = '';
      this.detail = null;
      this.chat.setThread(id);
      this.loading = id !== '';
      if (id !== '') void this.loadDetail(id);
    } else if (id !== '' && this.detail === null) {
      this.loading = true;
      void this.loadDetail(id);
    }
  }

  mergeContext(base: ChatContext, extra: ChatContext | undefined): ChatContext {
    if (extra === undefined) return base;
    const out: ChatContext = { route: extra.route !== '' ? extra.route : base.route };
    const cid = extra.course_id !== undefined ? extra.course_id : base.course_id;
    if (cid !== undefined) out.course_id = cid;
    const kid = extra.kp_id !== undefined ? extra.kp_id : base.kp_id;
    if (kid !== undefined) out.kp_id = kid;
    const sid = extra.session_id !== undefined ? extra.session_id : base.session_id;
    if (sid !== undefined) out.session_id = sid;
    const qid = extra.question_id !== undefined ? extra.question_id : base.question_id;
    if (qid !== undefined) out.question_id = qid;
    const mid = extra.material_id !== undefined ? extra.material_id : base.material_id;
    if (mid !== undefined) out.material_id = mid;
    const p = extra.page !== undefined ? extra.page : base.page;
    if (p !== undefined) out.page = p;
    const sel = extra.selection !== undefined ? extra.selection : base.selection;
    if (sel !== undefined) out.selection = sel;
    return out;
  }

  buildBaseContext(hiddenKeys: string[]): ChatContext {
    return this.buildContext(hiddenKeys, '');
  }

  buildContext(hiddenKeys: string[], kpOverride: string): ChatContext {
    const src = chatContextOf(ui.context);
    const out: ChatContext = { route: src.route };
    if (!hiddenKeys.includes('course_id') && src.course_id !== undefined) out.course_id = src.course_id;
    if (!hiddenKeys.includes('kp_id') && src.kp_id !== undefined) out.kp_id = src.kp_id;
    if (!hiddenKeys.includes('session_id') && src.session_id !== undefined) out.session_id = src.session_id;
    if (!hiddenKeys.includes('question_id') && src.question_id !== undefined) out.question_id = src.question_id;
    if (!hiddenKeys.includes('material_id') && src.material_id !== undefined) out.material_id = src.material_id;
    if (!hiddenKeys.includes('page') && src.page !== undefined) out.page = src.page;
    if (!hiddenKeys.includes('selection') && src.selection !== undefined) out.selection = src.selection;
    if (kpOverride !== '') out.kp_id = kpOverride;
    return out;
  }

  send(value: string, command: string, kpId: string): void {
    if (value.trim() === '' || this.activeId === '') return;
    const ctx = this.buildContext(this.hidden, kpId);
    this.chat.send(value, command, ctx);
    this.text = '';
    this.cmdIndex = 0;
    this.historyOpen = false;
    this.modelOpen = false;
  }

  resendLast(): void {
    const msgs = this.messages();
    for (let i = msgs.length - 1; i >= 0; i -= 1) {
      if (msgs[i].role === 'user') {
        this.send(msgs[i].text, '', '');
        return;
      }
    }
  }

  hasThread(): boolean {
    return this.thread !== null;
  }

  threadTitle(): string {
    const t = this.thread;
    if (t === null) return str.assistantTitle;
    return t.kind === 'global' ? str.assistantGlobal : t.title;
  }

  threadLabel(t: Thread): string {
    return t.kind === 'global' ? str.assistantGlobal : t.title;
  }

  isActiveThread(t: Thread): boolean {
    return t.id === this.activeId;
  }

  threadIcon(t: Thread): string {
    return this.isActiveThread(t) ? 'check' : 'thread';
  }

  messages(): Message[] {
    const d = this.detail;
    return d !== null ? d.messages : [];
  }

  messageKey(m: Message): string {
    // 撤销或确认操作会更新原消息的卡片，消息 ID 保持不变。
    const cards = m.cards.map((c: Card) => `${c.id}:${c.state}`).join(',');
    return `m-${m.id}-${cards}`;
  }

  messagesVersion(): string {
    return `${this.activeId}-${this.messages().length}`;
  }

  toolSummary(m: Message): string {
    const labels: string[] = [];
    for (const t of m.tools) labels.push(t.label);
    return labels.join(' · ');
  }

  firstRefs(refs: Ref[]): Ref[] {
    return refs.slice(0, 3);
  }

  currentModelText(): string {
    const t = this.thread;
    if (t !== null && t.model !== null && t.model !== '') return t.model;
    const m = this.models;
    if (m !== null) {
      const binding = m.roles['chat'];
      if (binding !== undefined && binding !== null) return binding.model;
    }
    return '';
  }

  modelChoices(): ModelChoice[] {
    const out: ModelChoice[] = [];
    for (const p of this.providers) {
      if (p.status !== 'ok') continue;
      for (const name of p.models) {
        out.push(new ModelChoice(name, `${p.name} · ${name}`));
      }
    }
    return out;
  }

  async pickModel(value: string): Promise<void> {
    this.modelOpen = false;
    if (this.activeId === '') return;
    try {
      await updateThread(this.activeId, { 'model': value });
      data.invalidate(['threads']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  async newThread(): Promise<void> {
    this.historyOpen = false;
    try {
      const cid = ui.context.course_id !== undefined ? ui.context.course_id : null;
      const t = await createThread({ 'course_id': cid, 'title': str.assistantNewThread });
      data.invalidate(['threads']);
      ui.setThread(t.id);
      await this.refreshAll();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  pickExisting(id: string): void {
    this.historyOpen = false;
    ui.setThread(id);
    this.sync(true);
  }

  expand(): void {
    const id = this.activeId;
    if (id === '') return;
    this.onClose();
    nav.go(`/chat/${id}`);
  }

  // 输入
  onText(v: string): void {
    this.text = v;
    this.cmdIndex = 0;
  }

  showCommands(): boolean {
    return this.text.startsWith('/') && !this.text.includes(' ');
  }

  commands(): CommandItem[] {
    if (!this.showCommands()) return [];
    const out: CommandItem[] = [];
    for (const c of COMMANDS) {
      if (c.cmd.startsWith(this.text)) out.push(c);
    }
    return out;
  }

  commandText(c: CommandItem): string {
    const kp = this.kpTitle();
    if (c.cmd === '/今天') return '今天先做什么？';
    if (c.cmd === '/出题') return kp !== '' ? `来 3 道${kp}的题` : '来 5 道题';
    if (c.cmd === '/讲解') return kp !== '' ? `讲讲${kp}` : '讲讲';
    return '帮我复盘最近的练习';
  }

  kpTitle(): string {
    for (const c of ui.context.chips) {
      if (c.key === 'kp_id') {
        const parts = c.label.split(' · ');
        return parts[parts.length - 1];
      }
    }
    return '';
  }

  chips(): ContextChip[] {
    const out: ContextChip[] = [];
    for (const c of ui.context.chips) {
      if (!this.hidden.includes(c.key)) out.push(c);
    }
    return out;
  }

  hideChip(key: string): void {
    const next: string[] = [];
    for (const k of this.hidden) next.push(k);
    next.push(key);
    this.hidden = next;
  }

  suggestions(): string[] {
    if (ui.context.kp_id !== undefined) return [str.kpSimplify, str.kpExample, str.kpQuizMe];
    if (ui.context.course_id !== undefined) return ['这门课我还差多少', '来 5 道题', '老师说：'];
    return ['今天只有 1 小时', '我是不是来不及了', '来 5 道题'];
  }

  tapSuggestion(t: string): void {
    if (t.endsWith('：')) {
      this.text = t;
      return;
    }
    let command = '';
    if (t === str.kpSimplify) command = 'simplify';
    else if (t === str.kpExample) command = 'example';
    else if (t === str.kpQuizMe) command = 'quiz';
    this.send(t, command, '');
  }

  tapCommand(c: CommandItem): void {
    this.send(this.commandText(c), c.kind, '');
  }

  submitInput(): void {
    if (this.chat.isBusy()) return;
    const v = this.text.trim();
    if (v === '') return;
    this.send(v, '', '');
  }

  scrollBottom(): void {
    this.scroller.scrollEdge(Edge.Bottom);
  }

  liveToolsText(live: LiveReply): string {
    const done = live.doneToolText();
    const running = live.runningTool();
    if (running === '') return done;
    return done === '' ? running : `${done} · ${running}`;
  }

  @Builder
  dropdownPanel() {
    Column({ space: 2 }) {
      if (this.historyOpen) {
        ForEach(this.threadList, (t: Thread) => {
          Row({ space: 8 }) {
            Icon({ name: this.threadIcon(t), dim: 16, tone: 'secondary' })
            Text(this.threadLabel(t))
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .height(38)
          .padding({ left: 10, right: 10 })
          .borderRadius(10)
          .alignItems(VerticalAlign.Center)
          .onClick(() => this.pickExisting(t.id))
        }, (t: Thread) => `th-${t.id}`)
        Row({ space: 8 }) {
          Icon({ name: 'compose', dim: 16, tone: 'accent' })
          Text(str.assistantNewThread)
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.accent'))
          .layoutWeight(1)
        }
        .width('100%')
        .height(38)
        .padding({ left: 10, right: 10 })
        .borderRadius(10)
        .alignItems(VerticalAlign.Center)
        .onClick(() => {
          void this.newThread();
        })
      }
      if (this.modelOpen) {
        ForEach(this.modelChoices(), (m: ModelChoice) => {
          Row({ space: 8 }) {
            Icon({ name: m.value === this.currentModelText() ? 'check' : 'bot', dim: 16, tone: 'secondary' })
            Text(m.label)
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .height(38)
          .padding({ left: 10, right: 10 })
          .borderRadius(10)
          .alignItems(VerticalAlign.Center)
          .onClick(() => {
            void this.pickModel(m.value);
          })
        }, (m: ModelChoice) => `mc-${m.value}`)
      }
    }
    .width('100%')
    .padding(4)
    .borderRadius(14)
    .backgroundColor($r('app.color.bg_raised'))
    .border({ width: 1, color: $r('app.color.line') })
  }

  @Builder
  head() {
    Row({ space: 2 }) {
      IconBtn({
        icon: 'thread',
        btnSize: 'sm',
        label: str.assistantHistory,
        onTap: () => {
          this.historyOpen = !this.historyOpen;
          this.modelOpen = false;
        },
      })
      Text(this.threadTitle())
        .fontSize(fsOf('h3'))
        .lineHeight(lhOf('h3'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)

      if (this.currentModelText() !== '') {
        if (this.modelChoices().length > 1) {
          IconBtn({
            icon: 'bot',
            btnSize: 'sm',
            label: `${str.assistantModel}：${this.currentModelText()}`,
            onTap: () => {
              this.modelOpen = !this.modelOpen;
              this.historyOpen = false;
            },
          })
        } else {
          Text(this.currentModelText())
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
            .maxLines(1)
            .constraintSize({ maxWidth: 120 })
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .padding({ left: 10, right: 10, top: 4, bottom: 4 })
            .borderRadius(999)
            .backgroundColor($r('app.color.bg_sunken'))
            .margin({ right: 4 })
        }
      }
      if (this.activeId !== '') {
        IconBtn({ icon: 'expand', label: '全屏打开', btnSize: 'sm', onTap: () => this.expand() })
      }
      if (this.canCollapse) {
        IconBtn({ icon: 'panelClose', label: '收起助手', btnSize: 'sm', onTap: () => this.onCollapse() })
      }
      if (this.canClose && !this.embedded) {
        IconBtn({ icon: 'close', label: str.actionClose, btnSize: 'sm', onTap: () => this.onClose() })
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ left: 12, right: 8, top: 6, bottom: 6 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  userBubble(text: string) {
    Row() {
      Text(text)
        .fontSize(fsOf('bodySm'))
        .lineHeight(22)
        .fontColor($r('app.color.text_primary'))
        .padding({ left: 14, right: 14, top: 10, bottom: 10 })
        .borderRadius({ topLeft: 18, topRight: 18, bottomLeft: 18, bottomRight: 6 })
        .backgroundColor($r('app.color.bg_sunken'))
        .constraintSize({ maxWidth: '85%' })
    }
    .width('100%')
    .justifyContent(FlexAlign.End)
  }

  @Builder
  refsRow(refs: Ref[]) {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.firstRefs(refs), (r: Ref, i: number) => {
        Row() {
          RefChip({ source: r })
        }
        .margin({ right: 8, bottom: 8 })
      }, (r: Ref, i: number) => `rf-${i}-${r.material_id}-${r.page}`)
    }
    .width('100%')
  }

  @Builder
  memoryRow(item: MemoryItem) {
    Row({ space: 6 }) {
      Icon({ name: 'brain', dim: 16, tone: 'secondary' })
      Text(str.remembered(item.text))
        .fontSize(fsOf('caption'))
        .lineHeight(lhOf('caption'))
        .fontColor($r('app.color.text_secondary'))
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  messageView(m: Message) {
    if (m.role === 'user') {
      this.userBubble(m.text)
    } else {
      Column({ space: 10 }) {
        if (this.toolSummary(m) !== '') {
          Row({ space: 6 }) {
            Icon({ name: 'check', dim: 16, tone: 'tertiary' })
            Text(this.toolSummary(m))
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_tertiary'))
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        if (m.text !== '') {
          RichTxt({ text: m.text, variant: 'bodySm' })
        }
        if (m.refs.length > 0) {
          this.refsRow(m.refs)
        }
        ForEach(m.cards, (c: Card) => {
          ChatCard({ card: c, h: this.handlers })
        }, (c: Card) => `mc-${m.id}-${c.id}`)
        ForEach(m.memory, (item: MemoryItem) => {
          this.memoryRow(item)
        }, (item: MemoryItem) => `mm-${item.id}`)
        if (m.status === 'stopped') {
          Text(str.assistantStopped)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_tertiary'))
        }
        if (m.error !== null) {
          Text(m.error.message)
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.danger'))
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  liveView(live: LiveReply) {
    Column({ space: 10 }) {
      if (live.tools.length > 0) {
        Row({ space: 6 }) {
          Icon({ name: live.hasRunning() ? 'hourglass' : 'check', dim: 16, tone: 'tertiary' })
          Text(this.liveToolsText(live))
            .fontSize(fsOf('caption'))
            .fontColor(live.hasRunning() ? $r('app.color.accent') : $r('app.color.text_tertiary'))
            .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      if (live.text !== '' || !live.done) {
        Column({ space: 4 }) {
          if (live.text !== '') {
            RichTxt({ text: live.text, variant: 'bodySm' })
          }
          if (!live.done) {
            Row()
              .width(6)
              .height(14)
              .borderRadius(1)
              .backgroundColor($r('app.color.accent'))
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      if (live.refs.length > 0) {
        this.refsRow(live.refs)
      }
      ForEach(live.cards, (c: Card) => {
        ChatCard({ card: c, h: this.handlers })
      }, (c: Card) => `lc-${c.id}`)
      ForEach(live.memory, (item: MemoryItem) => {
        this.memoryRow(item)
      }, (item: MemoryItem) => `lm-${item.id}`)
      if (live.hasError) {
        Row({ space: 6 }) {
          Icon({ name: 'warning', dim: 16, tone: 'danger' })
          Text(live.errorMessage)
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.danger'))
            .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  failedView(f: FailedSend) {
    Row({ space: 8 }) {
      Icon({ name: 'warning', dim: 16, tone: 'danger' })
      Text(str.assistantUnsent)
        .fontSize(fsOf('bodySm'))
        .fontColor($r('app.color.danger'))
      Btn({
        label: str.assistantResend,
        variant: 'text',
        btnSize: 'sm',
        onTap: () => this.send(f.text, f.command, ''),
      })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  emptyView() {
    Column({ space: 12 }) {
      Text(str.assistantSuggestions)
        .fontSize(fsOf('caption'))
        .fontColor($r('app.color.text_tertiary'))
        .width('100%')
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.suggestions(), (t: string) => {
          Row() {
            Chip({ label: t, onTap: () => this.tapSuggestion(t) })
          }
          .margin({ right: 8, bottom: 8 })
        }, (t: string) => `sg-${t}`)
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  composer() {
    Column({ space: 8 }) {
      if (this.commands().length > 0) {
        Column({ space: 2 }) {
          ForEach(this.commands(), (c: CommandItem, i: number) => {
            Row({ space: 10 }) {
              Text(c.cmd)
                .fontSize(fsOf('bodySm'))
                .fontColor($r('app.color.accent'))
              Text(c.label)
                .fontSize(fsOf('bodySm'))
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
            }
            .width('100%')
            .height(40)
            .padding({ left: 10, right: 10 })
            .borderRadius(10)
            .backgroundColor(i === this.cmdIndex ? $r('app.color.bg_sunken') : Color.Transparent)
            .alignItems(VerticalAlign.Center)
            .onClick(() => this.tapCommand(c))
          }, (c: CommandItem) => `cmd-${c.cmd}`)
        }
        .width('100%')
        .padding(4)
        .borderRadius(14)
        .backgroundColor($r('app.color.bg_raised'))
        .border({ width: 1, color: $r('app.color.line') })
      }

      if (this.chips().length > 0) {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.chips(), (c: ContextChip) => {
            Row({ space: 4 }) {
              Text(c.label)
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.accent'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .constraintSize({ maxWidth: 180 })
              Row() {
                Icon({ name: 'close', dim: 14, tone: 'accent' })
              }
              .width(20)
              .height(20)
              .borderRadius(10)
              .justifyContent(FlexAlign.Center)
              .onClick(() => this.hideChip(c.key))
              .accessibilityText(`不带上：${c.label}`)
            }
            .height(26)
            .padding({ left: 10, right: 4 })
            .borderRadius(999)
            .backgroundColor($r('app.color.accent_soft'))
            .alignItems(VerticalAlign.Center)
            .margin({ right: 6, bottom: 6 })
          }, (c: ContextChip) => `ctx-${c.key}`)
        }
        .width('100%')
      }

      Row({ space: 4 }) {
        TextInput({ text: this.text, placeholder: str.assistantPlaceholder })
          .fontSize(fsOf('bodySm'))
          .fontColor($r('app.color.text_primary'))
          .placeholderColor($r('app.color.text_tertiary'))
          .backgroundColor(Color.Transparent)
          .padding({ left: 8, right: 8, top: 8, bottom: 8 })
          .layoutWeight(1)
          .onChange((v: string) => this.onText(v))
          .onSubmit(() => this.submitInput())
          .accessibilityText(str.assistantPlaceholder)
        if (this.chat.isBusy()) {
          IconBtn({
            icon: 'stop',
            label: str.actionStop,
            bg: 'sunken',
            onTap: () => this.chat.stop(),
          })
        } else {
          IconBtn({
            icon: 'send',
            label: str.actionSend,
            bg: 'accent',
            disabled: this.text.trim() === '' || !this.hasThread(),
            onTap: () => this.submitInput(),
          })
        }
      }
      .width('100%')
      .constraintSize({ minHeight: 44 })
      .padding({ left: 8, right: 4, top: 4, bottom: 4 })
      .borderRadius(22)
      .backgroundColor($r('app.color.bg_sunken'))
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 12 })
    .border({ width: { top: 1 }, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      this.head()
      if (this.historyOpen || this.modelOpen) {
        Column() {
          this.dropdownPanel()
        }
        .width('100%')
        .padding({ left: 8, right: 8, bottom: 4 })
      }
      Scroll(this.scroller) {
        Column({ space: 20 }) {
          if (this.loading && this.messages().length === 0) {
            Column({ space: 12 }) {
              Skeleton({ boxHeight: 40, boxWidth: '70%', radius: 16 })
              Skeleton({ boxHeight: 64, radius: 16 })
            }
            .width('100%')
          }
          if (this.hasThread() && !this.loading && this.messages().length === 0 && this.chat.pending === null) {
            this.emptyView()
          }
          ForEach(this.messages(), (m: Message) => {
            this.messageView(m)
          }, (m: Message) => this.messageKey(m))
          if (this.chat.pending !== null) {
            this.userBubble(this.chat.pending.text)
          }
          if (this.chat.live !== null) {
            this.liveView(this.chat.live)
          }
          if (this.chat.failed !== null) {
            this.failedView(this.chat.failed)
          }
        }
        .width('100%')
        .padding(16)
        .onAreaChange(() => {
          this.scrollBottom();
        })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)

      this.composer()
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_surface'))
  }
}
