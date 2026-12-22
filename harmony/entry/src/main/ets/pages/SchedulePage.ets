// 日程：考试周视图，任务按课程色块堆叠；点任务可开始、挪日期、跳过（06 第 10 节、M6）。
// 与原版差异：不做拖拽，挪日期统一走任务弹层（原版手机上也是这个入口）。
import { courses as apiCourses, rebuildSchedule, schedule as apiSchedule, settings as apiSettings, updateSettings, updateTask } from '../api/Api';
import { Json } from '../api/Http';
import { Course, Schedule, ScheduleDay, ScheduleExam, Settings, Task } from '../model/Types';
import { applyChange, breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { addDaysIso, duration, relativeDay, shortDate, todayIso, weekday } from '../common/Format';
import { intensityText, str } from '../common/Strings';
import { confirmMock, startTask } from '../features/Start';
import { MockSheet } from '../features/today/TodayParts';
import { Btn, courseColorRes, ErrorView, fsOf, gutter, Icon, IconBtn, lhOf, PageHead, SectionHead, SegOption, Segmented, Skeleton, NumStepper } from '../ui/Kit';
import { ItemRow } from '../ui/List';
import { TaskCard } from '../ui/TaskCard';

@ComponentV2
export struct SchedulePage {
  @Local days: ScheduleDay[] = [];
  @Local loaded: boolean = false;
  @Local settings: Settings | null = null;
  @Local courses: Course[] = [];
  @Local menuTask: Task | null = null;
  @Local mockTask: Task | null = null;
  @Local week: boolean = false;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local now: string = todayIso();
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['schedule', 'settings', 'courses'], () => {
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
    this.now = todayIso();
    try {
      const s = await apiSchedule(this.now, addDaysIso(this.now, 13));
      this.days = s.days;
      this.loaded = true;
      this.settings = await apiSettings();
      this.courses = await apiCourses();
      this.applyContext();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  applyContext(): void {
    const ctx = new PageContext();
    ctx.route = '/schedule';
    ctx.chips = [new ContextChip('route', str.scheduleTitle)];
    ui.setContext(ctx);
  }

  courseOf(courseId: string): Course | null {
    for (const c of this.courses) {
      if (c.id === courseId) return c;
    }
    return null;
  }

  courseName(courseId: string): string {
    const c = this.courseOf(courseId);
    return c !== null ? c.name : '';
  }

  courseColorOf(courseId: string): number {
    const c = this.courseOf(courseId);
    return c !== null ? c.color : 0;
  }

  intensityOptions(): SegOption[] {
    return [
      new SegOption('easy', intensityText('easy')),
      new SegOption('standard', intensityText('standard')),
      new SegOption('sprint', intensityText('sprint')),
    ];
  }

  setDaily(v: number): void {
    const patch: Json = { 'daily_minutes': v };
    void applyChange(() => updateSettings(patch), false);
  }

  setIntensity(v: string): void {
    const patch: Json = { 'intensity': v };
    void applyChange(() => updateSettings(patch), false);
  }

  rebuild(): void {
    void applyChange(() => rebuildSchedule());
  }

  move(t: Task, date: string): void {
    if (t.date === date) return;
    const patch: Json = { 'date': date };
    void applyChange(() => updateTask(t.id, patch));
  }

  skip(t: Task): void {
    const patch: Json = { 'status': 'skipped' };
    void applyChange(() => updateTask(t.id, patch));
  }

  moves(t: Task): ScheduleDay[] {
    const out: ScheduleDay[] = [];
    for (const x of this.days.slice(0, 7)) {
      if (x.date !== t.date) out.push(x);
    }
    return out;
  }

  dayName(d: ScheduleDay): string {
    const r = relativeDay(d.date);
    return r.length <= 2 ? r : weekday(d.date);
  }

  capRatio(d: ScheduleDay): number {
    if (d.minutes_available <= 0) return 0;
    return d.minutes_planned / d.minutes_available;
  }

  capPct(d: ScheduleDay): string {
    return `${Math.min(1, this.capRatio(d)) * 100}%`;
  }

  colWidth(): string {
    if (this.compact()) return '50%';
    if (breakpoint.bp === 'md') return '25%';
    return '14.28%';
  }

  startFromMenu(): void {
    const t = this.menuTask;
    if (t === null) return;
    this.menuTask = null;
    startTask(t, (m: Task) => {
      this.mockTask = m;
    });
  }

  moveFromMenu(d: ScheduleDay): void {
    const t = this.menuTask;
    if (t === null) return;
    this.menuTask = null;
    this.move(t, d.date);
  }

  skipFromMenu(): void {
    const t = this.menuTask;
    if (t === null) return;
    this.menuTask = null;
    this.skip(t);
  }

  goFromMenu(): void {
    const t = this.menuTask;
    if (t === null) return;
    this.menuTask = null;
    nav.go(`/c/${t.course_id}`);
  }

  onMockConfirm(): void {
    const t = this.mockTask;
    this.mockTask = null;
    if (t !== null) confirmMock(t);
  }

  menuSub(): string {
    const t = this.menuTask;
    if (t === null) return '';
    return `${this.courseName(t.course_id)} · ${duration(t.minutes)} · ${t.reason}`;
  }

  menuCanStart(): boolean {
    return this.menuTask !== null && this.menuTask.status === 'todo';
  }

  menuTitle(): string {
    return this.menuTask !== null ? this.menuTask.title : '';
  }

  @Builder
  controlsCard() {
    if (this.settings !== null && this.loaded) {
      Column({ space: 12 }) {
        Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center }) {
          Row({ space: 8 }) {
            Text(str.scheduleDaily)
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_secondary'))
            NumStepper({
              value: this.settings.daily_minutes,
              min: 30,
              max: 600,
              step: 15,
              format: 'duration',
              onChange: (v: number) => this.setDaily(v),
            })
          }
          .alignItems(VerticalAlign.Center)
          .margin({ right: 16, bottom: 8 })

          Row({ space: 8 }) {
            Text(str.scheduleIntensity)
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_secondary'))
            Segmented({
              options: this.intensityOptions(),
              value: this.settings.intensity,
              onChange: (v: string) => this.setIntensity(v),
            })
            .layoutWeight(1)
          }
          .width('100%')
          .constraintSize({ maxWidth: 340 })
          .alignItems(VerticalAlign.Center)
          .margin({ bottom: 8 })

          Row() {
            Btn({
              label: str.scheduleRebuild,
              variant: 'text',
              btnSize: 'sm',
              icon: 'retry',
              onTap: () => this.rebuild(),
            })
          }
          .margin({ bottom: 8 })
        }
        .width('100%')
      }
      .width('100%')
      .padding(16)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .alignItems(HorizontalAlign.Start)
    } else {
      Skeleton({ boxHeight: 64, radius: 20 })
    }
  }

  @Builder
  examRow(e: ScheduleExam) {
    Row({ space: 6 }) {
      Icon({ name: 'flag', dim: 14, tone: 'onAccent' })
      Text(`${e.name}${str.scheduleExam}`)
        .fontSize(fsOf('caption'))
        .lineHeight(lhOf('caption'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.on_accent'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
    }
    .width('100%')
    .padding({ left: 8, right: 8, top: 5, bottom: 5 })
    .borderRadius(8)
    .backgroundColor(this.examColor(e))
  }

  examColor(e: ScheduleExam): ResourceColor {
    return courseColorRes(e.color % 8);
  }

  @Builder
  compactDay(d: ScheduleDay) {
    Column({ space: 12 }) {
      SectionHead({ title: `${relativeDay(d.date)} · ${d.minutes_planned}/${d.minutes_available} 分钟` })
      ForEach(d.exams, (e: ScheduleExam) => {
        this.examRow(e)
      }, (e: ScheduleExam) => `ce-${d.date}-${e.course_id}`)
      Column({ space: 10 }) {
        if (d.tasks.length === 0) {
          Text(str.scheduleFree)
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.text_tertiary'))
        } else {
          ForEach(d.tasks, (t: Task) => {
            TaskCard({
              task: t,
              courseName: this.courseName(t.course_id),
              color: this.courseColorOf(t.course_id),
              doneEnabled: false,
              labelStart: str.actionStart,
              onStart: () => {
                this.menuTask = t;
              },
            })
          }, (t: Task) => `ct-${t.id}-${t.date}-${t.status}-${data.version}`)
        }
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  taskBlock(t: Task) {
    Column({ space: 2 }) {
      Text(t.title)
        .fontSize(fsOf('bodySm'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(`${this.courseName(t.course_id)} · ${t.minutes} 分`)
        .fontSize(fsOf('caption'))
        .lineHeight(lhOf('caption'))
        .fontColor($r('app.color.text_secondary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding(8)
    .borderRadius(10)
    .backgroundColor($r('app.color.bg_surface'))
    .border({
      width: { left: 3 },
      color: { left: courseColorRes(this.courseColorOf(t.course_id) % 8) },
    })
    .opacity(t.status !== 'todo' ? 0.55 : 1)
    .alignItems(HorizontalAlign.Start)
    .accessibilityText(`${t.title}，${this.courseName(t.course_id)}，${t.minutes} 分钟`)
    .onClick(() => {
      this.menuTask = t;
    })
  }

  @Builder
  dayColumn(d: ScheduleDay) {
    Column({ space: 6 }) {
      Row({ space: 4 }) {
        Text(this.dayName(d))
          .fontSize(fsOf('h3'))
          .lineHeight(lhOf('h3'))
          .fontWeight(FontWeight.Medium)
          .fontColor(d.date === this.now ? $r('app.color.accent') : $r('app.color.text_primary'))
        Text(shortDate(d.date))
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
      }
      .alignItems(VerticalAlign.Bottom)

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(4)
          .borderRadius(2)
          .backgroundColor($r('app.color.line_strong'))
        Row()
          .width(this.capPct(d))
          .height(4)
          .borderRadius(2)
          .backgroundColor(this.capRatio(d) > 1 ? $r('app.color.danger') : $r('app.color.accent'))
      }
      .width('100%')
      .height(4)

      Text(`${d.minutes_planned}/${d.minutes_available} 分钟`)
        .fontSize(fsOf('caption'))
        .lineHeight(lhOf('caption'))
        .fontColor($r('app.color.text_tertiary'))

      ForEach(d.exams, (e: ScheduleExam) => {
        this.examRow(e)
      }, (e: ScheduleExam) => `we-${d.date}-${e.course_id}`)

      ForEach(d.tasks, (t: Task) => {
        this.taskBlock(t)
      }, (t: Task) => `wt-${t.id}-${t.date}-${t.status}-${data.version}`)
    }
    .width(this.colWidth())
    .padding({ right: 6, bottom: 12 })
    .alignItems(HorizontalAlign.Start)
    .accessibilityText(`${relativeDay(d.date)}，安排 ${d.minutes_planned} 分钟`)
  }

  @Builder
  weekGrid() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.days, (d: ScheduleDay) => {
        this.dayColumn(d)
      }, (d: ScheduleDay) => `wd-${d.date}-${d.tasks.length}-${data.version}`)
    }
    .width('100%')
  }

  @Builder
  taskSheet() {
    if (this.menuTask !== null) {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.menuTask = null;
          })
        Column({ space: 12 }) {
          Row({ space: 8 }) {
            Text(this.menuTitle())
              .fontSize(fsOf('h3'))
              .lineHeight(lhOf('h3'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            IconBtn({
              icon: 'close',
              label: str.actionClose,
              onTap: () => {
                this.menuTask = null;
              },
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Top)

          Text(this.menuSub())
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          if (this.menuCanStart()) {
            Btn({
              label: str.actionStart,
              variant: 'primary',
              icon: 'play',
              fill: true,
              onTap: () => this.startFromMenu(),
            })
          }

          Scroll() {
            Column({ space: 12 }) {
              SectionHead({ title: str.scheduleMoveTo })
              Column() {
                ForEach(this.moves(this.menuTask as Task), (d: ScheduleDay, i: number) => {
                  ItemRow({
                    title: `${relativeDay(d.date)} · ${shortDate(d.date)}`,
                    value: `${d.minutes_planned}/${d.minutes_available} 分`,
                    trailing: 'none',
                    divider: i > 0,
                    onTap: () => this.moveFromMenu(d),
                  })
                }, (d: ScheduleDay) => `mv-${d.date}`)
                ItemRow({
                  title: str.todaySkip,
                  icon: 'close',
                  iconTone: 'neutral',
                  trailing: 'none',
                  divider: true,
                  onTap: () => this.skipFromMenu(),
                })
                ItemRow({
                  title: str.todayGoCourse,
                  icon: 'courses',
                  trailing: 'none',
                  onTap: () => this.goFromMenu(),
                })
              }
              .width('100%')
              .borderRadius(16)
              .backgroundColor($r('app.color.bg_surface'))
              .clip(true)
            }
            .width('100%')
          }
          .constraintSize({ maxHeight: 420 })
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .padding({ left: 16, right: 16, top: 16, bottom: 20 })
        .borderRadius({ topLeft: 24, topRight: 24 })
        .backgroundColor($r('app.color.bg_raised'))
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  content() {
    if (this.error !== '' && !this.loaded) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.loading && !this.loaded) {
      Column({ space: 16 }) {
        Skeleton({ boxHeight: 64, radius: 20 })
        Skeleton({ boxHeight: 320, radius: 16 })
      }
      .width('100%')
    } else if (this.compact() && !this.week) {
      Column({ space: 20 }) {
        ForEach(this.days.slice(0, 2), (d: ScheduleDay) => {
          this.compactDay(d)
        }, (d: ScheduleDay) => `cd-${d.date}-${d.tasks.length}-${data.version}`)
        Btn({
          label: str.scheduleWeek,
          variant: 'secondary',
          icon: 'schedule',
          fill: true,
          onTap: () => {
            this.week = true;
          },
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    } else {
      this.weekGrid()
    }
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Column() {
            if (this.compact()) {
              PageHead({
                title: str.scheduleTitle,
                showBack: true,
                onBack: () => nav.go('/'),
              })
            } else {
              PageHead({ title: str.scheduleTitle })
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
              this.controlsCard()
              this.content()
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

      this.taskSheet()
      if (this.mockTask !== null) {
        MockSheet({
          task: this.mockTask as Task,
          onConfirm: () => this.onMockConfirm(),
          onCancel: () => {
            this.mockTask = null;
          },
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
