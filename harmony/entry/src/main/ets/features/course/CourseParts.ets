// 课程卡（列表）、准备度、课程设置弹层、整理状态（移植自 client/src/features/course/CourseParts.tsx）。
import { continueJob, courseHome as apiCourseHome, deleteCourse, job as apiJob, updateCourse } from '../../api/Api';
import { Course, CourseHome, Job, MapChapter } from '../../model/Types';
import { applyChange, breakpoint, data, errorText, isCompactBp, nav, ui } from '../../store/Stores';
import { longDate, tokens } from '../../common/Format';
import { str } from '../../common/Strings';
import { confirmDialog } from '../../ui/Dialogs';
import { iconRes } from '../../ui/Icons';
import { MiniMap } from '../../ui/KnowledgeMap';
import { ItemRow } from '../../ui/List';
import { Btn, Chip, courseColorRes, Field, fsOf, IconBtn, lhOf, Notice, ProgressBar, SegOption, Segmented, Skeleton, NumStepper, Tag } from '../../ui/Kit';

export function readinessText(course: Course): string {
  const mastered = course.readiness.mastered;
  const total = course.readiness.total;
  if (total <= 0) return str.courseNoKps;
  if (mastered >= total) return '重点全部掌握了';
  return `重点还差 ${total - mastered} 个没掌握`;
}

export function examLine(course: Course): string {
  if (course.exam_date === null || course.exam_date === '') return '考试日期未定';
  if (course.days_left !== null && course.days_left < 0) return '考试已结束';
  return `${longDate(course.exam_date)}考试`;
}

export function readinessPercent(course: Course): string {
  const total = course.readiness.total;
  if (total <= 0) return '—';
  return `${Math.round((course.readiness.mastered / total) * 100)}%`;
}

/** 上传后：任务在等确认用量时弹出估算，确认后继续整理。返回是否已开始整理。 */
export async function confirmIngest(job: Job | null): Promise<boolean> {
  if (job === null || job.status !== 'needs_input' || job.estimate === null) return false;
  const ok = await ui.requestEstimate(job.estimate);
  if (!ok) return false;
  await continueJob(job.id);
  return true;
}

@ComponentV2
export struct ConfirmIngestNotice {
  @Require @Param jobId: string;
  @Local job: Job | null = null;
  @Local busy: boolean = false;

  aboutToAppear(): void {
    void this.load();
  }

  async load(): Promise<void> {
    try {
      this.job = await apiJob(this.jobId);
    } catch (e) {
      this.job = null;
    }
  }

  estimateText(): string {
    const j = this.job;
    if (j !== null && j.estimate !== null) {
      return str.confirmIngest(`${tokens(j.estimate.tokens_min)}–${tokens(j.estimate.tokens_max)}`);
    }
    return str.courseWaitingConfirm;
  }

  async start(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await continueJob(this.jobId);
      data.invalidate(['materials', 'course', 'courses']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  build() {
    Row({ space: 12 }) {
      Text(this.estimateText())
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      Btn({
        label: str.courseStartOrganize,
        variant: 'primary',
        btnSize: 'sm',
        loading: this.busy,
        onTap: () => {
          void this.start();
        },
      })
    }
    .width('100%')
    .padding({ left: 16, right: 12, top: 10, bottom: 10 })
    .borderRadius(16)
    .backgroundColor($r('app.color.accent_soft'))
    .alignItems(VerticalAlign.Center)
    .constraintSize({ minHeight: 56 })
  }
}

@ComponentV2
export struct OrganizingNotice {
  @Require @Param course: Course;

  state(): string {
    return this.course.organizing.state;
  }

  stage(): string {
    const s = this.course.organizing.stage;
    return s !== null && s !== '' ? s : str.courseOrganizing;
  }

  percent(): string {
    const p = this.course.organizing.progress;
    return `${Math.round((p !== null ? p : 0) * 100)}%`;
  }

  jobId(): string {
    const id = this.course.organizing.job_id;
    return id !== null ? id : '';
  }

  attention(): string {
    const a = this.course.organizing.attention;
    return a !== null ? a : '';
  }

  connect(): void {
    ui.requestConnect(null).then((ok: boolean) => {
      if (ok) data.invalidate(['providers', 'materials', 'courses', 'today']);
    }, (e: Error) => {});
  }

  build() {
    if (this.state() === 'waiting_ai') {
      Row({ space: 12 }) {
        Text(str.courseWaitingAi)
          .fontSize(fsOf('bodySm'))
          .lineHeight(lhOf('bodySm'))
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        Btn({
          label: str.aiTitle,
          variant: 'primary',
          btnSize: 'sm',
          icon: 'key',
          onTap: () => this.connect(),
        })
      }
      .width('100%')
      .padding({ left: 16, right: 12, top: 10, bottom: 10 })
      .borderRadius(16)
      .backgroundColor($r('app.color.accent_soft'))
      .alignItems(VerticalAlign.Center)
      .constraintSize({ minHeight: 56 })
    } else if (this.state() === 'waiting_confirm' && this.jobId() !== '') {
      ConfirmIngestNotice({ jobId: this.jobId() })
    } else if (this.state() === 'working') {
      Column({ space: 8 }) {
        Row() {
          Text(this.stage())
            .fontSize(fsOf('bodySm'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.accent'))
            .layoutWeight(1)
          Text(this.percent())
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_tertiary'))
        }
        .width('100%')
        ProgressBar({ ratio: this.course.organizing.progress !== null ? this.course.organizing.progress as number : 0 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    } else if (this.state() === 'attention' && this.attention() !== '') {
      Notice({ text: this.attention(), tone: 'warn', icon: 'warning' })
    }
  }
}

@ComponentV2
export struct CourseCard {
  @Require @Param course: Course;
  @Local home: CourseHome | null = null;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['courseHome'], () => {
      void this.loadHome();
    });
    void this.loadHome();
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) {
      data.unsubscribe(this.sub);
      this.sub = -1;
    }
  }

  async loadHome(): Promise<void> {
    try {
      this.home = await apiCourseHome(this.course.id);
    } catch (e) {
      // 缩略图加载不到时保留骨架
    }
  }

  urgent(): boolean {
    const d = this.course.days_left;
    return d !== null && d >= 0 && d <= 3;
  }

  showDays(): boolean {
    const d = this.course.days_left;
    return d !== null && d >= 0;
  }

  daysNum(): string {
    return this.course.days_left !== null ? `${this.course.days_left}` : '';
  }

  organizing(): boolean {
    return this.course.organizing.state === 'working';
  }

  organizingText(): string {
    const s = this.course.organizing.stage;
    return s !== null && s !== '' ? s : str.courseOrganizing;
  }

  organizingProgress(): number {
    return this.course.organizing.progress !== null ? this.course.organizing.progress as number : 0;
  }

  waitingText(): string {
    return this.course.organizing.state === 'waiting_ai' ? str.courseWaitingAi : str.courseWaitingConfirm;
  }

  menuItems(): MenuElement[] {
    return [
      {
        value: str.courseSettings,
        icon: iconRes('settings'),
        action: () => nav.go(`/c/${this.course.id}?settings=1`),
      },
      {
        value: str.actionDelete,
        icon: iconRes('trash'),
        action: () => this.askDelete(),
      },
    ];
  }

  askDelete(): void {
    confirmDialog(this.getUIContext(), str.courseDeleteTitle(this.course.name), str.courseDeleteBody, str.actionDelete,
      () => {
        void this.doDelete();
      });
  }

  async doDelete(): Promise<void> {
    try {
      await deleteCourse(this.course.id);
      data.invalidate(['courses', 'today', 'schedule']);
      ui.toast('已删除');
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  mapChapters(): MapChapter[] {
    const h = this.home;
    return h !== null ? h.map.chapters : [];
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Column({ space: 4 }) {
          Row({ space: 8 }) {
            Text(this.course.name)
              .fontSize(fsOf('h3'))
              .lineHeight(lhOf('h3'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            if (this.course.sample) {
              Tag({ text: str.courseSampleTag })
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
          Text(examLine(this.course))
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (this.showDays()) {
          Row({ space: 2 }) {
            Text(this.daysNum())
              .fontSize(fsOf('h2'))
              .fontWeight(FontWeight.Bold)
              .fontColor(this.urgent() ? $r('app.color.danger') : $r('app.color.text_primary'))
            Text('天')
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_secondary'))
          }
          .alignItems(VerticalAlign.Bottom)
        }
        Row() {
          IconBtn({ icon: 'more', btnSize: 'md', label: str.actionMore })
        }
        .hitTestBehavior(HitTestMode.Block)
        .bindMenu(this.menuItems())
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.home !== null) {
        MiniMap({
          chapters: this.mapChapters(),
          cell: 7,
          perRow: 28,
          label: `${this.course.name}知识点地图缩略`,
        })
      } else {
        Skeleton({ boxHeight: 24, radius: 12 })
      }

      if (this.organizing()) {
        Column({ space: 8 }) {
          Text(this.organizingText())
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.accent'))
          ProgressBar({ ratio: this.organizingProgress() })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      } else if (this.course.organizing.state === 'waiting_ai' || this.course.organizing.state === 'waiting_confirm') {
        Text(this.waitingText())
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.warning'))
          .width('100%')
      } else {
        Row({ space: 8 }) {
          Text(readinessPercent(this.course))
            .fontSize(fsOf('bodySm'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
          Text(readinessText(this.course))
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
            .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: { left: 4 }, color: courseColorRes(this.course.color) })
    .alignItems(HorizontalAlign.Start)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.99 })
    .accessibilityText(`${this.course.name}，${examLine(this.course)}，${readinessText(this.course)}`)
    .onClick(() => nav.go(`/c/${this.course.id}`))
  }
}

@ComponentV2
export struct CourseSettingsSheet {
  @Require @Param course: Course;
  @Event onClose: () => void = () => {};

  @Local name: string = '';
  @Local date: string = '';
  @Local auto: boolean = true;
  @Local cap: number = 60;
  @Local color: number = 0;
  @Local busy: boolean = false;

  aboutToAppear(): void {
    this.name = this.course.name;
    this.date = this.course.exam_date !== null ? this.course.exam_date : '';
    this.auto = this.course.daily_cap_min === null;
    this.cap = this.course.daily_cap_min !== null ? this.course.daily_cap_min as number : 60;
    this.color = this.course.color;
  }

  capMode(): string {
    return this.auto ? 'auto' : 'fixed';
  }

  setCapMode(v: string): void {
    if (v === 'auto') {
      this.auto = true;
    } else {
      this.auto = false;
      if (this.cap <= 0) this.cap = 60;
    }
  }

  swatches(): number[] {
    return [0, 1, 2, 3, 4, 5, 6, 7];
  }

  async save(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const trimmed = this.name.trim();
      const nextName = trimmed !== '' ? trimmed : this.course.name;
      const cap: number | null = this.auto ? null : this.cap;
      const res = await applyChange(() => updateCourse(this.course.id, {
        'name': nextName,
        'exam_date': this.date !== '' ? this.date : null,
        'daily_cap_min': cap,
        'color': this.color,
      }));
      if (res !== null) this.onClose();
    } finally {
      this.busy = false;
    }
  }

  openFormat(): void {
    this.onClose();
    nav.go(`/c/${this.course.id}/focus#format`);
  }

  askDelete(): void {
    confirmDialog(this.getUIContext(), str.courseDeleteTitle(this.course.name), str.courseDeleteBody, str.actionDelete,
      () => {
        void this.doDelete();
      });
  }

  async doDelete(): Promise<void> {
    try {
      await deleteCourse(this.course.id);
      this.onClose();
      data.invalidate(['courses', 'today', 'schedule']);
      nav.go('/courses');
      ui.toast('已删除');
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  segOptions(): SegOption[] {
    return [new SegOption('auto', str.courseAuto), new SegOption('fixed', '上限')];
  }

  @Builder
  body() {
    Column({ space: 24 }) {
      Field({
        label: str.wizardName,
        value: this.name,
        onInput: (v: string) => {
          this.name = v;
        },
      })
      Column({ space: 8 }) {
        Field({
          label: str.courseExamDate,
          value: this.date,
          placeholder: '2026-06-20',
          onInput: (v: string) => {
            this.date = v.trim();
          },
        })
        Row({ space: 8 }) {
          Chip({
            label: str.courseUnknownDate,
            selected: this.date === '',
            onTap: () => {
              this.date = '';
            },
          })
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 8 }) {
        Text(str.courseDailyCap)
          .fontSize(fsOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
        Row({ space: 12 }) {
          Segmented({
            options: this.segOptions(),
            value: this.capMode(),
            onChange: (v: string) => this.setCapMode(v),
          })
          if (!this.auto) {
            NumStepper({
              value: this.cap,
              min: 15,
              max: 300,
              step: 15,
              format: 'duration',
              onChange: (v: number) => {
                this.cap = v;
              },
            })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column({ space: 8 }) {
        Text(str.courseColor)
          .fontSize(fsOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
        Row({ space: 8 }) {
          ForEach(this.swatches(), (i: number) => {
            Row() {
              Row()
                .width(28)
                .height(28)
                .borderRadius(14)
                .backgroundColor(courseColorRes(i))
            }
            .width(38)
            .height(38)
            .borderRadius(19)
            .border({ width: 2, color: this.color === i ? $r('app.color.text_primary') : Color.Transparent })
            .justifyContent(FlexAlign.Center)
            .accessibilityText(`颜色 ${i + 1}`)
            .onClick(() => {
              this.color = i;
            })
          }, (i: number) => `sw-${i}`)
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Column() {
        ItemRow({
          title: str.focusFormat,
          subtitle: '题型、题量、时长',
          icon: 'mock',
          trailing: 'chevron',
          onTap: () => this.openFormat(),
        })
        ItemRow({
          title: '删除课程',
          icon: 'trash',
          iconTone: 'danger',
          danger: true,
          trailing: 'none',
          onTap: () => this.askDelete(),
        })
      }
      .width('100%')
      .borderRadius(16)
      .backgroundColor($r('app.color.bg_surface'))
      .clip(true)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Stack({ alignContent: isCompactBp(breakpoint.bp) ? Alignment.Bottom : Alignment.Center }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.scrim'))
        .onClick(() => this.onClose())
        .accessibilityText('关闭')
      Column({ space: 16 }) {
        Row() {
          Text(str.courseSettings)
            .fontSize(fsOf('h2'))
            .lineHeight(lhOf('h2'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          IconBtn({ icon: 'close', btnSize: 'sm', label: str.actionClose, onTap: () => this.onClose() })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Scroll() {
          this.body()
        }
        .constraintSize({ maxHeight: '68%' })
        .scrollBar(BarState.Off)
        .align(Alignment.Top)

        Btn({
          label: str.actionSave,
          variant: 'primary',
          btnSize: 'md',
          fill: true,
          loading: this.busy,
          onTap: () => {
            void this.save();
          },
        })
      }
      .width('100%')
      .constraintSize({ maxWidth: 520 })
      .padding({ left: 20, right: 20, top: 18, bottom: 20 })
      .borderRadius(24)
      .backgroundColor($r('app.color.bg_raised'))
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
  }
}
