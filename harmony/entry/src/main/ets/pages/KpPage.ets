// 知识点学习页：把一个知识点弄懂，并当场确认懂了（06 第 7 节）。平板和电脑左原页、右讲解与小测。
import { kp as apiKp, markKp as apiMarkKp, page as apiPage, resume as apiResume, understood as apiUnderstood } from '../api/Api';
import { ChatContext, KpDetail, KpSection, KpTeacherNote, MapChapter, Page, Question, Ref, ResumeInput } from '../model/Types';
import { applyChange, Ask, breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { kpStateText, levelText, modeText, qtypeText, str } from '../common/Strings';
import { Blocks, RefChip } from '../ui/Blocks';
import { iconRes } from '../ui/Icons';
import { Btn, Chip, ErrorView, fsOf, gutter, Icon, IconBtn, lhOf, SectionHead, Skeleton, Tag } from '../ui/Kit';
import { KnowledgeMap } from '../ui/KnowledgeMap';
import { KpQuiz } from '../features/kp/KpQuiz';
import { PagePreview } from '../features/materials/PagePreview';

@ComponentV2
struct SourcePageView {
  @Require @Param source: Ref;
  @Param courseId: string = '';
  @Local page: Page | null = null;

  aboutToAppear(): void {
    void this.load();
  }

  async load(): Promise<void> {
    try {
      this.page = await apiPage(this.source.material_id, this.source.page);
    } catch (e) {
      this.page = null;
    }
  }

  to(): string {
    const q = this.source.quote;
    const tail = q !== null && q !== '' ? `&q=${encodeURIComponent(q)}` : '';
    return `/m/${this.source.material_id}/p/${this.source.page}?c=${this.courseId}${tail}`;
  }

  quote(): string {
    const q = this.source.quote;
    return q !== null ? q : '';
  }

  build() {
    PagePreview({
      page: this.page,
      quote: this.quote(),
      compact: true,
      to: this.to(),
      loading: this.page === null,
    })
  }
}

@ComponentV2
export struct KpPage {
  @Local d: KpDetail | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local busy: boolean = false;
  @Local changed: string[] = [];
  private prevState: string = '';
  private subId = -1;

  aboutToAppear(): void {
    this.prevState = '';
    this.changed = [];
    this.subId = data.subscribe(['kp'], () => {
      void this.load(false);
    });
    void this.load(true);
    const body: ResumeInput = {
      kind: 'kp',
      course_id: this.cid(),
      kp_id: this.kid(),
    };
    apiResume(body).catch(() => {
      // 忽略
    });
  }

  aboutToDisappear(): void {
    if (this.subId >= 0) data.unsubscribe(this.subId);
  }

  cid(): string {
    const c = nav.param.cid;
    return c !== undefined ? c : '';
  }

  kid(): string {
    const k = nav.param.kid;
    return k !== undefined ? k : '';
  }

  taskId(): string {
    const t = nav.param.task;
    return t !== undefined ? t : '';
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      const fresh = await apiKp(this.kid(), this.taskId() !== '' ? this.taskId() : null);
      if (this.prevState !== '' && this.prevState !== fresh.state) {
        this.changed = [fresh.id];
      }
      this.prevState = fresh.state;
      this.d = fresh;
      this.applyContext();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  applyContext(): void {
    const d = this.d;
    if (d === null) return;
    const ctx = new PageContext();
    ctx.route = `/c/${this.cid()}/kp/${this.kid()}`;
    ctx.course_id = this.cid();
    ctx.kp_id = this.kid();
    ctx.chips = [new ContextChip('kp_id', `${d.chapter.title.replace(/^第.章\s*/, '')} · ${d.title}`)];
    ui.setContext(ctx);
  }

  goBack(): void {
    if (this.taskId() !== '') nav.go('/');
    else nav.go(`/c/${this.cid()}`);
  }

  go(id: string | null): void {
    if (id === null || id === '') return;
    const tail = this.taskId() !== '' ? `?task=${this.taskId()}` : '';
    nav.replace(`/c/${this.cid()}/kp/${id}${tail}`);
  }

  title(): string {
    const d = this.d;
    return d !== null ? d.title : ' ';
  }

  sub(): string {
    const d = this.d;
    return d !== null ? `${d.chapter.title} · ${d.topic.title}` : '';
  }

  stateTone(): string {
    const d = this.d;
    if (d === null) return 'neutral';
    if (d.state === 'mastered') return 'success';
    if (d.state === 'shaky') return 'warning';
    if (d.state === 'learned') return 'accent';
    return 'neutral';
  }

  stateText(): string {
    const d = this.d;
    return d !== null ? kpStateText(d.state) : '';
  }

  showLevel(): boolean {
    const d = this.d;
    return d !== null && d.level !== 'none';
  }

  levelTone(): string {
    const d = this.d;
    return d !== null && d.level === 'excluded' ? 'neutral' : 'strong';
  }

  levelLabel(): string {
    const d = this.d;
    return d !== null ? levelText(d.level) : '';
  }

  hasTask(): boolean {
    const d = this.d;
    return d !== null && d.task !== null;
  }

  taskStep(): string {
    const d = this.d;
    if (d === null || d.task === null) return '';
    return str.kpTaskStep(d.task.index, d.task.total);
  }

  chapters(): MapChapter[] {
    const d = this.d;
    return d !== null ? [d.map] : [];
  }

  currentId(): string {
    const d = this.d;
    return d !== null ? d.id : '';
  }

  teacherNotes(): KpTeacherNote[] {
    const d = this.d;
    return d !== null ? d.teacher : [];
  }

  sections(): KpSection[] {
    const d = this.d;
    return d !== null ? d.sections : [];
  }

  modes(): string[] {
    const d = this.d;
    return d !== null ? d.modes : [];
  }

  types(): string[] {
    const d = this.d;
    return d !== null ? d.types : [];
  }

  quiz(): Question[] {
    const d = this.d;
    return d !== null ? d.quiz : [];
  }

  pageRefs(): Ref[] {
    const d = this.d;
    return d !== null ? d.pages.slice(0, 2) : [];
  }

  hasPages(): boolean {
    const d = this.d;
    return d !== null && d.pages.length > 0;
  }

  hasQuiz(): boolean {
    const d = this.d;
    return d !== null && d.quiz.length > 0;
  }

  hasPrev(): boolean {
    const d = this.d;
    return d !== null && d.prev_id !== null;
  }

  hasNext(): boolean {
    const d = this.d;
    return d !== null && d.next_id !== null;
  }

  understoodLabel(): string {
    const d = this.d;
    if (d === null) return str.actionUnderstood;
    if (d.understood_at !== null) return d.next_id !== null ? str.kpNext : str.actionUnderstood;
    return str.actionUnderstood;
  }

  kpCtx(): ChatContext {
    const ctx: ChatContext = {
      route: `/c/${this.cid()}/kp/${this.kid()}`,
      course_id: this.cid(),
      kp_id: this.kid(),
    };
    return ctx;
  }

  ai(command: string, label: string): void {
    ui.sendToAssistant(new Ask(label, command, this.kpCtx()));
  }

  askKp(): void {
    ui.sendToAssistant(new Ask(`讲讲${this.title()}`, undefined, this.kpCtx()));
  }

  async understood(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const r = await applyChange(() => apiUnderstood(this.kid(), this.taskId() !== '' ? this.taskId() : null));
      if (r !== null) {
        if (r.next_kp_id !== null) {
          this.go(r.next_kp_id);
        } else if (r.task !== null && r.task.status === 'done') {
          ui.toast('这一组学完了');
          nav.go('/');
        } else {
          void this.load(false);
        }
      }
    } finally {
      this.busy = false;
    }
  }

  menuItems(): MenuElement[] {
    return [
      {
        value: str.kpMarkShaky,
        icon: iconRes('mistakes'),
        action: () => {
          void applyChange(() => apiMarkKp(this.kid(), 'shaky'));
        },
      },
      {
        value: str.kpMarkMastered,
        icon: iconRes('checkCircle'),
        action: () => {
          void applyChange(() => apiMarkKp(this.kid(), 'mastered'));
        },
      },
      {
        value: '问助手',
        icon: iconRes('assistant'),
        action: () => this.askKp(),
      },
    ];
  }

  @Builder
  header() {
    Row({ space: 8 }) {
      IconBtn({ icon: 'back', label: str.actionBack, onTap: () => this.goBack() })
      Column({ space: 2 }) {
        Text(this.title())
          .fontSize(fsOf('h1'))
          .lineHeight(lhOf('h1'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.d !== null) {
          Text(this.sub())
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      IconBtn({
        icon: 'chevronLeft',
        label: str.kpPrev,
        disabled: !this.hasPrev(),
        onTap: () => {
          const d = this.d;
          if (d !== null) this.go(d.prev_id);
        },
      })
      IconBtn({
        icon: 'chevronRight',
        label: str.kpNext,
        disabled: !this.hasNext(),
        onTap: () => {
          const d = this.d;
          if (d !== null) this.go(d.next_id);
        },
      })
      Row() {
        IconBtn({ icon: 'more', label: str.actionMore })
      }
      .hitTestBehavior(HitTestMode.Block)
      .bindMenu(this.menuItems())
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ top: 8, bottom: 8 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  tagsBlock() {
    Column({ space: 12 }) {
      Flex({ wrap: FlexWrap.Wrap }) {
        Row() {
          Tag({ text: this.stateText(), tone: this.stateTone() })
        }
        .margin({ right: 8, bottom: 8 })
        if (this.showLevel()) {
          Row() {
            Tag({ text: this.levelLabel(), tone: this.levelTone() })
          }
          .margin({ right: 8, bottom: 8 })
        }
        if (this.hasTask()) {
          Row() {
            Text(this.taskStep())
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.accent'))
          }
          .margin({ right: 8, bottom: 8 })
        }
      }
      .width('100%')

      if (this.d !== null) {
        KnowledgeMap({
          chapters: this.chapters(),
          courseId: this.cid(),
          current: this.currentId(),
          changed: this.changed,
          bare: true,
        })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  teacherBlock() {
    if (this.teacherNotes().length > 0) {
      Column({ space: 8 }) {
        ForEach(this.teacherNotes(), (t: KpTeacherNote) => {
          Row({ space: 8 }) {
            Icon({ name: 'flag', dim: 18, tone: 'accent' })
            Column({ space: 2 }) {
              Text(str.kpTeacher)
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.text_secondary'))
              Text(`“${t.text}”`)
                .fontSize(fsOf('bodySm'))
                .lineHeight(lhOf('bodySm'))
                .fontColor($r('app.color.text_primary'))
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .padding(12)
          .borderRadius(14)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .alignItems(VerticalAlign.Top)
        }, (t: KpTeacherNote) => `tn-${t.fragment_id}`)
      }
      .width('100%')
    }
  }

  @Builder
  explanationBlock() {
    Column({ space: 16 }) {
      ForEach(this.sections(), (sec: KpSection, i: number) => {
        Column({ space: 10 }) {
          Blocks({ blocks: sec.blocks })
          if (sec.refs.length > 0) {
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(sec.refs, (r: Ref, j: number) => {
                Row() {
                  RefChip({ source: r, courseId: this.cid() })
                }
                .margin({ right: 8, bottom: 8 })
              }, (r: Ref, j: number) => `sr-${i}-${j}-${r.material_id}-${r.page}`)
            }
            .width('100%')
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }, (sec: KpSection, i: number) => `sec-${i}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  aiBlock() {
    Column({ space: 8 }) {
      Text(str.assistantTitle)
        .fontSize(fsOf('caption'))
        .fontColor($r('app.color.text_tertiary'))
      Flex({ wrap: FlexWrap.Wrap }) {
        Row() {
          Chip({
            label: str.kpSimplify,
            icon: 'assistant',
            onTap: () => this.ai('simplify', str.kpSimplify),
          })
        }
        .margin({ right: 8, bottom: 8 })
        Row() {
          Chip({
            label: str.kpExample,
            icon: 'assistant',
            onTap: () => this.ai('example', str.kpExample),
          })
        }
        .margin({ right: 8, bottom: 8 })
        Row() {
          Chip({
            label: str.kpQuizMe,
            icon: 'quick',
            onTap: () => this.ai('quiz', str.kpQuizMe),
          })
        }
        .margin({ right: 8, bottom: 8 })
        Row() {
          Chip({
            label: str.kpCompare,
            icon: 'assistant',
            onTap: () => this.ai('compare', str.kpCompare),
          })
        }
        .margin({ right: 8, bottom: 8 })
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  howBlock() {
    Column({ space: 10 }) {
      SectionHead({ title: str.kpHow })
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.modes(), (m: string) => {
          Row() {
            Tag({ text: modeText(m), tone: 'accent' })
          }
          .margin({ right: 8, bottom: 8 })
        }, (m: string) => `md-${m}`)
        ForEach(this.types(), (t: string) => {
          Row() {
            Tag({ text: qtypeText(t) })
          }
          .margin({ right: 8, bottom: 8 })
        }, (t: string) => `qt-${t}`)
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  pagesBlock() {
    Column({ space: 10 }) {
      SectionHead({ title: str.kpPages })
      ForEach(this.pageRefs(), (p: Ref, i: number) => {
        SourcePageView({ source: p, courseId: this.cid() })
      }, (p: Ref, i: number) => `sp-${i}-${p.material_id}-${p.page}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  quizBlock() {
    Column({ space: 10 }) {
      SectionHead({ title: str.kpQuiz })
      KpQuiz({
        questions: this.quiz(),
        courseId: this.cid(),
        onAnswered: () => {
          void this.load(false);
        },
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  understoodBtn(fill: boolean) {
    Btn({
      label: this.understoodLabel(),
      variant: 'primary',
      btnSize: 'lg',
      icon: 'check',
      fill: fill,
      loading: this.busy,
      onTap: () => {
        void this.understood();
      },
    })
  }

  @Builder
  body() {
    if (this.error !== '' && this.d === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.d === null) {
      Column({ space: 16 }) {
        Skeleton({ boxHeight: 28, boxWidth: '50%' })
        Skeleton({ boxHeight: 120, radius: 16 })
        Skeleton({ boxHeight: 200, radius: 16 })
      }
      .width('100%')
    } else if (this.compact()) {
      Column({ space: 24 }) {
        this.tagsBlock()
        this.teacherBlock()
        this.explanationBlock()
        this.aiBlock()
        this.howBlock()
        if (this.hasPages()) {
          this.pagesBlock()
        }
        if (this.hasQuiz()) {
          this.quizBlock()
        }
        this.understoodBtn(true)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    } else {
      Row({ space: 24 }) {
        Column({ space: 24 }) {
          this.tagsBlock()
          this.teacherBlock()
          this.explanationBlock()
          this.aiBlock()
          this.howBlock()
          if (this.hasQuiz()) {
            this.quizBlock()
          }
          Row({ space: 12 }) {
            this.understoodBtn(false)
          }
          .width('100%')
        }
        .layoutWeight(3)
        .alignItems(HorizontalAlign.Start)

        Column({ space: 16 }) {
          if (this.hasPages()) {
            this.pagesBlock()
          } else {
            Text('没有对应的课件页')
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_tertiary'))
          }
        }
        .layoutWeight(2)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          this.header()
        }
        .width('100%')
        .constraintSize({ maxWidth: 1120 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ left: gutter(), right: gutter() })

      Scroll() {
        Row() {
          Column() {
            this.body()
          }
          .width('100%')
          .constraintSize({ maxWidth: 1120 })
          .padding({ top: 4, bottom: 40 })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: gutter(), right: gutter() })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
