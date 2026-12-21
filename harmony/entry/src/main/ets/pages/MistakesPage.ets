// 错题本：再做一遍、来一道同类的、移出（可撤销）；在两次不同的练习里做对自动移出（09 第 7.5 节）。
import { courses as apiCourses, mistakes as apiMistakes, removeMistake, similar } from '../api/Api';
import { Block, Course, Mistake } from '../model/Types';
import { applyChange, breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { ago } from '../common/Format';
import { qtypeText, str } from '../common/Strings';
import { startSession } from '../features/Start';
import { Blocks } from '../ui/Blocks';
import { Btn, Chip, EmptyState, ErrorView, fsOf, gutter, lhOf, PageHead, Skeleton, Tag } from '../ui/Kit';
import { SolutionView } from '../ui/Question';

@ComponentV2
struct MistakeCard {
  @Require @Param m: Mistake;
  @Local open: boolean = false;
  @Local busy: boolean = false;

  stemBlocks(): Block[] {
    if (this.open) return this.m.question.stem;
    const first: Block[] = [];
    for (const b of this.m.question.stem) {
      if (b.kind === 'text' && first.length < 1) first.push(b);
    }
    if (first.length > 0) return first;
    return this.m.question.stem.slice(0, 1);
  }

  async redo(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await startSession({ kind: 'mistakes', course_id: this.m.course_id, question_ids: [this.m.question.bank_id] });
    } finally {
      this.busy = false;
    }
  }

  async doSimilar(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const s = await similar(this.m.question.bank_id);
      nav.go(`/session/${s.id}`);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  remove(): void {
    void applyChange(() => removeMistake(this.m.question.bank_id));
  }

  @Builder
  dots() {
    Row({ space: 4 }) {
      ForEach([0, 1], (i: number) => {
        Row()
          .width(8)
          .height(8)
          .borderRadius(4)
          .backgroundColor(i < this.m.correct_streak ? $r('app.color.success') : $r('app.color.line_strong'))
      }, (i: number) => `st-${i}-${this.m.correct_streak}`)
    }
    .alignItems(VerticalAlign.Center)
    .accessibilityText(str.practiceStreak(this.m.correct_streak))
  }

  build() {
    Column({ space: 10 }) {
      Flex({ wrap: FlexWrap.Wrap }) {
        Row() {
          Tag({ text: qtypeText(this.m.question.type) })
        }
        .margin({ right: 8, bottom: 4 })
        Row() {
          Text(`${this.m.course_name} · ${this.m.question.kp.title}`)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .margin({ bottom: 4 })
      }
      .width('100%')

      Column() {
        Blocks({ blocks: this.stemBlocks() })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .onClick(() => {
        this.open = !this.open;
      })

      Row({ space: 12 }) {
        Text(this.m.reason)
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.danger'))
        Text(ago(this.m.last_wrong_at))
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
        this.dots()
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.open) {
        SolutionView({ q: this.m.question })
      }

      Flex({ wrap: FlexWrap.Wrap }) {
        Row() {
          Btn({
            label: str.practiceRedo,
            variant: 'secondary',
            btnSize: 'sm',
            icon: 'retry',
            loading: this.busy,
            onTap: () => {
              void this.redo();
            },
          })
        }
        .margin({ right: 8, bottom: 8 })
        Row() {
          Btn({
            label: str.practiceSimilar,
            variant: 'neutral',
            btnSize: 'sm',
            onTap: () => {
              void this.doSimilar();
            },
          })
        }
        .margin({ right: 8, bottom: 8 })
        Row() {
          Btn({
            label: str.practiceRemove,
            variant: 'text',
            btnSize: 'sm',
            onTap: () => this.remove(),
          })
        }
        .margin({ right: 8, bottom: 8 })
      }
      .width('100%')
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
export struct MistakesPage {
  @Local courses: Course[] = [];
  @Local list: Mistake[] | null = null;
  @Local filter: string | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local busy: boolean = false;
  private sub = -1;

  aboutToAppear(): void {
    const c = nav.param.filterC;
    this.filter = c !== undefined ? c : null;
    this.sub = data.subscribe(['mistakes', 'courses'], () => {
      void this.load(false);
    });
    void this.load(true);
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      this.courses = await apiCourses();
      this.list = await apiMistakes(this.filter);
      this.applyContext();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  applyContext(): void {
    const ctx = new PageContext();
    ctx.route = '/practice/mistakes';
    if (this.filter !== null) ctx.course_id = this.filter;
    ctx.chips = [new ContextChip('route', str.practiceMistakes)];
    ui.setContext(ctx);
  }

  items(): Mistake[] {
    return this.list !== null ? this.list : [];
  }

  setFilter(v: string | null): void {
    this.filter = v;
    void this.load(false);
  }

  async redoAll(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await startSession({ kind: 'mistakes', course_id: this.filter });
    } finally {
      this.busy = false;
    }
  }

  @Builder
  filterRow() {
    if (this.courses.length > 1) {
      Flex({ wrap: FlexWrap.Wrap }) {
        Row() {
          Chip({
            label: str.practiceAll,
            selected: this.filter === null,
            onTap: () => this.setFilter(null),
          })
        }
        .margin({ right: 8, bottom: 8 })
        ForEach(this.courses, (c: Course) => {
          Row() {
            Chip({
              label: c.name,
              selected: this.filter === c.id,
              onTap: () => this.setFilter(c.id),
            })
          }
          .margin({ right: 8, bottom: 8 })
        }, (c: Course) => `mf-${c.id}-${this.filter === c.id ? '1' : '0'}`)
      }
      .width('100%')
    }
  }

  @Builder
  body() {
    this.filterRow()
    if (this.error !== '' && this.list === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.loading && this.list === null) {
      Column({ space: 12 }) {
        Skeleton({ boxHeight: 140, radius: 16 })
        Skeleton({ boxHeight: 140, radius: 16 })
        Skeleton({ boxHeight: 140, radius: 16 })
      }
      .width('100%')
    } else if (this.items().length === 0) {
      EmptyState({ icon: 'checkCircle', title: '错题本是空的' })
    } else {
      Column({ space: 12 }) {
        ForEach(this.items(), (m: Mistake) => {
          MistakeCard({ m: m })
        }, (m: Mistake) => `mk-${m.question.bank_id}-${m.correct_streak}-${data.version}`)
      }
      .width('100%')
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          if (this.items().length > 0) {
            PageHead({
              title: str.practiceMistakes,
              showBack: true,
              actionLabel: '全部重做',
              actionIcon: 'retry',
              onBack: () => nav.go('/practice'),
              onAction: () => {
                void this.redoAll();
              },
            })
          } else {
            PageHead({
              title: str.practiceMistakes,
              showBack: true,
              onBack: () => nav.go('/practice'),
            })
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ left: gutter(), right: gutter() })

      Scroll() {
        Row() {
          Column({ space: 16 }) {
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
