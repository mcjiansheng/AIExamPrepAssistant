// 结果：得分、助手复盘、掌握度变化、错题回顾（06 第 10 节）。
import { result as apiResult } from '../api/Api';
import { Block, MapChapter, MasteryChange, NewSession, Question, Result, ReviewAction } from '../model/Types';
import { ContextChip, data, errorText, isCompactBp, breakpoint, nav, PageContext, ui } from '../store/Stores';
import { duration, percent } from '../common/Format';
import { kpStateText, sessionDoneText, str } from '../common/Strings';
import { startSession } from '../features/Start';
import { Blocks } from '../ui/Blocks';
import { KnowledgeMap, KpCell } from '../ui/KnowledgeMap';
import { Btn, ErrorView, fsOf, gutter, Icon, lhOf, PageHead, SectionHead, Skeleton, Tag } from '../ui/Kit';
import { QuestionMeta, SolutionView } from '../ui/Question';

@ComponentV2
struct MistakeItem {
  @Require @Param q: Question;
  @Param courseId: string = '';
  @Local open: boolean = false;

  stemBlocks(): Block[] {
    if (this.open) return this.q.stem;
    return this.q.stem.slice(0, 1);
  }

  build() {
    Column({ space: 10 }) {
      QuestionMeta({ q: this.q, showKp: true })
      Column() {
        Blocks({ blocks: this.stemBlocks() })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .onClick(() => {
        this.open = !this.open;
      })
      if (this.open) {
        SolutionView({ q: this.q, courseId: this.courseId })
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct ResultPage {
  @Local r: Result | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local busy: boolean = false;

  aboutToAppear(): void {
    void this.load();
  }

  sid(): string {
    const s = nav.param.sid;
    return s !== undefined ? s : '';
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  async load(): Promise<void> {
    this.loading = true;
    this.error = '';
    try {
      this.r = await apiResult(this.sid());
      this.applyContext();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  courseId(): string {
    const r = this.r;
    if (r === null) return '';
    if (r.session.course_id !== null) return r.session.course_id;
    for (const c of r.mastery) {
      for (const q of r.session.questions) {
        if (q.kp.id === c.kp_id) return q.course_id;
      }
    }
    for (const q of r.session.questions) {
      return q.course_id;
    }
    return '';
  }

  applyContext(): void {
    const r = this.r;
    if (r === null) return;
    const ctx = new PageContext();
    ctx.route = `/session/${this.sid()}/result`;
    if (r.session.course_id !== null) ctx.course_id = r.session.course_id;
    ctx.session_id = this.sid();
    ctx.chips = [new ContextChip('session_id', `${r.session.title} 的结果`)];
    ui.setContext(ctx);
  }

  changedIds(): string[] {
    const out: string[] = [];
    const r = this.r;
    if (r !== null) {
      for (const c of r.mastery) out.push(c.kp_id);
    }
    return out;
  }

  act(a: ReviewAction): void {
    if (this.busy) return;
    if (a.kind === 'kp' && a.kp_id !== null) {
      const cid = a.session !== null ? a.session.course_id : this.courseId();
      nav.go(`/c/${cid}/kp/${a.kp_id}`);
      return;
    }
    if (a.session !== null) {
      const s = a.session;
      this.busy = true;
      const input: NewSession = {
        kind: s.kind,
        course_id: s.course_id,
        count: s.count,
      };
      if (s.kp_id !== null) input.kp_id = s.kp_id;
      startSession(input).then(() => {
        this.busy = false;
      }).catch(() => {
        this.busy = false;
      });
    }
  }

  titleText(): string {
    return this.r !== null ? sessionDoneText(this.r.session.kind) : str.sessionReportTitle;
  }

  scoreText(): string {
    return this.r !== null ? `${this.r.score}` : '0';
  }

  totalText(): string {
    return this.r !== null ? `/ ${this.r.total} 分` : '';
  }

  accuracyText(): string {
    return this.r !== null ? `${str.resultAccuracy} ${percent(this.r.accuracy)}` : '';
  }

  durationText(): string {
    if (this.r === null) return '';
    const min = Math.max(1, Math.round(this.r.duration_sec / 60));
    return `${str.resultDuration} ${duration(min)}`;
  }

  hasTask(): boolean {
    return this.r !== null && this.r.task !== null;
  }

  taskText(): string {
    const r = this.r;
    if (r === null || r.task === null) return '';
    return `已完成今天的任务：${r.task.title}`;
  }

  hasReview(): boolean {
    const r = this.r;
    return r !== null && r.review !== null && r.review.text !== '';
  }

  reviewText(): string {
    const r = this.r;
    return r !== null && r.review !== null ? r.review.text : '';
  }

  reviewActions(): ReviewAction[] {
    const r = this.r;
    return r !== null && r.review !== null ? r.review.actions : [];
  }

  hasMastery(): boolean {
    const r = this.r;
    return r !== null && r.mastery.length > 0 && this.courseId() !== '';
  }

  mastery(): MasteryChange[] {
    const r = this.r;
    return r !== null ? r.mastery : [];
  }

  chapters(): MapChapter[] {
    return this.r !== null ? this.r.chapters : [];
  }

  mistakes(): Question[] {
    const r = this.r;
    return r !== null ? r.mistakes : [];
  }

  backVariant(): string {
    return this.reviewActions().length > 0 ? 'neutral' : 'primary';
  }

  @Builder
  scoreCard() {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text(this.scoreText())
          .fontSize(48)
          .lineHeight(56)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Text(this.totalText())
          .fontSize(fsOf('h3'))
          .lineHeight(lhOf('h3'))
          .fontColor($r('app.color.text_secondary'))
      }
      .alignItems(VerticalAlign.Bottom)

      Row({ space: 16 }) {
        Text(this.accuracyText())
          .fontSize(fsOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
        Text(this.durationText())
          .fontSize(fsOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
      }
      .alignItems(VerticalAlign.Center)

      if (this.hasTask()) {
        Row({ space: 6 }) {
          Tag({ text: this.taskText(), tone: 'success' })
        }
        .margin({ top: 4 })
      }
    }
    .width('100%')
    .padding(20)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  reviewCard() {
    Row({ space: 10 }) {
      Icon({ name: 'assistant', dim: 20, tone: 'accent' })
      Column({ space: 10 }) {
        Text(this.reviewText())
          .fontSize(fsOf('bodySm'))
          .lineHeight(lhOf('bodySm'))
          .fontColor($r('app.color.text_primary'))
          .width('100%')
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.reviewActions(), (a: ReviewAction, i: number) => {
            Row() {
              Btn({
                label: a.label,
                variant: i === 0 ? 'primary' : 'secondary',
                btnSize: 'sm',
                loading: this.busy,
                onTap: () => this.act(a),
              })
            }
            .margin({ right: 8, bottom: 8 })
          }, (a: ReviewAction, i: number) => `ra-${i}-${a.label}`)
        }
        .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .backgroundColor($r('app.color.accent_soft'))
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  masteryBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: str.resultChanges })
      Column({ space: 12 }) {
        KnowledgeMap({
          chapters: this.chapters(),
          courseId: this.courseId(),
          changed: this.changedIds(),
        })
        ForEach(this.mastery(), (c: MasteryChange) => {
          Row({ space: 8 }) {
            KpCell({ state: c.from, dim: 14 })
            Icon({ name: 'chevronRight', dim: 14, tone: 'tertiary' })
            KpCell({ state: c.to, dim: 14 })
            Column({ space: 2 }) {
              Text(c.title)
                .fontSize(fsOf('bodySm'))
                .fontColor($r('app.color.text_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
              Text(`${kpStateText(c.from)} → ${kpStateText(c.to)}`)
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.text_secondary'))
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }, (c: MasteryChange) => `rm-${c.kp_id}-${c.from}-${c.to}`)
      }
      .width('100%')
      .padding(16)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  mistakesBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: `${str.resultMistakes} ${this.mistakes().length}` })
      ForEach(this.mistakes(), (q: Question) => {
        MistakeItem({ q: q, courseId: this.courseId() })
      }, (q: Question) => `rsm-${q.id}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  body() {
    if (this.error !== '' && this.r === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load();
        },
      })
    } else if (this.r === null) {
      Column({ space: 16 }) {
        Skeleton({ boxHeight: 120, radius: 20 })
        Skeleton({ boxHeight: 200, radius: 20 })
      }
      .width('100%')
    } else {
      Column({ space: 20 }) {
        this.scoreCard()
        if (this.hasReview()) {
          this.reviewCard()
        }
        if (this.hasMastery()) {
          this.masteryBlock()
        }
        if (this.mistakes().length > 0) {
          this.mistakesBlock()
        }
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center }) {
          Row() {
            Btn({
              label: str.resultBackToday,
              variant: this.backVariant(),
              icon: 'today',
              onTap: () => nav.go('/'),
            })
          }
          .margin({ right: 12, bottom: 8 })
          if (this.mistakes().length > 0) {
            Row() {
              Btn({
                label: str.resultReviewMistakes,
                variant: 'neutral',
                icon: 'mistakes',
                onTap: () => nav.go('/practice/mistakes'),
              })
            }
            .margin({ bottom: 8 })
          }
        }
        .width('100%')
        .margin({ top: 4 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: this.titleText(),
            sub: this.r !== null ? this.r.session.title : '',
            showBack: true,
            onBack: () => nav.go('/'),
          })
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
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
          .constraintSize({ maxWidth: 720 })
          .padding({ top: 4, bottom: 40 })
          .alignItems(HorizontalAlign.Start)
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
