// 对话卡片：改动（撤销）、提议（确认）、题目、练习、讲解、地图、日程、任务、资料、用量、连接、插件（移植自 client/src/features/assistant/Cards.tsx）。
import { attempt as apiAttempt, courses as apiCourses, grade as apiGrade, resolveProposal, stopTask, undo as apiUndo } from '../../api/Api';
import { Block, Card, CardChangeRow, CardDay, CardStep, NewSession, Question, Ref, Task, TemplateNode } from '../../model/Types';
import { data, errorText, nav, runUndo, ui } from '../../store/Stores';
import { duration, money, relativeDay, tokens } from '../../common/Format';
import { str, materialKindText } from '../../common/Strings';
import { startSession } from '../Start';
import { Blocks, RefChip } from '../../ui/Blocks';
import { Btn, courseColorRes, fsOf, Icon, lhOf, ProgressBar, Tag } from '../../ui/Kit';
import { KnowledgeMap } from '../../ui/KnowledgeMap';
import { QuestionBody, SelfGrade, SolutionView, Verdict } from '../../ui/Question';

export class CardHandlers {
  threadId: string = '';
  ask: (text: string, command: string, kpId: string) => void = (text: string, command: string, kpId: string) => {};
  resend: () => void = () => {};
  leave: () => void = () => {};
}

@ComponentV2
export struct ChatCard {
  @Require @Param card: Card;
  @Require @Param h: CardHandlers;

  @Local busy: boolean = false;
  @Local colors: Record<string, number> = {};

  aboutToAppear(): void {
    if (this.card.kind === 'schedule') void this.loadColors();
  }

  async loadColors(): Promise<void> {
    try {
      const list = await apiCourses();
      const map: Record<string, number> = {};
      for (const c of list) map[c.id] = c.color;
      this.colors = map;
    } catch (e) {
      // 颜色拿不到就用默认色
    }
  }

  title(): string {
    return this.card.title !== undefined ? this.card.title : '';
  }

  changes(): CardChangeRow[] {
    return this.card.changes !== undefined ? this.card.changes : [];
  }

  refs(): Ref[] {
    return this.card.refs !== undefined ? this.card.refs : [];
  }

  blocks(): Block[] {
    return this.card.blocks !== undefined ? this.card.blocks : [];
  }

  days(): CardDay[] {
    return this.card.days !== undefined ? this.card.days : [];
  }

  steps(): CardStep[] {
    return this.card.steps !== undefined ? this.card.steps : [];
  }

  state(): string {
    return this.card.state !== undefined ? this.card.state : '';
  }

  href(): string {
    return this.card.href !== undefined && this.card.href !== null ? this.card.href : '';
  }

  kpId(): string {
    return this.card.kp_id !== undefined && this.card.kp_id !== null ? this.card.kp_id : '';
  }

  jobId(): string {
    return this.card.job_id !== undefined && this.card.job_id !== null ? this.card.job_id : '';
  }

  courseId(): string {
    return this.card.course_id !== undefined ? this.card.course_id : '';
  }

  hasQuestion(): boolean {
    return this.card.question !== undefined;
  }

  question(): Question | null {
    return this.card.question !== undefined ? this.card.question : null;
  }

  hasMaterial(): boolean {
    return this.card.material !== undefined;
  }

  hasTemplate(): boolean {
    return this.card.template !== undefined;
  }

  template(): TemplateNode | null {
    return this.card.template !== undefined ? this.card.template : null;
  }

  hasChapter(): boolean {
    return this.card.chapter !== undefined;
  }

  chapterTitle(): string {
    return this.card.chapter !== undefined ? this.card.chapter.title : '';
  }

  chapterCount(): string {
    const ch = this.card.chapter;
    return ch !== undefined ? `${ch.mastered}/${ch.total}` : '';
  }

  materialTitle(): string {
    return this.card.material !== undefined ? this.card.material.title : '';
  }

  materialKind(): string {
    return this.card.material !== undefined ? materialKindText(this.card.material.kind) : '';
  }

  materialCourseId(): string {
    return this.card.material !== undefined ? this.card.material.course_id : '';
  }

  materialOrganizing(): boolean {
    return this.card.material !== undefined && this.card.material.status !== 'ready';
  }

  materialProgress(): number {
    const m = this.card.material;
    if (m === undefined) return 0;
    return m.progress !== null ? m.progress : 0;
  }

  materialStage(): string {
    const m = this.card.material;
    if (m === undefined) return '';
    return m.stage !== null ? m.stage : '';
  }

  stepIcon(st: CardStep): string {
    if (st.status === 'done') return 'checkCircle';
    if (st.status === 'failed') return 'wrongCircle';
    if (st.status === 'running') return 'hourglass';
    return 'clock';
  }

  stepTone(st: CardStep): string {
    return st.status === 'done' ? 'success' : 'tertiary';
  }

  colorOf(courseId: string): number {
    const c = this.colors[courseId];
    return c !== undefined ? c : 0;
  }

  connectReason(): string {
    return this.card.reason !== undefined ? this.card.reason : '';
  }

  go(to: string): void {
    this.h.leave();
    if (to !== '') navGo(to);
  }

  async undoChange(): Promise<void> {
    const id = this.card.undo_id;
    if (id === undefined || id === null || this.busy) return;
    this.busy = true;
    try {
      await runUndo(id);
      data.invalidate(['threads']);
    } finally {
      this.busy = false;
    }
  }

  async resolve(accept: boolean): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const r = await resolveProposal(this.card.id, accept);
      data.invalidate(r.affects);
      if (accept) ui.flash(r.affects);
      data.invalidate(['threads']);
    } catch (e) {
      if (accept) ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  async startPractice(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const input: NewSession = {
        kind: this.card.session_kind !== undefined ? this.card.session_kind : 'quick',
        course_id: this.card.course_id !== undefined ? this.card.course_id : null,
        count: this.card.count,
      };
      if (this.card.kp_id !== undefined && this.card.kp_id !== null) input.kp_id = this.card.kp_id;
      const s = await startSession(input);
      if (s !== null) this.h.leave();
    } finally {
      this.busy = false;
    }
  }

  async stopTaskNow(): Promise<void> {
    const jid = this.jobId();
    if (jid === '') return;
    try {
      await stopTask(jid);
      data.invalidate(['threads']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  connect(): void {
    const reason = this.connectReason();
    ui.requestConnect(reason).then((ok: boolean) => {
      if (ok) this.h.resend();
    });
  }

  @Builder
  cardHead(icon: string, tone: string) {
    Row({ space: 8 }) {
      Icon({ name: icon, dim: 18, tone: tone })
      Text(this.title())
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  changeRows() {
    Column({ space: 6 }) {
      ForEach(this.changes(), (c: CardChangeRow, i: number) => {
        Row({ space: 12 }) {
          Text(c.label)
            .fontSize(fsOf('caption'))
            .lineHeight(18)
            .fontColor($r('app.color.text_secondary'))
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Row({ space: 6 }) {
            if (c.from !== '') {
              Text(c.from)
                .fontSize(fsOf('caption'))
                .lineHeight(18)
                .fontColor($r('app.color.text_tertiary'))
                .decoration({ type: TextDecorationType.LineThrough })
            }
            Text(c.to)
              .fontSize(fsOf('caption'))
              .lineHeight(18)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }, (c: CardChangeRow, i: number) => `cr-${i}-${c.label}`)
    }
    .width('100%')
  }

  @Builder
  changeCard() {
    Column({ space: 12 }) {
      this.cardHead('check', 'success')
      Column() {
        this.changeRows()
      }
      .width('100%')
      .opacity(this.state() !== 'applied' ? 0.55 : 1)

      Row({ space: 8 }) {
        if (this.state() === 'applied' && this.card.undo_id !== undefined && this.card.undo_id !== null) {
          Btn({
            label: str.actionUndo,
            variant: 'neutral',
            btnSize: 'sm',
            icon: 'undo',
            loading: this.busy,
            onTap: () => {
              void this.undoChange();
            },
          })
        }
        if (this.state() === 'undone') {
          Text(str.assistantUndone)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_tertiary'))
        }
        if (this.state() === 'expired') {
          Text(str.assistantExpired)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_tertiary'))
        }
        if (this.href() !== '') {
          Btn({ label: str.actionView, variant: 'text', btnSize: 'sm', onTap: () => this.go(this.href()) })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  proposalCard() {
    Column({ space: 12 }) {
      this.cardHead('help', 'accent')
      this.changeRows()
      if (this.card.estimate !== undefined && this.card.estimate !== null) {
        Text(`约 ${tokens(this.card.estimate.tokens_min)}–${tokens(this.card.estimate.tokens_max)} token`)
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_secondary'))
      }
      if (this.state() === 'pending') {
        Row({ space: 8 }) {
          Btn({
            label: str.actionConfirm,
            variant: 'primary',
            btnSize: 'sm',
            loading: this.busy,
            onTap: () => {
              void this.resolve(true);
            },
          })
          Btn({
            label: str.actionCancel,
            variant: 'neutral',
            btnSize: 'sm',
            onTap: () => {
              void this.resolve(false);
            },
          })
        }
        .width('100%')
      } else {
        Text(this.state() === 'accepted' ? str.assistantAccepted : str.assistantDeclined)
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  practiceCard() {
    Column({ space: 12 }) {
      this.cardHead('quick', 'accent')
      Text(`${this.card.count !== undefined ? this.card.count : 0} 道 · 约 ${duration(this.card.minutes !== undefined ? this.card.minutes : 0)}`)
        .fontSize(fsOf('caption'))
        .fontColor($r('app.color.text_secondary'))
      Row() {
        Btn({
          label: str.actionStart,
          variant: 'primary',
          btnSize: 'sm',
          icon: 'play',
          loading: this.busy,
          onTap: () => {
            void this.startPractice();
          },
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  explainCard() {
    Column({ space: 12 }) {
      this.cardHead('learn', 'accent')
      Blocks({ blocks: this.blocks() })
      if (this.refs().length > 0) {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.refs().slice(0, 3), (r: Ref, i: number) => {
            Row() {
              RefChip({ source: r })
            }
            .margin({ right: 8, bottom: 8 })
          }, (r: Ref, i: number) => `er-${i}-${r.material_id}-${r.page}`)
        }
        .width('100%')
      }
      if (this.kpId() !== '') {
        Row({ space: 8 }) {
          Btn({
            label: str.kpSimplify,
            variant: 'neutral',
            btnSize: 'sm',
            onTap: () => this.h.ask(str.kpSimplify, 'simplify', this.kpId()),
          })
          Btn({
            label: str.kpQuizMe,
            variant: 'neutral',
            btnSize: 'sm',
            onTap: () => this.h.ask(str.kpQuizMe, 'quiz', this.kpId()),
          })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  mapCard() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text(this.chapterTitle())
          .fontSize(fsOf('bodySm'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        Text(this.chapterCount())
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.hasChapter()) {
        KnowledgeMap({
          chapters: this.card.chapter !== undefined ? [this.card.chapter] : [],
          courseId: this.courseId(),
          bare: true,
        })
      }

      Row() {
        Btn({
          label: '打开课程',
          variant: 'text',
          btnSize: 'sm',
          onTap: () => this.go(`/c/${this.courseId()}`),
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  scheduleCard() {
    Column({ space: 12 }) {
      this.cardHead('schedule', 'accent')
      ForEach(this.days(), (d: CardDay) => {
        Column({ space: 6 }) {
          Text(relativeDay(d.date))
            .fontSize(fsOf('caption'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_secondary'))
          if (d.tasks.length === 0) {
            Text(str.scheduleFree)
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_tertiary'))
          }
          ForEach(d.tasks.slice(0, 4), (t: Task) => {
            TaskLine({ task: t, color: this.colorOf(t.course_id) })
          }, (t: Task) => `st-${t.id}`)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }, (d: CardDay) => `day-${d.date}`)

      Row() {
        Btn({
          label: '打开日程',
          variant: 'text',
          btnSize: 'sm',
          onTap: () => this.go('/schedule'),
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  taskCard() {
    Column({ space: 12 }) {
      this.cardHead('list', 'accent')
      ForEach(this.steps(), (st: CardStep, i: number) => {
        Row({ space: 8 }) {
          Icon({ name: this.stepIcon(st), dim: 16, tone: this.stepTone(st) })
          Text(st.label)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }, (st: CardStep, i: number) => `step-${i}-${st.label}-${st.status}`)
      if (this.state() === 'running' && this.jobId() !== '') {
        Row() {
          Btn({
            label: str.actionStop,
            variant: 'neutral',
            btnSize: 'sm',
            icon: 'stop',
            onTap: () => {
              void this.stopTaskNow();
            },
          })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  materialCard() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Icon({ name: 'file', dim: 18, tone: 'accent' })
        Text(this.materialTitle())
          .fontSize(fsOf('bodySm'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Tag({ text: this.materialKind() })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.materialOrganizing()) {
        Column({ space: 6 }) {
          ProgressBar({ ratio: this.materialProgress() })
          Text(this.materialStage())
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      Row() {
        Btn({
          label: str.actionView,
          variant: 'text',
          btnSize: 'sm',
          onTap: () => this.go(`/c/${this.materialCourseId()}/materials`),
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  usageCard() {
    Column({ space: 12 }) {
      this.cardHead('gauge', 'accent')
      Row({ space: 16 }) {
        Text(tokens(this.card.tokens !== undefined ? this.card.tokens : 0))
          .fontSize(fsOf('h2'))
          .lineHeight(lhOf('h2'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
        Text(`约 ${money(this.card.cost !== undefined ? this.card.cost : null)}`)
          .fontSize(fsOf('body'))
          .fontColor($r('app.color.text_secondary'))
      }
      .alignItems(VerticalAlign.Bottom)

      Row() {
        Btn({
          label: str.meUsage,
          variant: 'text',
          btnSize: 'sm',
          onTap: () => this.go('/me/ai/usage'),
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  connectCard() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Icon({ name: 'key', dim: 18, tone: 'accent' })
        Text(str.assistantConnectFirst)
          .fontSize(fsOf('bodySm'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.connectReason() !== '') {
        Text(this.connectReason())
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_secondary'))
      }

      Row() {
        Btn({
          label: str.actionConnect,
          variant: 'primary',
          btnSize: 'sm',
          onTap: () => this.connect(),
        })
      }
      .width('100%')
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    if (this.card.kind === 'change') {
      this.changeCard()
    } else if (this.card.kind === 'proposal') {
      this.proposalCard()
    } else if (this.card.kind === 'question') {
      QuestionCardBody({ question: this.question() })
    } else if (this.card.kind === 'practice') {
      this.practiceCard()
    } else if (this.card.kind === 'explain') {
      this.explainCard()
    } else if (this.card.kind === 'map') {
      this.mapCard()
    } else if (this.card.kind === 'schedule') {
      this.scheduleCard()
    } else if (this.card.kind === 'task') {
      this.taskCard()
    } else if (this.card.kind === 'material') {
      if (this.hasMaterial()) {
        this.materialCard()
      }
    } else if (this.card.kind === 'usage') {
      this.usageCard()
    } else if (this.card.kind === 'connect') {
      this.connectCard()
    } else if (this.card.kind === 'plugin') {
      if (this.hasTemplate()) {
        Column() {
          TemplateView({ node: this.template() })
        }
        .width('100%')
        .padding(14)
        .borderRadius(16)
        .backgroundColor($r('app.color.bg_page'))
        .border({ width: 1, color: $r('app.color.line') })
        .alignItems(HorizontalAlign.Start)
      }
    }
  }
}

function navGo(to: string): void {
  nav.go(to);
}

// 日程卡片里的任务行
@ComponentV2
struct TaskLine {
  @Require @Param task: Task;
  @Param color: number = 0;

  build() {
    Row({ space: 8 }) {
      Row()
        .width(4)
        .height(14)
        .borderRadius(2)
        .backgroundColor(courseColorRes(this.color))
      Text(this.task.title)
        .fontSize(fsOf('caption'))
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      Text(`${this.task.minutes} 分钟`)
        .fontSize(fsOf('caption'))
        .fontColor($r('app.color.text_tertiary'))
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}

@ComponentV2
struct QuestionCardBody {
  @Param question: Question | null = null;

  @Local q: Question | null = null;
  @Local draft: string = '';
  @Local marks: Record<string, string> = {};
  @Local busy: boolean = false;

  cur(): Question | null {
    if (this.q !== null) return this.q;
    return this.question;
  }

  hasAttempt(): boolean {
    const c = this.cur();
    return c !== null && c.attempt !== null;
  }

  selfGrading(): boolean {
    const c = this.cur();
    if (c === null) return false;
    const a = c.attempt;
    return a !== null && a.state === 'needs_self_grade' && c.solution !== null && c.solution.rubric !== null;
  }

  setMark(id: string, value: string): void {
    const next: Record<string, string> = {};
    for (const k of Object.keys(this.marks)) next[k] = this.marks[k];
    next[id] = value;
    this.marks = next;
  }

  async submit(): Promise<void> {
    const c = this.cur();
    if (c === null) return;
    if (c.type === 'single' && this.draft === '') return;
    if (this.busy) return;
    this.busy = true;
    try {
      const r = await apiAttempt(c.id, this.draft !== '' ? this.draft : null);
      this.q = r.question;
      data.invalidate(['map', 'course']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  async doGrade(): Promise<void> {
    const c = this.cur();
    if (c === null || this.busy) return;
    this.busy = true;
    try {
      const r = await apiGrade(c.id, this.marks);
      this.q = r.question;
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  @Builder
  bodyBlock(q: Question | null) {
    if (q !== null) {
    Column({ space: 12 }) {
      QuestionBody({
        q: q,
        draft: this.draft,
        onDraft: (v: string) => {
          this.draft = v;
        },
        onSubmitEnter: () => {
          void this.submit();
        },
      })
      if (q.attempt === null) {
        Row() {
          Btn({
            label: str.actionSubmit,
            variant: 'primary',
            btnSize: 'sm',
            loading: this.busy,
            disabled: q.type === 'single' && this.draft === '',
            onTap: () => {
              void this.submit();
            },
          })
        }
        .width('100%')
      } else {
        Column({ space: 12 }) {
          Verdict({ q: q })
          if (this.selfGrading()) {
            SelfGrade({
              q: q,
              marks: this.marks,
              onMark: (id: string, value: string) => this.setMark(id, value),
            })
            Row() {
              Btn({
                label: str.actionConfirm,
                variant: 'primary',
                btnSize: 'sm',
                loading: this.busy,
                onTap: () => {
                  void this.doGrade();
                },
              })
            }
            .width('100%')
          }
          SolutionView({ q: q })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_page'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    this.bodyBlock(this.cur())
  }
}

@ComponentV2
struct TemplateView {
  @Param node: TemplateNode | null = null;

  type(): string {
    const n = this.node;
    return n !== null ? n.type : '';
  }

  prop(key: string): Object | undefined {
    const n = this.node;
    return n !== null ? n.props[key] : undefined;
  }

  strProp(key: string): string {
    const v = this.prop(key);
    return typeof v === 'string' ? v : '';
  }

  numProp(key: string): number {
    const v = this.prop(key);
    return typeof v === 'number' ? v : 0;
  }

  strArr(key: string): string[] {
    const v = this.prop(key);
    const out: string[] = [];
    if (Array.isArray(v)) {
      for (const x of v as Object[]) {
        if (typeof x === 'string') out.push(x);
      }
    }
    return out;
  }

  rowsProp(key: string): string[][] {
    const v = this.prop(key);
    const out: string[][] = [];
    if (Array.isArray(v)) {
      for (const row of v as Object[]) {
        if (Array.isArray(row)) {
          const cells: string[] = [];
          for (const cell of row as Object[]) {
            cells.push(typeof cell === 'string' ? cell : `${cell}`);
          }
          out.push(cells);
        }
      }
    }
    return out;
  }

  children(): TemplateNode[] {
    const n = this.node;
    if (n === null || n.children === undefined) return [];
    return n.children;
  }

  codeBlocks(): Block[] {
    const b: Block = { kind: 'code', text: this.strProp('text'), lang: '' };
    return [b];
  }

  tableBlocks(): Block[] {
    const b: Block = { kind: 'table', header: this.strArr('header'), rows: this.rowsProp('rows') };
    return [b];
  }

  listBlocks(): Block[] {
    const b: Block = { kind: 'list', ordered: false, items: this.strArr('items') };
    return [b];
  }

  build() {
    if (this.type() === 'title') {
      Text(this.strProp('text'))
        .fontSize(fsOf('h3'))
        .lineHeight(lhOf('h3'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
    } else if (this.type() === 'text') {
      Text(this.strProp('text'))
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor($r('app.color.text_primary'))
    } else if (this.type() === 'code' || this.type() === 'formula') {
      Blocks({ blocks: this.codeBlocks() })
    } else if (this.type() === 'table') {
      Blocks({ blocks: this.tableBlocks() })
    } else if (this.type() === 'list') {
      Blocks({ blocks: this.listBlocks() })
    } else if (this.type() === 'progress') {
      Column({ space: 6 }) {
        ProgressBar({ ratio: this.numProp('value') })
        if (this.strProp('label') !== '') {
          Text(this.strProp('label'))
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    } else if (this.type() === 'image') {
      Image(this.strProp('url'))
        .constraintSize({ maxWidth: '100%' })
        .borderRadius(12)
        .objectFit(ImageFit.Contain)
        .accessibilityText(this.strProp('alt'))
    } else if (this.type() === 'button') {
      Btn({ label: this.strProp('label'), variant: 'neutral', btnSize: 'sm' })
    } else if (this.type() === 'columns') {
      Row({ space: 12 }) {
        ForEach(this.children(), (c: TemplateNode, i: number) => {
          TemplateView({ node: c })
        }, (c: TemplateNode, i: number) => `tc-${i}-${c.type}`)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
  }
}
