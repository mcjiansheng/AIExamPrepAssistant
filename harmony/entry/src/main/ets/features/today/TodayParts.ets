// 今天页的组成部分：每日简报、继续上次、本周概览、调整时间、全部完成、模拟卷确认（移植自 client/src/features/today/TodayParts.tsx）。
import { Course, PracticeNew, Resume, Schedule, ScheduleDay, Task, TaskProgress } from '../../model/Types';
import { courses as apiCourses, practice as apiPractice, schedule as apiSchedule, setTodayMinutes } from '../../api/Api';
import { prefs } from '../../store/Prefs';
import { applyChange, breakpoint, data, isCompactBp, nav } from '../../store/Stores';
import { str, basisText, sessionKindText } from '../../common/Strings';
import { ago, addDaysIso, duration, relativeDay, shortDate, todayIso, weekday } from '../../common/Format';
import { Btn, Chip, courseColorRes, fsOf, Icon, IconBtn, lhOf, Ring, Skeleton, NumStepper } from '../../ui/Kit';

const BRIEF_KEY = 'fullgrid.brief.hidden';
const PRESETS: number[] = [30, 60, 90, 120, 180, 240];

// ---------- 每日简报 ----------

@ComponentV2
export struct Briefing {
  @Param text: string = '';
  @Local hidden: boolean = false;

  aboutToAppear(): void {
    this.hidden = prefs.getString(BRIEF_KEY) === todayIso() || this.text === '';
  }

  close(): void {
    prefs.set(BRIEF_KEY, todayIso());
    this.hidden = true;
  }

  build() {
    if (!this.hidden && this.text !== '') {
      Row({ space: 10 }) {
        Icon({ name: 'assistant', dim: 18, tone: 'accent' })
        Text(this.text)
          .fontSize(fsOf('bodySm'))
          .lineHeight(22)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        IconBtn({ icon: 'close', btnSize: 'sm', label: '收起简报', onTap: () => this.close() })
      }
      .width('100%')
      .padding({ left: 14, right: 6, top: 10, bottom: 10 })
      .borderRadius(16)
      .backgroundColor($r('app.color.accent_soft'))
      .alignItems(VerticalAlign.Top)
    }
  }
}

// ---------- 继续上次 ----------

@ComponentV2
export struct ResumeCard {
  @Require @Param resume: Resume;
  @Param color: number = 0;
  @Param courseName: string = '';

  subText(): string {
    const parts: string[] = [];
    if (this.courseName !== '') parts.push(this.courseName);
    if (this.resume.detail !== null && this.resume.detail !== '') parts.push(this.resume.detail);
    parts.push(ago(this.resume.updated_at));
    return parts.join(' · ');
  }

  caption(): string {
    const device = this.resume.device;
    if (device !== null && device !== '') return `${str.todayResume} · 来自${device}`;
    return str.todayResume;
  }

  build() {
    Row({ space: 12 }) {
      Row() {
        Icon({ name: this.resume.kind === 'kp' ? 'learn' : 'play', dim: 20, tone: 'accent' })
      }
      .width(44)
      .height(44)
      .borderRadius(14)
      .backgroundColor($r('app.color.bg_surface'))
      .justifyContent(FlexAlign.Center)
      .flexShrink(0)

      Column({ space: 2 }) {
        Text(this.caption())
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.accent'))
        Text(this.resume.title)
          .fontSize(fsOf('h3'))
          .lineHeight(lhOf('h3'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.subText())
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Icon({ name: 'chevronRight', dim: 18, tone: 'tertiary' })
    }
    .width('100%')
    .padding(16)
    .borderRadius(16)
    .backgroundColor($r('app.color.accent_soft'))
    .border({ width: { left: 4 }, color: courseColorRes(this.color) })
    .alignItems(VerticalAlign.Center)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.985 })
    .accessibilityText(`${str.todayResume}：${this.resume.title}`)
    .onClick(() => nav.go(this.resume.href))
  }
}

// ---------- 今日任务头 ----------

@ComponentV2
export struct TasksHeader {
  @Require @Param progress: TaskProgress;
  @Param minutesPlanned: number = 0;
  @Param minutesAvailable: number = 0;
  @Event onAdjust: () => void = () => {};

  ratio(): number {
    if (this.progress.total <= 0) return 0;
    return this.progress.done / this.progress.total * 100;
  }

  build() {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        Ring({ value: this.ratio(), dim: 44, stroke: 5, tone: 'accent' })
        Text(`${this.progress.done}/${this.progress.total}`)
          .fontSize(fsOf('caption'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
      }
      .accessibilityText(`今日进度：${this.progress.done}/${this.progress.total}`)

      Column({ space: 0 }) {
        Text(str.todayTasks)
          .fontSize(fsOf('h3'))
          .lineHeight(lhOf('h3'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
        Text(`约 ${duration(this.minutesPlanned)} · 今天可用 ${duration(this.minutesAvailable)}`)
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_secondary'))
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Btn({ label: str.todayAdjust, variant: 'text', btnSize: 'sm', icon: 'clock', onTap: () => this.onAdjust() })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}

// ---------- 调整今天可用时间（弹层） ----------

@ComponentV2
export struct TimeSheet {
  @Param current: number = 120;
  @Event onClose: () => void = () => {};
  @Local value: number = 120;
  @Local busy: boolean = false;

  aboutToAppear(): void {
    this.value = this.current;
  }

  async save(): Promise<void> {
    this.busy = true;
    const r = await applyChange(() => setTodayMinutes(this.value));
    this.busy = false;
    if (r !== null) this.onClose();
  }

  build() {
    Stack({ alignContent: isCompactBp(breakpoint.bp) ? Alignment.Bottom : Alignment.Center }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.scrim'))
        .onClick(() => this.onClose())

      Column() {
        Row({ space: 8 }) {
          Text(str.todayTimeTitle)
            .fontSize(fsOf('h2'))
            .lineHeight(lhOf('h2'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          IconBtn({ icon: 'close', label: str.actionClose, onTap: () => this.onClose() })
        }
        .width('100%')
        .constraintSize({ minHeight: 56 })
        .padding({ left: 24, right: 12, top: 12, bottom: 4 })

        Column({ space: 24 }) {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(PRESETS, (m: number) => {
              Row() {
                Chip({ label: duration(m), selected: this.value === m, onTap: () => { this.value = m; } })
              }
              .margin({ right: 8, bottom: 8 })
            }, (m: number) => `${m}-${this.value === m ? 1 : 0}`)
          }
          .width('100%')

          Row({ space: 12 }) {
            Text('自定义')
              .fontSize(fsOf('body'))
              .fontColor($r('app.color.text_secondary'))
              .layoutWeight(1)
            NumStepper({ value: this.value, min: 15, max: 600, step: 15, format: 'duration', onChange: (v: number) => { this.value = v; } })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 8, bottom: 24 })

        Row() {
          Btn({ label: str.actionConfirm, variant: 'primary', btnSize: 'lg', fill: true, loading: this.busy, onTap: () => { void this.save(); } })
        }
        .width('100%')
        .padding({ left: 24, right: 24, bottom: 20 })
      }
      .width(isCompactBp(breakpoint.bp) ? '100%' : 480)
      .constraintSize({ maxHeight: '86%' })
      .backgroundColor($r('app.color.bg_raised'))
      .borderRadius(isCompactBp(breakpoint.bp) ? { topLeft: 24, topRight: 24 } : 24)
    }
    .width('100%')
    .height('100%')
  }
}

// ---------- 本周概览（今天页侧栏） ----------

@ComponentV2
export struct WeekOverview {
  @Local schedule: Schedule | null = null;
  @Local courses: Course[] = [];
  private sub = -1;

  aboutToAppear(): void {
    void this.load();
    this.sub = data.subscribe(['schedule', 'courses'], () => {
      void this.load();
    });
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  async load(): Promise<void> {
    const from = todayIso();
    try {
      const s = await apiSchedule(from, addDaysIso(from, 6));
      this.schedule = s;
      this.courses = await apiCourses();
    } catch (e) {
      // 概览失败就留空
    }
  }

  colorOf(courseId: string): number {
    for (const c of this.courses) {
      if (c.id === courseId) return c.color;
    }
    return 0;
  }

  maxMinutes(): number {
    const s = this.schedule;
    if (s === null) return 60;
    let m = 60;
    for (const d of s.days) {
      if (d.minutes_available > m) m = d.minutes_available;
      if (d.minutes_planned > m) m = d.minutes_planned;
    }
    return m;
  }

  barWidth(d: ScheduleDay): string {
    const pct = Math.max(12, Math.round(d.minutes_available / this.maxMinutes() * 100));
    return `${pct}%`;
  }

  dayName(date: string): string {
    const r = relativeDay(date);
    if (r.length <= 2) return r;
    return weekday(date);
  }

  isToday(date: string): boolean {
    return date === todayIso();
  }

  build() {
    Column({ space: 8 }) {
      if (this.schedule === null) {
        ForEach([0, 1, 2, 3], (i: number) => {
          Skeleton({ boxHeight: 32, radius: 8 })
        }, (i: number) => `wk-sk-${i}`)
      } else {
        ForEach(this.schedule.days, (d: ScheduleDay) => {
          Row({ space: 10 }) {
            Column({ space: 0 }) {
              Text(this.dayName(d.date))
                .fontSize(fsOf('caption'))
                .lineHeight(lhOf('caption'))
                .fontWeight(FontWeight.Medium)
                .fontColor(this.isToday(d.date) ? $r('app.color.accent') : $r('app.color.text_primary'))
              Text(shortDate(d.date))
                .fontSize(fsOf('caption'))
                .lineHeight(lhOf('caption'))
                .fontColor($r('app.color.text_tertiary'))
            }
            .width(42)
            .alignItems(HorizontalAlign.Start)

            Row() {
              Row() {
                ForEach(d.tasks, (t: Task) => {
                  Row()
                    .height(10)
                    .layoutWeight(Math.max(1, t.minutes))
                    .backgroundColor(courseColorRes(this.colorOf(t.course_id)))
                    .opacity(t.status === 'done' ? 0.4 : 1)
                }, (t: Task) => `${t.id}-${t.status}-${t.minutes}`)
              }
              .width(this.barWidth(d))
              .height(10)
              .borderRadius(5)
              .backgroundColor($r('app.color.bg_sunken'))
              .clip(true)
            }
            .layoutWeight(1)
            .height(10)
            .borderRadius(5)
            .backgroundColor($r('app.color.bg_sunken'))
            .clip(true)
            .accessibilityText(`${relativeDay(d.date)}：安排 ${d.minutes_planned} 分钟`)

            if (d.exams.length > 0) {
              Row({ space: 4 }) {
                Icon({ name: 'flag', dim: 16, tone: 'warning' })
                Text(d.exams[0].name)
                  .fontSize(fsOf('caption'))
                  .lineHeight(lhOf('caption'))
                  .fontColor(courseColorRes(d.exams[0].color))
                  .maxLines(1)
              }
              .flexShrink(0)
            } else {
              Text(d.minutes_planned > 0 ? `${d.minutes_planned} 分` : '')
                .fontSize(fsOf('caption'))
                .lineHeight(lhOf('caption'))
                .fontColor($r('app.color.text_tertiary'))
                .width(44)
                .textAlign(TextAlign.End)
            }
          }
          .width('100%')
          .padding({ top: 4, bottom: 4 })
          .alignItems(VerticalAlign.Center)
        }, (d: ScheduleDay) => `${d.date}-${d.minutes_planned}-${d.minutes_available}-${d.tasks.length}-${d.exams.length}`)

        Row() {
          Btn({ label: str.navSchedule, variant: 'text', btnSize: 'sm', icon: 'chevronRight', onTap: () => nav.go('/schedule') })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
      }
    }
    .width('100%')
  }
}

// ---------- 全部完成 ----------

@ComponentV2
export struct AllDone {
  @Param tomorrow: Task[] = [];
  @Param courses: Course[] = [];
  @Event onQuick: () => void = () => {};

  courseName(courseId: string): string {
    for (const c of this.courses) {
      if (c.id === courseId) return c.name;
    }
    return '';
  }

  build() {
    Column({ space: 12 }) {
      Stack({ alignContent: Alignment.Center }) {
        Ring({ value: 100, dim: 64, stroke: 6, tone: 'success' })
        Icon({ name: 'check', dim: 28, tone: 'success' })
      }
      .accessibilityText('今天的任务全部完成')

      Text(str.todayAllDone)
        .fontSize(fsOf('h3'))
        .lineHeight(lhOf('h3'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))

      if (this.tomorrow.length > 0) {
        Column({ space: 4 }) {
          Text(str.todayTomorrow)
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_tertiary'))
          ForEach(this.tomorrow.slice(0, 3), (t: Task) => {
            Text(`${this.courseName(t.course_id)} · ${t.title}`)
              .fontSize(fsOf('bodySm'))
              .lineHeight(lhOf('bodySm'))
              .fontColor($r('app.color.text_secondary'))
              .textAlign(TextAlign.Center)
          }, (t: Task) => `${t.id}-${t.title}`)
        }
        .alignItems(HorizontalAlign.Center)
      }

      Btn({ label: str.todayMoreQuick, variant: 'primary', icon: 'quick', onTap: () => this.onQuick() })
    }
    .width('100%')
    .padding(24)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .alignItems(HorizontalAlign.Center)
  }
}

// ---------- 模拟卷确认（弹层） ----------

@ComponentV2
export struct MockSheet {
  @Require @Param task: Task;
  @Event onConfirm: () => void = () => {};
  @Event onCancel: () => void = () => {};
  @Local mock: PracticeNew | null = null;

  aboutToAppear(): void {
    void this.load();
  }

  async load(): Promise<void> {
    try {
      const hub = await apiPractice(this.task.course_id);
      this.mock = hub.mock;
    } catch (e) {
      // 留空，弹层里仍可取消
    }
  }

  build() {
    Stack({ alignContent: isCompactBp(breakpoint.bp) ? Alignment.Bottom : Alignment.Center }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.scrim'))
        .onClick(() => this.onCancel())

      Column() {
        Row({ space: 8 }) {
          Text(sessionKindText('mock'))
            .fontSize(fsOf('h2'))
            .lineHeight(lhOf('h2'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          IconBtn({ icon: 'close', label: str.actionClose, onTap: () => this.onCancel() })
        }
        .width('100%')
        .constraintSize({ minHeight: 56 })
        .padding({ left: 24, right: 12, top: 12, bottom: 4 })

        Column({ space: 8 }) {
          if (this.mock !== null) {
            Text(`${this.mock.count} 道题 · ${duration(this.mock.minutes)}`)
              .fontSize(fsOf('h2'))
              .lineHeight(lhOf('h2'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
            Text(`按考试形式出一整套，计时作答。题型分布依据：${basisText(this.mock.basis)}。`)
              .fontSize(fsOf('body'))
              .lineHeight(lhOf('body'))
              .fontColor($r('app.color.text_secondary'))
          } else {
            Skeleton({ boxHeight: 48, radius: 12 })
          }
        }
        .width('100%')
        .padding({ left: 24, right: 24, top: 8, bottom: 24 })
        .alignItems(HorizontalAlign.Start)

        Row({ space: 12 }) {
          Row() {
            Btn({ label: str.actionCancel, variant: 'neutral', fill: true, onTap: () => this.onCancel() })
          }
          .layoutWeight(1)
          Row() {
            Btn({ label: str.actionStart, variant: 'primary', icon: 'play', fill: true, onTap: () => this.onConfirm() })
          }
          .layoutWeight(1)
        }
        .width('100%')
        .padding({ left: 24, right: 24, bottom: 20 })
      }
      .width(isCompactBp(breakpoint.bp) ? '100%' : 480)
      .backgroundColor($r('app.color.bg_raised'))
      .borderRadius(isCompactBp(breakpoint.bp) ? { topLeft: 24, topRight: 24 } : 24)
    }
    .width('100%')
    .height('100%')
  }
}

// ---------- 空状态 ----------

@ComponentV2
export struct EmptyToday {
  build() {
    Column({ space: 16 }) {
      Text('还没有课程')
        .fontSize(fsOf('body'))
        .lineHeight(lhOf('body'))
        .fontColor($r('app.color.text_secondary'))
      Row({ space: 8 }) {
        Btn({ label: str.todayEmpty, variant: 'primary', icon: 'plus', onTap: () => nav.go('/courses/new') })
        Btn({ label: str.todaySample, variant: 'text', onTap: () => nav.go('/courses') })
      }
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .padding(24)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .alignItems(HorizontalAlign.Center)
  }
}
