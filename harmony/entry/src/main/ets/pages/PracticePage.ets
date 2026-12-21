// 练习中心：快练、到期复习、错题本、模拟卷，加练习记录（06 第 11 节）。/practice 为全部课程，/c/:cid/practice 为本课。
import { courses as apiCourses, deleteSession, practice as apiPractice } from '../api/Api';
import { Course, NewSession, PracticeHub, SessionSummary } from '../model/Types';
import { breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { ago, duration } from '../common/Format';
import { str } from '../common/Strings';
import { startSession } from '../features/Start';
import { confirmDialog } from '../ui/Dialogs';
import { iconRes } from '../ui/Icons';
import { Btn, Chip, EmptyState, ErrorView, fsOf, gutter, Icon, lhOf, PageHead, SectionHead, Skeleton } from '../ui/Kit';
import { ListItem } from '../ui/List';

class PracticeEntry {
  key: string = '';
  icon: string = '';
  title: string = '';
  note: string = '';
  count: number = -1;
  lead: boolean = false;
  disabled: boolean = false;

  constructor(key: string, icon: string, title: string, note: string, count: number, lead: boolean, disabled: boolean) {
    this.key = key;
    this.icon = icon;
    this.title = title;
    this.note = note;
    this.count = count;
    this.lead = lead;
    this.disabled = disabled;
  }
}

@ComponentV2
export struct PracticePage {
  build() {
    PracticeInner({ courseScoped: false })
  }
}

@ComponentV2
export struct CoursePracticePage {
  build() {
    PracticeInner({ courseScoped: true })
  }
}

@ComponentV2
struct PracticeInner {
  @Param courseScoped: boolean = false;
  @Local courses: Course[] = [];
  @Local hub: PracticeHub | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local filter: string | null = null;
  @Local busyKey: string = '';
  @Local pickMock: boolean = false;
  @Local deleting: SessionSummary | null = null;
  private sub = -1;

  aboutToAppear(): void {
    if (this.courseScoped) {
      const c = nav.param.cid;
      this.filter = c !== undefined && c !== '' ? c : null;
    } else {
      this.filter = null;
    }
    this.sub = data.subscribe(['practice', 'courses'], () => {
      void this.load(false);
    });
    void this.load(true);
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  cid(): string {
    const c = nav.param.cid;
    return c !== undefined ? c : '';
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      this.courses = await apiCourses();
      this.hub = await apiPractice(this.filter);
      this.applyContext();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  course(): Course | null {
    const f = this.filter;
    if (f === null) return null;
    for (const c of this.courses) {
      if (c.id === f) return c;
    }
    return null;
  }

  applyContext(): void {
    const ctx = new PageContext();
    ctx.route = this.courseScoped ? `/c/${this.cid()}/practice` : '/practice';
    if (this.filter !== null) ctx.course_id = this.filter;
    const c = this.course();
    ctx.chips = c !== null ? [new ContextChip('course_id', `${c.name} · 练习`)] : [];
    ui.setContext(ctx);
  }

  setFilter(v: string | null): void {
    this.filter = v;
    void this.load(false);
  }

  entries(): PracticeEntry[] {
    const h = this.hub;
    if (h === null) return [];
    const mockNote = h.mock.available ? `${h.mock.count} 道 · ${duration(h.mock.minutes)}` : str.practiceMockNote;
    return [
      new PracticeEntry('quick', 'quick', str.actionStartQuick, str.quickNote(h.quick.count), -1, true, false),
      new PracticeEntry('review', 'review', str.practiceReview, str.reviewNote(h.review.count), h.review.count, false, h.review.count === 0),
      new PracticeEntry('mistakes', 'mistakes', str.practiceMistakes, str.mistakesNote(h.mistakes.count), h.mistakes.count, false, false),
      new PracticeEntry('mock', 'mock', str.practiceMock, mockNote, -1, false, !h.mock.available),
    ];
  }

  history(): SessionSummary[] {
    const h = this.hub;
    return h !== null ? h.history : [];
  }

  runKey(key: string): void {
    if (this.busyKey !== '') return;
    const h = this.hub;
    if (key === 'mistakes') {
      const f = this.filter;
      nav.go(f !== null ? `/practice/mistakes?c=${f}` : '/practice/mistakes');
      return;
    }
    if (key === 'mock') {
      if (this.filter !== null) {
        void this.startMock(this.filter);
      } else {
        this.pickMock = true;
      }
      return;
    }
    if (h === null) return;
    if (key === 'quick') {
      void this.run('quick', { kind: 'quick', course_id: this.filter, count: h.quick.count });
    } else if (key === 'review') {
      if (h.review.count > 0) void this.run('review', { kind: 'review', course_id: this.filter });
    }
  }

  async run(key: string, body: NewSession): Promise<void> {
    this.busyKey = key;
    try {
      await startSession(body);
    } finally {
      this.busyKey = '';
    }
  }

  async startMock(courseId: string): Promise<void> {
    await this.run('mock', { kind: 'mock', course_id: courseId });
  }

  kindIcon(kind: string): string {
    if (kind === 'mock') return 'mock';
    if (kind === 'review') return 'review';
    if (kind === 'mistakes') return 'mistakes';
    return 'quick';
  }

  historySub(x: SessionSummary): string {
    if (x.status === 'finished') return ago(x.created_at);
    return `${ago(x.created_at)} · 做到 ${x.answered}/${x.question_count}`;
  }

  historyValue(x: SessionSummary): string {
    if (x.status === 'finished' && x.score !== null) return `${x.score}/${x.total}`;
    return str.actionContinue;
  }

  askDelete(x: SessionSummary): void {
    confirmDialog(this.getUIContext(), `删除“${x.title}”？`, '作答记录会一起删掉，掌握度按剩下的记录重新计算。', str.actionDelete,
      () => {
        void this.doDelete(x);
      });
  }

  async doDelete(x: SessionSummary): Promise<void> {
    try {
      await deleteSession(x.id);
      data.invalidate(['practice', 'map', 'course', 'today']);
      ui.toast('已删除');
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  deleteMenu(x: SessionSummary): MenuElement[] {
    return [
      {
        value: str.actionDelete,
        icon: iconRes('trash'),
        action: () => this.askDelete(x),
      },
    ];
  }

  titleText(): string {
    return this.courseScoped ? str.coursePractice : str.practiceTitle;
  }

  subText(): string {
    const c = this.course();
    return this.courseScoped && c !== null ? c.name : '';
  }

  @Builder
  filterRow() {
    if (!this.courseScoped && this.courses.length > 1) {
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
        }, (c: Course) => `pf-${c.id}-${this.filter === c.id ? '1' : '0'}`)
      }
      .width('100%')
    }
  }

  @Builder
  entryCard(e: PracticeEntry) {
    Column({ space: 8 }) {
      Row() {
        Icon({
          name: this.busyKey === e.key ? 'hourglass' : e.icon,
          size: 24,
          tone: e.lead ? 'onAccent' : 'accent',
        })
          .layoutWeight(1)
        if (e.count >= 0) {
          Text(`${e.count}`)
            .fontSize(fsOf('h2'))
            .fontWeight(FontWeight.Bold)
            .fontColor(e.lead ? $r('app.color.on_accent') : $r('app.color.text_primary'))
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(e.title)
        .fontSize(fsOf('h3'))
        .lineHeight(lhOf('h3'))
        .fontWeight(FontWeight.Medium)
        .fontColor(e.lead ? $r('app.color.on_accent') : $r('app.color.text_primary'))
      Text(e.note)
        .fontSize(fsOf('caption'))
        .lineHeight(lhOf('caption'))
        .fontColor(e.lead ? $r('app.color.on_accent') : $r('app.color.text_secondary'))
        .maxLines(2)
    }
    .width('100%')
    .height(132)
    .padding(16)
    .borderRadius(20)
    .backgroundColor(e.lead ? $r('app.color.accent') : $r('app.color.bg_surface'))
    .border({ width: e.lead ? 0 : 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
    .opacity(e.disabled ? 0.45 : 1)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .accessibilityText(`${e.title}，${e.note}`)
    .onClick(() => {
      if (!e.disabled) this.runKey(e.key);
    })
  }

  @Builder
  entriesBlock() {
    if (this.error !== '' && this.hub === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.hub === null) {
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach([0, 1, 2, 3], (i: number) => {
          Column() {
            Skeleton({ height: 132, radius: 20 })
          }
          .width(this.compact() ? '100%' : '50%')
          .padding({ right: this.compact() ? 0 : 12, bottom: 12 })
        }, (i: number) => `ps-${i}`)
      }
      .width('100%')
    } else {
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach(this.entries(), (e: PracticeEntry) => {
          Column() {
            this.entryCard(e)
          }
          .width(this.compact() ? '100%' : '50%')
          .padding({ right: this.compact() ? 0 : 12, bottom: 12 })
        }, (e: PracticeEntry) => `pe-${e.key}-${e.note}-${e.disabled ? '1' : '0'}-${this.busyKey}-${data.version}`)
      }
      .width('100%')
    }
  }

  @Builder
  historyBlock() {
    if (this.hub !== null) {
      Column({ space: 12 }) {
        SectionHead({ title: str.practiceHistory })
        if (this.history().length === 0) {
          EmptyState({ icon: 'history', title: '还没有练习记录' })
        } else {
          Column() {
            ForEach(this.history(), (x: SessionSummary, i: number) => {
              Row() {
                ListItem({
                  title: x.title,
                  subtitle: this.historySub(x),
                  icon: this.kindIcon(x.kind),
                  iconTone: 'neutral',
                  value: this.historyValue(x),
                  valueStrong: x.status === 'finished' && x.score !== null,
                  trailing: 'none',
                  divider: i > 0,
                  onTap: () => {
                    nav.go(x.status === 'finished' ? `/session/${x.id}/result` : `/session/${x.id}`);
                  },
                })
              }
              .width('100%')
              .bindMenu(this.deleteMenu(x))
            }, (x: SessionSummary) => `hs-${x.id}-${x.status}-${data.version}`)
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .clip(true)
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  pickMockSheet() {
    if (this.pickMock) {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.pickMock = false;
          })
        Column({ space: 8 }) {
          Text('哪门课的模拟卷')
            .fontSize(fsOf('h3'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 8 })
          Scroll() {
            Column() {
              ForEach(this.courses, (c: Course, i: number) => {
                ListItem({
                  title: c.name,
                  subtitle: c.days_left !== null ? `还有 ${c.days_left} 天考试` : '',
                  divider: i > 0,
                  onTap: () => {
                    this.pickMock = false;
                    void this.startMock(c.id);
                  },
                })
              }, (c: Course) => `pm-${c.id}`)
            }
            .width('100%')
          }
          .constraintSize({ maxHeight: 420 })
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .padding({ bottom: 16 })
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
          Column() {
            if (this.courseScoped) {
              PageHead({
                title: this.titleText(),
                sub: this.subText(),
                showBack: true,
                onBack: () => nav.go(`/c/${this.cid()}`),
              })
            } else {
              PageHead({ title: this.titleText() })
            }
          }
          .width('100%')
          .constraintSize({ maxWidth: 1120 })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: gutter(), right: gutter() })

        Scroll() {
          Row() {
            Column({ space: 20 }) {
              this.filterRow()
              this.entriesBlock()
              this.historyBlock()
            }
            .width('100%')
            .constraintSize({ maxWidth: 1120 })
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

      this.pickMockSheet()
    }
    .width('100%')
    .height('100%')
  }
}
