// 作答（全屏）：手机和快练、复习是单题模式；平板和电脑上的模拟卷是整卷模式（06 第 12 节）。
// 先出后核：第一道出好就能做，其余题位逐个亮起（M5）；核对中的题照常作答。
import { attempt as apiAttempt, finish as apiFinish, grade as apiGrade, report as apiReport, resume as apiResume, retryJob, session as apiSession, setPosition as apiSetPosition, settings as apiSettings } from '../api/Api';
import { Json } from '../api/Http';
import { Attempt, MasteryChange, Question, ResumeInput, Session, Settings } from '../model/Types';
import { breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { clock } from '../common/Format';
import { kpStateText, reportText, str } from '../common/Strings';
import { confirmDialog } from '../ui/Dialogs';
import { iconRes } from '../ui/Icons';
import { AreaField, Btn, ErrorView, fsOf, gutter, Icon, IconBtn, lhOf, Notice, Skeleton } from '../ui/Kit';
import { KpCell } from '../ui/KnowledgeMap';
import { ItemRow } from '../ui/List';
import { QuestionBody, QuestionMeta, SelfGrade, SolutionView, Verdict } from '../ui/Question';
import { HintPanel } from '../features/session/HintPanel';

const REPORT_KINDS: string[] = ['wrong_answer', 'wrong_solution', 'out_of_scope', 'unclear', 'wrong_ref'];

@ComponentV2
export struct SessionPage {
  @Local session: Session | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local index: number = -1;
  @Local drafts: Record<string, string> = {};
  @Local marks: Record<string, string> = {};
  @Local fb: string = '';
  @Local changes: Record<string, MasteryChange[]> = {};
  @Local hintOpen: boolean = false;
  @Local reportOpen: boolean = false;
  @Local timeUp: boolean = false;
  @Local timerHidden: boolean = false;
  @Local paperPref: boolean | null = null;
  @Local scratch: string = '';
  @Local nudge: string = '';
  @Local busy: boolean = false;
  @Local now: number = 0;
  @Local settings: Settings | null = null;
  private pollTimer = -1;
  private clockTimer = -1;
  private nudgeTimer = -1;
  private posTimer = -1;
  private shownAt: number = 0;
  private wrongStreakMap: Map<string, number> = new Map<string, number>();
  private versionsMap: Map<string, number> = new Map<string, number>();
  private nudgedSet: Set<string> = new Set<string>();

  aboutToAppear(): void {
    this.now = Date.now();
    this.shownAt = this.now;
    void this.load(true);
    apiSettings().then((s: Settings) => {
      this.settings = s;
    }).catch(() => {
      // 忽略
    });
    this.clockTimer = setInterval(() => {
      this.tickClock();
    }, 1000);
    this.pollTimer = setInterval(() => {
      if (this.session !== null && this.hasPending() && !this.busy) void this.refresh();
    }, 2000);
    this.nudgeTimer = setInterval(() => {
      this.checkNudge();
    }, 5000);
  }

  aboutToDisappear(): void {
    if (this.pollTimer >= 0) clearInterval(this.pollTimer);
    if (this.clockTimer >= 0) clearInterval(this.clockTimer);
    if (this.nudgeTimer >= 0) clearInterval(this.nudgeTimer);
    if (this.posTimer >= 0) clearTimeout(this.posTimer);
  }

  sid(): string {
    const s = nav.param.sid;
    return s !== undefined ? s : '';
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      const s = await apiSession(this.sid());
      this.applyFresh(s);
      if (this.index < 0 && initial) {
        const qs = this.questions();
        const firstOpen = this.firstOpenIndex(qs);
        if (s.position > 0) {
          this.index = Math.min(s.position, Math.max(0, qs.length - 1));
        } else {
          this.index = Math.max(0, firstOpen);
        }
      }
      if (s.status === 'finished') {
        nav.replace(`/session/${this.sid()}/result`);
      }
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  async refresh(): Promise<void> {
    try {
      const s = await apiSession(this.sid());
      this.applyFresh(s);
      if (s.status === 'finished') nav.replace(`/session/${this.sid()}/result`);
    } catch (e) {
      // 轮询失败忽略
    }
  }

  applyFresh(s: Session): void {
    for (const x of s.questions) {
      const before = this.versionsMap.get(x.id);
      if (before !== undefined && x.version > before && x.replaced && x.attempt === null) {
        ui.toast(str.sessionReplaced);
      }
      this.versionsMap.set(x.id, x.version);
    }
    this.session = s;
    this.applyContext();
  }

  firstOpenIndex(qs: Question[]): number {
    for (let n = 0; n < qs.length; n += 1) {
      if (qs[n].attempt === null) return n;
    }
    return 0;
  }

  applyContext(): void {
    const s = this.session;
    const q = this.q();
    if (s === null || q === null) return;
    const ctx = new PageContext();
    ctx.route = `/session/${this.sid()}`;
    if (s.course_id !== null) ctx.course_id = s.course_id;
    ctx.session_id = this.sid();
    ctx.question_id = q.id;
    ctx.chips = [new ContextChip('question_id', `第 ${this.i() + 1} 题`)];
    ui.setContext(ctx);
  }

  questions(): Question[] {
    const s = this.session;
    if (s === null) return [];
    const out: Question[] = [];
    for (const q of s.questions) {
      if (q.status !== 'hidden') out.push(q);
    }
    return out;
  }

  i(): number {
    const n = this.questions().length;
    if (n === 0) return 0;
    const idx = this.index < 0 ? 0 : this.index;
    return Math.min(idx, n - 1);
  }

  q(): Question | null {
    const qs = this.questions();
    if (qs.length === 0) return null;
    return qs[this.i()];
  }

  qStatus(): string {
    const q = this.q();
    return q !== null ? q.status : 'none';
  }

  qId(): string {
    const q = this.q();
    return q !== null ? q.id : '';
  }

  qSelfGrading(): boolean {
    const q = this.q();
    if (q === null || q.attempt === null || q.attempt.state !== 'needs_self_grade') return false;
    return q.solution !== null && q.solution.rubric !== null;
  }

  qAttempted(): boolean {
    const q = this.q();
    return q !== null && q.attempt !== null;
  }

  qShowSolution(): boolean {
    const q = this.q();
    return q !== null && (q.attempt !== null || q.peeked);
  }

  qPaperHints(): boolean {
    const q = this.q();
    return this.paper() && q !== null && q.hints.length > 0 && q.attempt === null;
  }

  jobStage(): string {
    const s = this.session;
    if (s !== null && s.job !== null && s.job.stage !== null) return s.job.stage;
    return str.sessionPreparing;
  }

  canRetry(): boolean {
    const s = this.session;
    return s !== null && s.job !== null && s.job.error !== null && s.job.error.retryable;
  }

  courseIdOf(): string {
    const s = this.session;
    return s !== null && s.course_id !== null ? s.course_id : '';
  }

  paper(): boolean {
    const s = this.session;
    if (this.compact()) return false;
    if (this.paperPref !== null) return this.paperPref;
    return s !== null && s.kind === 'mock';
  }

  hasPending(): boolean {
    const s = this.session;
    if (s === null) return false;
    for (const q of s.questions) {
      if (q.status === 'pending' || q.check === 'checking') return true;
    }
    return false;
  }

  answeredCount(): number {
    let n = 0;
    for (const q of this.questions()) {
      if (q.attempt !== null) n += 1;
    }
    return n;
  }

  unanswered(): number {
    let n = 0;
    for (const q of this.questions()) {
      if (q.status === 'ready' && q.attempt === null) n += 1;
    }
    return n;
  }

  remaining(): number | null {
    const s = this.session;
    if (s === null || s.time_limit_min === null || s.started_at === null) return null;
    const started = Date.parse(s.started_at);
    if (Number.isNaN(started)) return null;
    return s.time_limit_min * 60 - (this.now - started) / 1000;
  }

  remText(): string {
    const r = this.remaining();
    return r !== null ? clock(Math.max(0, Math.floor(r))) : '';
  }

  timerLow(): boolean {
    const r = this.remaining();
    return r !== null && r < 300;
  }

  tickClock(): void {
    this.now = Date.now();
    const r = this.remaining();
    const s = this.session;
    if (r !== null && r <= 0 && !this.timeUp && s !== null && s.status !== 'finished') {
      this.timeUp = true;
      confirmDialog(this.getUIContext(), str.sessionTimeUp, `已做 ${this.answeredCount()} 道，还有 ${this.unanswered()} 道没做。`,
        str.actionHandIn, () => {
          this.timeUp = false;
          void this.finish();
        }, str.sessionKeepGoing, () => {
          this.timeUp = false;
        });
    }
  }

  checkNudge(): void {
    const s = this.session;
    const q = this.q();
    if (s === null || q === null || q.attempt !== null || q.status !== 'ready') return;
    if (this.settings !== null && !this.settings.proactive_hints) return;
    if (this.nudgedSet.has(q.id) || this.nudge === q.id) return;
    const streak = this.wrongStreakMap.get(q.kp.id);
    if (streak !== undefined && streak >= 2) {
      this.nudgedSet.add(q.id);
      this.nudge = q.id;
      return;
    }
    if (Date.now() - this.shownAt >= 180000) {
      this.nudgedSet.add(q.id);
      this.nudge = q.id;
    }
  }

  draftOf(id: string): string {
    const v = this.drafts[id];
    return v === undefined ? '' : v;
  }

  setDraft(id: string, v: string): void {
    const next: Record<string, string> = {};
    for (const k of Object.keys(this.drafts)) next[k] = this.drafts[k];
    next[id] = v;
    this.drafts = next;
  }

  setMark(id: string, value: string): void {
    const next: Record<string, string> = {};
    for (const k of Object.keys(this.marks)) next[k] = this.marks[k];
    next[id] = value;
    this.marks = next;
  }

  changesOf(id: string): MasteryChange[] {
    const c = this.changes[id];
    return c === undefined ? [] : c;
  }

  setChanges(id: string, list: MasteryChange[]): void {
    const next: Record<string, MasteryChange[]> = {};
    for (const k of Object.keys(this.changes)) next[k] = this.changes[k];
    next[id] = list;
    this.changes = next;
  }

  patch(next: Question): void {
    const s = this.session;
    if (s === null) return;
    const qs: Question[] = [];
    for (const q of s.questions) qs.push(q.id === next.id ? next : q);
    const copy: Session = {
      id: s.id,
      kind: s.kind,
      course_id: s.course_id,
      title: s.title,
      status: s.status,
      created_at: s.created_at,
      started_at: s.started_at,
      finished_at: s.finished_at,
      time_limit_min: s.time_limit_min,
      position: s.position,
      task_id: s.task_id,
      job: s.job,
      questions: qs,
      score: s.score,
      total: s.total,
    };
    this.session = copy;
  }

  bumpWrong(kpId: string, ok: boolean): void {
    if (ok) {
      this.wrongStreakMap.set(kpId, 0);
    } else {
      const cur = this.wrongStreakMap.get(kpId);
      this.wrongStreakMap.set(kpId, cur !== undefined ? cur + 1 : 1);
    }
  }

  async submit(): Promise<void> {
    const q = this.q();
    if (q === null || q.attempt !== null || q.status !== 'ready' || this.busy) return;
    const draft = this.draftOf(q.id);
    if (q.type === 'single' && draft === '') return;
    this.busy = true;
    try {
      const r = await apiAttempt(q.id, draft !== '' ? draft : null);
      this.patch(r.question);
      this.setChanges(q.id, r.mastery);
      const a = r.question.attempt;
      if (a !== null && a.state === 'graded') {
        const ok = a.correct === true;
        this.fb = ok ? 'correct' : 'wrong';
        this.bumpWrong(q.kp.id, ok);
      }
      if (a !== null && a.marks !== null) {
        const next: Record<string, string> = {};
        for (const k of Object.keys(a.marks)) next[k] = a.marks[k];
        this.marks = next;
      }
      if (r.mastery.length > 0) data.invalidate(['map', 'course']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  async grade(): Promise<void> {
    const q = this.q();
    if (q === null || this.busy) return;
    this.busy = true;
    try {
      const r = await apiGrade(q.id, this.marks);
      this.patch(r.question);
      this.setChanges(q.id, r.mastery);
      const a = r.question.attempt;
      const score = a !== null && a.score !== null ? a.score : 0;
      this.bumpWrong(q.kp.id, score >= q.score);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  async finish(): Promise<void> {
    if (this.busy) return;
    this.timeUp = false;
    this.busy = true;
    try {
      await apiFinish(this.sid());
      data.invalidate(['today', 'practice', 'map', 'course', 'courses', 'mistakes', 'insight']);
      nav.replace(`/session/${this.sid()}/result`);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  confirmLabel(): string {
    const s = this.session;
    return s !== null && s.kind === 'mock' ? str.actionHandIn : str.actionFinish;
  }

  askFinish(): void {
    if (this.unanswered() > 0) {
      confirmDialog(this.getUIContext(), str.unanswered(this.unanswered()), '没做的题不计分。', this.confirmLabel(),
        () => {
          void this.finish();
        });
    } else {
      void this.finish();
    }
  }

  next(): void {
    const qs = this.questions();
    const cur = this.i();
    if (cur < qs.length - 1) {
      this.setIndex(cur + 1);
      this.fb = '';
    } else if (this.unanswered() > 0) {
      this.askFinish();
    } else {
      void this.finish();
    }
  }

  setIndex(n: number): void {
    if (this.index === n) return;
    this.index = n;
    this.fb = '';
    this.marks = {};
    this.nudge = '';
    this.shownAt = Date.now();
    if (this.posTimer >= 0) clearTimeout(this.posTimer);
    const target = n;
    this.posTimer = setTimeout(() => {
      apiSetPosition(this.sid(), target).catch(() => {
        // 忽略
      });
      const s = this.session;
      if (s !== null && s.course_id !== null) {
        const body: ResumeInput = {
          kind: 'session',
          course_id: s.course_id,
          session_id: this.sid(),
          position: target,
        };
        apiResume(body).catch(() => {
          // 忽略
        });
      }
    }, 600);
  }

  async retry(): Promise<void> {
    const s = this.session;
    if (s === null || s.job === null) return;
    try {
      await retryJob(s.job.id);
      await this.refresh();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  async doReport(kind: string): Promise<void> {
    const q = this.q();
    this.reportOpen = false;
    if (q === null) return;
    try {
      const r = await apiReport(q.id, kind, null);
      this.patch(r.question);
      ui.toast(str.sessionReportDone);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  exit(): void {
    if (nav.stack.size() > 0) {
      nav.back();
      return;
    }
    const s = this.session;
    if (s !== null && s.course_id !== null) nav.go(`/c/${s.course_id}`);
    else nav.go('/');
  }

  menuItems(): MenuElement[] {
    const items: MenuElement[] = [];
    const q = this.q();
    if (q !== null && q.status === 'ready' && q.attempt === null) {
      items.push({
        value: str.actionReport,
        icon: iconRes('flag'),
        action: () => {
          this.reportOpen = true;
        },
      });
    }
    if (!this.compact()) {
      items.push({
        value: this.paper() ? '单题模式' : '整卷模式',
        icon: iconRes('grid'),
        action: () => {
          this.paperPref = !this.paper();
        },
      });
    }
    if (this.remaining() !== null && this.timerHidden) {
      items.push({
        value: '显示计时',
        icon: iconRes('timer'),
        action: () => {
          this.timerHidden = false;
        },
      });
    }
    items.push({
      value: str.actionFinish,
      icon: iconRes('check'),
      action: () => this.askFinish(),
    });
    return items;
  }

  subLine(): string {
    const n = this.questions().length;
    const s = this.session;
    const head = n > 0 ? `${this.i() + 1}/${n}` : str.sessionPreparing;
    if (s !== null && s.status === 'preparing') return `${head} · ${str.sessionPreparing}`;
    return head;
  }

  progressPct(): string {
    const n = this.questions().length;
    if (n === 0) return '0%';
    return `${Math.round((this.answeredCount() / n) * 100)}%`;
  }

  primaryLabel(): string {
    const q = this.q();
    const s = this.session;
    if (q === null || q.status !== 'ready') return str.actionNext;
    if (q.attempt === null) return str.actionSubmit;
    const a = q.attempt;
    if (a.state === 'needs_self_grade' && q.solution !== null && q.solution.rubric !== null) return str.actionConfirm;
    if (this.i() < this.questions().length - 1) return str.actionNext;
    return s !== null && s.kind === 'mock' ? str.actionHandIn : str.actionFinish;
  }

  primaryDisabled(): boolean {
    const q = this.q();
    if (q === null || q.status !== 'ready') return q === null || q.status === 'pending';
    if (q.attempt === null) return q.type === 'single' && this.draftOf(q.id) === '';
    return false;
  }

  primaryLoading(): boolean {
    const q = this.q();
    if (q === null || q.status !== 'ready') return false;
    return this.busy;
  }

  primaryTap(): void {
    const q = this.q();
    if (q === null || q.status !== 'ready') {
      this.next();
      return;
    }
    if (q.attempt === null) {
      void this.submit();
      return;
    }
    const a = q.attempt;
    if (a.state === 'needs_self_grade' && q.solution !== null && q.solution.rubric !== null) {
      void this.grade();
      return;
    }
    this.next();
  }

  helpDisabled(): boolean {
    const q = this.q();
    return q === null || q.status !== 'ready' || q.attempt !== null;
  }

  showNudge(): boolean {
    const q = this.q();
    return q !== null && this.nudge === q.id && q.attempt === null;
  }

  // ---- 构建 ----

  @Builder
  topBar() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        IconBtn({ icon: 'close', label: str.sessionExit, onTap: () => this.exit() })
        Column({ space: 2 }) {
          Text(this.session !== null ? this.session.title : ' ')
            .fontSize(fsOf('h3'))
            .lineHeight(lhOf('h3'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.subLine())
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (this.remaining() !== null && !this.timerHidden) {
          Row({ space: 4 }) {
            Icon({ name: 'timer', dim: 16, tone: this.timerLow() ? 'danger' : 'secondary' })
            Text(this.remText())
              .fontSize(fsOf('bodySm'))
              .fontWeight(FontWeight.Medium)
              .fontColor(this.timerLow() ? $r('app.color.danger') : $r('app.color.text_primary'))
          }
          .padding({ left: 10, right: 10, top: 6, bottom: 6 })
          .borderRadius(999)
          .backgroundColor(this.timerLow() ? $r('app.color.danger_soft') : $r('app.color.bg_sunken'))
          .alignItems(VerticalAlign.Center)
          .accessibilityText(`剩余时间 ${this.remText()}，点一下隐藏`)
          .onClick(() => {
            this.timerHidden = true;
          })
        }

        Row() {
          IconBtn({ icon: 'more', label: str.actionMore })
        }
        .hitTestBehavior(HitTestMode.Block)
        .bindMenu(this.menuItems())
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .borderRadius(2)
          .backgroundColor($r('app.color.line_strong'))
        Row()
          .width(this.progressPct())
          .height(4)
          .borderRadius(2)
          .backgroundColor($r('app.color.accent'))
      }
      .width('100%')
    }
    .width('100%')
    .constraintSize({ maxWidth: 1120 })
    .padding({ top: 8, bottom: 8, left: gutter(), right: gutter() })
  }

  @Builder
  masteryRow(c: MasteryChange) {
    Row({ space: 8 }) {
      KpCell({ state: c.from, dim: 14 })
      Icon({ name: 'chevronRight', dim: 16, tone: 'tertiary' })
      KpCell({ state: c.to, dim: 14 })
      Text(`${c.title}：${kpStateText(c.from)} → ${kpStateText(c.to)}`)
        .fontSize(fsOf('bodySm'))
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  slot() {
    if (this.q() === null) {
      if (this.error !== '' && this.session === null) {
        ErrorView({
          message: this.error,
          onRetry: () => {
            void this.load(true);
          },
        })
      } else {
        Skeleton({ boxHeight: 240, radius: 20 })
      }
    } else if (this.qStatus() === 'pending') {
      Column({ space: 12 }) {
        Text(this.jobStage())
          .fontSize(fsOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
        Skeleton({ boxHeight: 20, boxWidth: '70%' })
        Skeleton({ boxHeight: 16 })
        Skeleton({ boxHeight: 52, radius: 14 })
        Skeleton({ boxHeight: 52, radius: 14 })
      }
      .width('100%')
      .padding(20)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .alignItems(HorizontalAlign.Start)
    } else if (this.qStatus() === 'failed') {
      Column({ space: 12 }) {
        Notice({ text: str.sessionFailed, tone: 'warn', icon: 'warning' })
        if (this.canRetry()) {
          Btn({
            label: '继续出题',
            variant: 'secondary',
            icon: 'retry',
            onTap: () => {
              void this.retry();
            },
          })
        }
      }
      .width('100%')
      .padding(20)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .alignItems(HorizontalAlign.Start)
    } else {
      Column({ space: 16 }) {
        QuestionMeta({ q: this.q() as Question })
        QuestionBody({
          q: this.q() as Question,
          draft: this.draftOf(this.qId()),
          onDraft: (v: string) => {
            const id = this.qId();
            if (id !== '') this.setDraft(id, v);
          },
          onSubmitEnter: () => {
            void this.submit();
          },
        })
        if (this.qAttempted()) {
          Verdict({ q: this.q() as Question })
        }
        ForEach(this.changesOf(this.qId()), (c: MasteryChange) => {
          this.masteryRow(c)
        }, (c: MasteryChange) => `mc-${c.kp_id}-${c.from}-${c.to}`)

        if (this.qSelfGrading()) {
          SelfGrade({
            q: this.q() as Question,
            marks: this.marks,
            onMark: (id: string, value: string) => this.setMark(id, value),
          })
        }
        if (this.qShowSolution()) {
          SolutionView({
            q: this.q() as Question,
            courseId: this.courseIdOf(),
          })
        }
        if (this.qPaperHints()) {
          HintPanel({
            q: this.q() as Question,
            onQuestion: (nq: Question) => this.patch(nq),
          })
        }
      }
      .width('100%')
      .padding(20)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .alignItems(HorizontalAlign.Start)
    }
  }

  cellBg(n: number): ResourceColor {
    const qs = this.questions();
    if (n >= qs.length) return $r('app.color.bg_sunken');
    const x = qs[n];
    if (n === this.i()) return $r('app.color.accent');
    if (x.status === 'failed') return $r('app.color.danger_soft');
    if (x.attempt !== null) return $r('app.color.accent_soft');
    return $r('app.color.bg_sunken');
  }

  cellFg(n: number): ResourceColor {
    return n === this.i() ? $r('app.color.on_accent') : $r('app.color.text_primary');
  }

  @Builder
  grid() {
    Column({ space: 8 }) {
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.questions(), (x: Question, n: number) => {
          Stack({ alignContent: Alignment.TopEnd }) {
            Text(`${n + 1}`)
              .fontSize(fsOf('bodySm'))
              .fontWeight(FontWeight.Medium)
              .fontColor(this.cellFg(n))
              .width(36)
              .height(36)
              .textAlign(TextAlign.Center)
            if (x.status === 'ready' && x.check === 'checking') {
              Row()
                .width(6)
                .height(6)
                .borderRadius(3)
                .backgroundColor($r('app.color.text_primary'))
                .margin({ top: 3, right: 3 })
            }
          }
          .width(36)
          .height(36)
          .borderRadius(10)
          .backgroundColor(this.cellBg(n))
          .margin({ right: 6, bottom: 6 })
          .accessibilityText(`第 ${n + 1} 题${x.attempt !== null ? '，已答' : ''}`)
          .onClick(() => this.setIndex(n))
        }, (x: Question, n: number) => `gc-${x.id}-${n}-${this.i() === n ? 'cur' : ''}-${x.status}-${x.attempt !== null ? 'a' : ''}-${data.version}`)
      }
      .width('100%')
    }
    .width(120)
    .padding(10)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  scratchPanel() {
    Column({ space: 8 }) {
      Text(str.sessionScratch)
        .fontSize(fsOf('caption'))
        .fontColor($r('app.color.text_tertiary'))
        .width('100%')
      AreaField({
        value: this.scratch,
        placeholder: '草稿区，只在这台设备上',
        minHeight: 120,
        onInput: (v: string) => {
          this.scratch = v;
        },
      })
    }
    .width(200)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  bodyArea() {
    if (this.paper()) {
      Row({ space: 16 }) {
        this.grid()
        Column() {
          this.slot()
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        this.scratchPanel()
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    } else {
      Column() {
        this.slot()
      }
      .width('100%')
      .constraintSize({ maxWidth: 720 })
    }
  }

  @Builder
  foot() {
    Row({ space: 12 }) {
      Column({ space: 4 }) {
        if (this.showNudge()) {
          Text(str.sessionStuck)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.warning'))
        }
        Btn({
          label: str.actionHelp,
          variant: 'neutral',
          btnSize: 'lg',
          icon: 'hint',
          disabled: this.helpDisabled(),
          onTap: () => {
            this.nudge = '';
            this.hintOpen = true;
          },
        })
      }
      .alignItems(HorizontalAlign.Start)

      Column() {
        Btn({
          label: this.primaryLabel(),
          variant: 'primary',
          btnSize: 'lg',
          fill: true,
          loading: this.primaryLoading(),
          disabled: this.primaryDisabled(),
          onTap: () => this.primaryTap(),
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .constraintSize({ maxWidth: 1120 })
    .padding({ top: 10, bottom: 16, left: gutter(), right: gutter() })
    .alignItems(VerticalAlign.Bottom)
  }

  @Builder
  hintSheet() {
    if (this.hintOpen && this.q() !== null) {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.hintOpen = false;
          })
        Column({ space: 12 }) {
          Row() {
            Text(str.actionHelp)
              .fontSize(fsOf('h3'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            IconBtn({
              icon: 'close',
              label: str.actionClose,
              onTap: () => {
                this.hintOpen = false;
              },
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          Scroll() {
            HintPanel({
              q: this.q() as Question,
              onQuestion: (nq: Question) => this.patch(nq),
            })
          }
          .constraintSize({ maxHeight: '70%' })
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .constraintSize({ maxWidth: 560 })
        .padding({ left: 16, right: 16, top: 12, bottom: 20 })
        .borderRadius({ topLeft: 24, topRight: 24 })
        .backgroundColor($r('app.color.bg_raised'))
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  reportSheet() {
    if (this.reportOpen) {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.reportOpen = false;
          })
        Column({ space: 8 }) {
          Text(str.sessionReportTitle)
            .fontSize(fsOf('h3'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 8 })
          Column() {
            ForEach(REPORT_KINDS, (k: string, n: number) => {
              ItemRow({
                title: reportText(k),
                divider: n > 0,
                onTap: () => {
                  void this.doReport(k);
                },
              })
            }, (k: string) => `rp-${k}`)
          }
          .width('100%')
          .padding({ bottom: 16 })
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .borderRadius({ topLeft: 24, topRight: 24 })
        .backgroundColor($r('app.color.bg_raised'))
      }
      .width('100%')
      .height('100%')
    }
  }

  build() {
    Stack() {
      Column() {
        Row() {
          this.topBar()
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)

        Scroll() {
          Row() {
            Column() {
              this.bodyArea()
            }
            .width('100%')
            .padding({ top: 8, bottom: 24 })
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ left: gutter(), right: gutter() })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        Row() {
          this.foot()
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_page'))

      this.hintSheet()
      this.reportSheet()
    }
    .width('100%')
    .height('100%')
  }
}
