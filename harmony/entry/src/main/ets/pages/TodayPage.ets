// 今天页（移植自 client/src/pages/TodayPage.tsx）：简报、倒计时、任务列表（可顺延/跳过/完成）、继续上次、本周概览。
import { Countdown, Course, Task, TaskProgress, Today } from '../model/Types';
import { notifications as apiNotifications, courses as apiCourses, today as apiToday, updateTask } from '../api/Api';
import { Json } from '../api/Http';
import { applyChange, breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { str } from '../common/Strings';
import { addDaysIso, longDate } from '../common/Format';
import { ErrorView, fsOf, gutter, Icon, IconBtn, lhOf, Notice, Skeleton } from '../ui/Kit';
import { CountdownPill, TaskCard, TaskMenuItem } from '../ui/TaskCard';
import { startSession, startTask } from '../features/Start';
import { AllDone, Briefing, EmptyToday, MockSheet, ResumeCard, TasksHeader, TimeSheet, WeekOverview } from '../features/today/TodayParts';

function cloneTask(t: Task): Task {
  return {
    id: t.id, course_id: t.course_id, date: t.date, kind: t.kind, title: t.title, minutes: t.minutes,
    status: t.status, reason: t.reason, moved_from: t.moved_from, pinned: t.pinned, kp_ids: t.kp_ids,
    session_id: t.session_id, progress: t.progress,
  };
}

function cloneToday(t: Today): Today {
  return {
    date: t.date, briefing: t.briefing, minutes_available: t.minutes_available, minutes_planned: t.minutes_planned,
    progress: t.progress, countdowns: t.countdowns, resume: t.resume, tasks: t.tasks.slice(), done: t.done.slice(),
    notice: t.notice, tomorrow: t.tomorrow,
  };
}

@ComponentV2
export struct TodayPage {
  @Local today: Today | null = null;
  @Local courses: Course[] = [];
  @Local unread: number = 0;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local showDone: boolean = false;
  @Local timeOpen: boolean = false;
  @Local mockTask: Task | null = null;
  private sub = -1;
  private loaded = false;

  aboutToAppear(): void {
    const ctx = new PageContext();
    ctx.route = '/';
    ctx.chips = [new ContextChip('route', str.todayTitle)];
    ui.setContext(ctx);
    void this.load(true);
    this.sub = data.subscribe(['today', 'courses', 'notifications'], () => {
      void this.load(false);
    });
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  async load(showLoading: boolean): Promise<void> {
    if (showLoading) {
      this.loading = true;
      this.error = '';
    }
    try {
      const t = await apiToday();
      let cs: Course[] = [];
      try {
        cs = await apiCourses();
      } catch (e) {
        // 课程列表失败不影响任务展示
      }
      let unread = 0;
      try {
        unread = (await apiNotifications()).unread;
      } catch (e) {
        // 通知失败不影响任务展示
      }
      this.today = t;
      this.courses = cs;
      this.unread = unread;
      this.loaded = true;
      this.error = '';
      this.loading = false;
    } catch (e) {
      this.error = errorText(e);
      this.loading = false;
    }
  }

  // ---------- 数据访问（build 里避免反复判空） ----------

  hasToday(): boolean {
    return this.today !== null;
  }

  dateText(): string {
    return this.today === null ? '' : longDate(this.today.date);
  }

  noticeText(): string {
    return this.today !== null && this.today.notice !== null ? this.today.notice : '';
  }

  briefingText(): string {
    return this.today !== null && this.today.briefing !== null ? this.today.briefing : '';
  }

  countdowns(): Countdown[] {
    return this.today === null ? [] : this.today.countdowns;
  }

  tasks(): Task[] {
    return this.today === null ? [] : this.today.tasks;
  }

  doneTasks(): Task[] {
    return this.today === null ? [] : this.today.done;
  }

  tomorrow(): Task[] {
    return this.today === null ? [] : this.today.tomorrow;
  }

  hasResume(): boolean {
    return this.today !== null && this.today.resume !== null;
  }

  resumeColor(): number {
    if (this.today === null || this.today.resume === null) return 0;
    return this.courseColor(this.today.resume.course_id);
  }

  resumeCourseName(): string {
    if (this.today === null || this.today.resume === null) return '';
    return this.courseName(this.today.resume.course_id);
  }

  progress(): TaskProgress {
    if (this.today === null) return { done: 0, total: 0 };
    return this.today.progress;
  }

  minutesPlanned(): number {
    return this.today === null ? 0 : this.today.minutes_planned;
  }

  minutesAvailable(): number {
    return this.today === null ? 120 : this.today.minutes_available;
  }

  noCourses(): boolean {
    return this.loaded && this.today !== null && this.courses.length === 0;
  }

  courseName(courseId: string): string {
    for (const c of this.courses) {
      if (c.id === courseId) return c.name;
    }
    return '';
  }

  courseColor(courseId: string): number {
    for (const c of this.courses) {
      if (c.id === courseId) return c.color;
    }
    return 0;
  }

  menu(): TaskMenuItem[] {
    return [
      new TaskMenuItem('tomorrow', str.todayMoveTomorrow, 'forward'),
      new TaskMenuItem('skip', str.todaySkip, 'close'),
      new TaskMenuItem('goCourse', str.todayGoCourse, 'courses'),
    ];
  }

  taskKey(t: Task): string {
    const p = t.progress;
    const prog = p === null ? '-' : `${p.done}/${p.total}`;
    return `${t.id}|${t.status}|${t.title}|${t.minutes}|${t.moved_from ?? ''}|${t.pinned ? 1 : 0}|${prog}|${t.kp_ids.length}`;
  }

  /** 乐观更新：先从本地列表移除，失败时整页回滚快照 */
  async update(task: Task, status: string | null, date: string | null): Promise<void> {
    const cur = this.today;
    if (cur === null) return;
    const next = cloneToday(cur);
    next.tasks = next.tasks.filter((x: Task) => x.id !== task.id);
    if (status === 'done' || status === 'skipped') {
      const moved = cloneTask(task);
      moved.status = status;
      if (status === 'done' && moved.progress !== null) {
        const np = moved.progress.done + 1;
        moved.progress = { done: np > moved.progress.total ? moved.progress.total : np, total: moved.progress.total };
        next.progress = { done: next.progress.done + 1, total: next.progress.total };
      }
      next.done.push(moved);
    }
    this.today = next;
    const patch: Json = {};
    if (status !== null) patch['status'] = status;
    if (date !== null) patch['date'] = date;
    const r = await applyChange(() => updateTask(task.id, patch));
    if (r === null) this.today = cur;
  }

  onMenu(task: Task, key: string): void {
    if (key === 'tomorrow') {
      const d = this.today;
      if (d !== null) void this.update(task, null, addDaysIso(d.date, 1));
    } else if (key === 'skip') {
      void this.update(task, 'skipped', null);
    } else if (key === 'goCourse') {
      nav.go(`/c/${task.course_id}`);
    }
  }

  openMock(t: Task): void {
    this.mockTask = t;
  }

  @Builder
  pageHeader() {
    Row({ space: 8 }) {
      Column({ space: 2 }) {
        Text(str.todayTitle)
          .fontSize(fsOf('h1'))
          .lineHeight(lhOf('h1'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.dateText() !== '') {
          Text(this.dateText())
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_secondary'))
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (isCompactBp(breakpoint.bp)) {
        Row({ space: 2 }) {
          IconBtn({ icon: 'schedule', label: str.navSchedule, onTap: () => nav.go('/schedule') })
          IconBtn({ icon: 'bell', badge: this.unread > 0, label: str.navNotifications, onTap: () => nav.go('/notifications') })
        }
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 64 })
    .padding({ left: gutter(), right: gutter(), top: 12, bottom: 4 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  taskCard(t: Task, doneEnabled: boolean) {
    TaskCard({
      task: t,
      courseName: this.courseName(t.course_id),
      color: this.courseColor(t.course_id),
      menu: doneEnabled ? this.menu() : [],
      doneEnabled: doneEnabled,
      highlight: doneEnabled && ui.highlightKey(['today']) > 0,
      labelMore: str.actionMore,
      labelDone: str.actionDone,
      labelDoneState: str.todayDone,
      labelStart: str.actionStart,
      onStart: () => startTask(t, (m: Task) => {
        this.openMock(m);
      }),
      onDone: () => {
        if (doneEnabled) void this.update(t, 'done', null);
      },
      onMenu: (key: string) => {
        if (doneEnabled) this.onMenu(t, key);
      },
    })
  }

  @Builder
  mainColumn() {
    Column({ space: 16 }) {
      if (this.noticeText() !== '') {
        Notice({ text: this.noticeText(), tone: 'info' })
      }
      if (this.briefingText() !== '') {
        Briefing({ text: this.briefingText() })
      }
      if (this.countdowns().length > 0) {
        Scroll() {
          Row({ space: 8 }) {
            ForEach(this.countdowns(), (c: Countdown) => {
              CountdownPill({ countdown: c, to: `/c/${c.course_id}` })
            }, (c: Countdown) => `${c.course_id}-${c.days_left}-${c.urgent ? 1 : 0}`)
          }
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .align(Alignment.Start)
      }
      if (isCompactBp(breakpoint.bp) && this.hasResume() && this.today !== null && this.today.resume !== null) {
        ResumeCard({ resume: this.today.resume, color: this.resumeColor(), courseName: this.resumeCourseName() })
      }

      if (!this.hasToday()) {
        if (this.error !== '' && !this.loading) {
          ErrorView({ message: this.error, onRetry: () => { void this.load(true); } })
        } else {
          Column({ space: 12 }) {
            Skeleton({ boxHeight: 44, radius: 12 })
            Skeleton({ boxHeight: 68, radius: 16 })
            Skeleton({ boxHeight: 68, radius: 16 })
            Skeleton({ boxHeight: 68, radius: 16 })
          }
          .width('100%')
        }
      } else if (this.noCourses()) {
        EmptyToday()
      } else {
        Column({ space: 12 }) {
          TasksHeader({
            progress: this.progress(),
            minutesPlanned: this.minutesPlanned(),
            minutesAvailable: this.minutesAvailable(),
            onAdjust: () => {
              this.timeOpen = true;
            },
          })

          if (this.tasks().length === 0) {
            AllDone({
              tomorrow: this.tomorrow(),
              courses: this.courses,
              onQuick: () => {
                void startSession({ kind: 'quick', count: 5 });
              },
            })
          } else {
            Column({ space: 8 }) {
              ForEach(this.tasks(), (t: Task) => {
                this.taskCard(t, true)
              }, (t: Task) => this.taskKey(t))
            }
            .width('100%')
          }

          if (this.doneTasks().length > 0) {
            Column({ space: 8 }) {
              Row({ space: 6 }) {
                Icon({ name: this.showDone ? 'chevronUp' : 'chevronDown', dim: 18, tone: 'secondary' })
                Text(`${str.todayDone} ${this.doneTasks().length}`)
                  .fontSize(fsOf('bodySm'))
                  .lineHeight(lhOf('bodySm'))
                  .fontColor($r('app.color.text_secondary'))
              }
              .width('100%')
              .height(40)
              .onClick(() => {
                this.showDone = !this.showDone;
              })

              if (this.showDone) {
                ForEach(this.doneTasks(), (t: Task) => {
                  this.taskCard(t, false)
                }, (t: Task) => `done-${this.taskKey(t)}`)
              }
            }
            .width('100%')
          }
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  sideColumn() {
    Column({ space: 24 }) {
      if (this.hasResume() && this.today !== null && this.today.resume !== null) {
        ResumeCard({ resume: this.today.resume, color: this.resumeColor(), courseName: this.resumeCourseName() })
      }
      if (this.hasToday() && !this.noCourses()) {
        Column({ space: 12 }) {
          Row() {
            Text('本周')
              .fontSize(fsOf('h3'))
              .lineHeight(lhOf('h3'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
          }
          .width('100%')
          .constraintSize({ minHeight: 32 })

          Column() {
            WeekOverview()
          }
          .width('100%')
          .padding(16)
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack() {
      Column() {
        this.pageHeader()
        Scroll() {
          Row() {
            if (isCompactBp(breakpoint.bp)) {
              Column() {
                this.mainColumn()
              }
              .layoutWeight(1)
            } else {
              Row({ space: 24 }) {
                Column() {
                  this.mainColumn()
                }
                .layoutWeight(3)

                Column() {
                  this.sideColumn()
                }
                .layoutWeight(2)
              }
              .layoutWeight(1)
              .alignItems(VerticalAlign.Top)
            }
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .padding({ left: gutter(), right: gutter(), top: 8, bottom: isCompactBp(breakpoint.bp) ? 150 : 32 })
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
      .width('100%')
      .height('100%')

      if (this.timeOpen && this.hasToday()) {
        TimeSheet({
          current: this.minutesAvailable(),
          onClose: () => {
            this.timeOpen = false;
          },
        })
      }

      if (this.mockTask !== null) {
        MockSheet({
          task: this.mockTask,
          onConfirm: () => {
            const t = this.mockTask;
            this.mockTask = null;
            if (t !== null) {
              void startSession({ kind: 'mock', course_id: t.course_id, task_id: t.id });
            }
          },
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
