// 课程主页：一眼看出还剩多少、下一步做什么。地图是主体；下一步、薄弱处、入口在侧边或下方。
import { courseHome as apiCourseHome } from '../api/Api';
import { CourseHome, KpBrief, MapChapter, Task } from '../model/Types';
import { breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { str } from '../common/Strings';
import { CourseSettingsSheet, examLine, OrganizingNotice, readinessText } from '../features/course/CourseParts';
import { startSession, startTask, confirmMock } from '../features/Start';
import { MockSheet } from '../features/today/TodayParts';
import { Btn, EmptyState, ErrorView, fsOf, gutter, Icon, IconBtn, lhOf, Ring, SectionHead, Skeleton } from '../ui/Kit';
import { KnowledgeMap, MapLegend, MapSkeleton } from '../ui/KnowledgeMap';
import { ItemRow } from '../ui/List';
import { TaskCard } from '../ui/TaskCard';

class EntryDef {
  to: string = '';
  icon: string = '';
  label: string = '';
  value: string = '';

  constructor(to: string, icon: string, label: string, value: string) {
    this.to = to;
    this.icon = icon;
    this.label = label;
    this.value = value;
  }
}

@ComponentV2
export struct CourseHomePage {
  @Local home: CourseHome | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local settingsOpen: boolean = false;
  @Local mockTask: Task | null = null;
  private sub = -1;

  aboutToAppear(): void {
    this.settingsOpen = nav.param.settings === true;
    this.sub = data.subscribe(['courseHome', 'course'], () => {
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

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      this.home = await apiCourseHome(this.cid());
      this.applyContext();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  applyContext(): void {
    const h = this.home;
    if (h === null) return;
    const ctx = new PageContext();
    ctx.route = `/c/${this.cid()}`;
    ctx.course_id = this.cid();
    ctx.chips = [new ContextChip('course_id', h.course.name)];
    ui.setContext(ctx);
  }

  chapterCount(): number {
    const h = this.home;
    return h !== null ? h.map.chapters.length : 0;
  }

  mapChapters(): MapChapter[] {
    const h = this.home;
    return h !== null ? h.map.chapters : [];
  }

  nextTasks(): Task[] {
    const h = this.home;
    return h !== null ? h.next : [];
  }

  weak(): KpBrief[] {
    const h = this.home;
    return h !== null ? h.weak : [];
  }

  ratio(): number {
    const h = this.home;
    if (h === null || h.course.readiness.total <= 0) return 0;
    return h.course.readiness.mastered / h.course.readiness.total;
  }

  percentNum(): number {
    return Math.round(this.ratio() * 100);
  }

  hl(): boolean {
    return ui.highlightKey(['map', 'course']) > 0;
  }

  organizing(): boolean {
    const h = this.home;
    return h !== null && h.course.organizing.state === 'working';
  }

  headerSub(): string {
    const h = this.home;
    if (h === null) return '';
    const c = h.course;
    let s = examLine(c);
    if (c.days_left !== null && c.days_left >= 0) s += ` · 还有 ${c.days_left} 天`;
    return s;
  }

  masteredLine(): string {
    const h = this.home;
    if (h === null) return '';
    return `已掌握 ${h.course.readiness.mastered} / ${h.course.readiness.total} 个重点 · 共 ${h.course.counts.kps} 个知识点`;
  }

  entries(): EntryDef[] {
    const h = this.home;
    const cid = this.cid();
    const counts = h !== null ? h.course.counts : null;
    const materials = counts !== null ? `${counts.materials} 份` : '';
    const fragments = counts !== null && counts.fragments > 0 ? `${counts.fragments} 句` : '还没有';
    const practice = counts !== null && counts.mistakes > 0 ? `错题 ${counts.mistakes} 道` : '快练、模拟卷';
    return [
      new EntryDef(`/c/${cid}/materials`, 'file', str.courseMaterials, materials),
      new EntryDef(`/c/${cid}/focus`, 'flag', str.courseFocus, fragments),
      new EntryDef(`/c/${cid}/practice`, 'practice', str.coursePractice, practice),
      new EntryDef(`/c/${cid}/insight`, 'trend', str.courseInsight, '趋势与薄弱'),
    ];
  }

  openMock(t: Task): void {
    this.mockTask = t;
  }

  async quick(): Promise<void> {
    const cid = this.cid();
    const s = await startSession({ kind: 'quick', course_id: cid, count: 5 });
    if (s !== null) data.invalidate(['today']);
  }

  cols(): number {
    return breakpoint.bp === 'lg' || breakpoint.bp === 'xl' ? 2 : 1;
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  @Builder
  summaryBlock() {
    if (this.home !== null) {
      Row({ space: 16 }) {
        Stack({ alignContent: Alignment.Center }) {
          Ring({ value: this.ratio() * 100, dim: 80, stroke: 7, tone: 'mastered' })
          Text(`${this.percentNum()}%`)
            .fontSize(fsOf('h3'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
        }
        .accessibilityText(`${str.courseReadiness} ${this.percentNum()}%`)

        Column({ space: 4 }) {
          Text(str.courseReadiness)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
          Text(readinessText(this.home.course))
            .fontSize(fsOf('h3'))
            .lineHeight(lhOf('h3'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
          Text(this.masteredLine())
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_tertiary'))
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .padding(16)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .alignItems(VerticalAlign.Center)
    }
  }

  @Builder
  mapBlock() {
    Column({ space: 16 }) {
      if (this.home !== null) {
        OrganizingNotice({ course: this.home.course })
        if (this.chapterCount() === 0 && this.home.course.organizing.state === 'idle') {
          EmptyState({
            icon: 'file',
            title: str.courseAddMaterialFirst,
            action: str.actionAddMaterial,
            onAction: () => nav.go(`/c/${this.cid()}/materials`),
          })
        } else if (this.chapterCount() === 0) {
          MapSkeleton({ count: 40 })
        } else {
          Column() {
            KnowledgeMap({
              chapters: this.mapChapters(),
              courseId: this.cid(),
              organizing: this.organizing(),
              columns: this.cols(),
            })
          }
          .width('100%')
          .borderRadius(20)
          .border({ width: this.hl() ? 2 : 0, color: $r('app.color.accent') })
        }
        if (this.chapterCount() > 0) {
          MapLegend()
        }
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  nextBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: str.courseNext })
      if (this.nextTasks().length > 0 && this.home !== null) {
        Column({ space: 8 }) {
          ForEach(this.nextTasks(), (t: Task) => {
            TaskCard({
              task: t,
              courseName: this.home !== null ? this.home.course.name : '',
              color: this.home !== null ? this.home.course.color : 0,
              highlight: this.hl(),
              onStart: () => startTask(t, (task: Task) => this.openMock(task)),
            })
          }, (t: Task) => `nt-${t.id}-${data.version}`)
        }
        .width('100%')
      } else if (this.chapterCount() > 0) {
        Row({ space: 12 }) {
          Text('今天这门课没有安排')
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
            .layoutWeight(1)
          Btn({
            label: str.actionStartQuick,
            variant: 'primary',
            btnSize: 'sm',
            icon: 'quick',
            onTap: () => {
              void this.quick();
            },
          })
        }
        .width('100%')
        .padding({ left: 16, right: 12, top: 10, bottom: 10 })
        .borderRadius(16)
        .backgroundColor($r('app.color.bg_surface'))
        .alignItems(VerticalAlign.Center)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  weakBlock() {
    if (this.weak().length > 0) {
      Column() {
        Row() {
          Text(str.courseWeak)
            .fontSize(fsOf('h3'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 6 })

        ForEach(this.weak(), (k: KpBrief, i: number) => {
          ItemRow({
            title: k.title,
            subtitle: k.chapter_title,
            icon: 'mistakes',
            iconTone: 'warning',
            divider: i > 0,
            onTap: () => nav.go(`/c/${this.cid()}/kp/${k.id}`),
          })
        }, (k: KpBrief) => `wk-${k.id}-${data.version}`)
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .clip(true)
    }
  }

  @Builder
  entryCard(e: EntryDef) {
    Column({ space: 6 }) {
      Icon({ name: e.icon, dim: 20, tone: 'accent' })
      Text(e.label)
        .fontSize(fsOf('bodySm'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
      Text(e.value)
        .fontSize(fsOf('caption'))
        .fontColor($r('app.color.text_tertiary'))
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_surface'))
    .alignItems(HorizontalAlign.Start)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .accessibilityText(`${e.label}，${e.value}`)
    .onClick(() => nav.go(e.to))
  }

  @Builder
  entriesBlock() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.entries(), (e: EntryDef) => {
        Column() {
          this.entryCard(e)
        }
        .width('50%')
        .padding({ right: 6, bottom: 12 })
      }, (e: EntryDef) => `en-${e.to}`)
    }
    .width('100%')
  }

  @Builder
  header() {
    Row({ space: 8 }) {
      IconBtn({ icon: 'back', label: str.actionBack, onTap: () => nav.go('/courses') })
      Column({ space: 2 }) {
        Text(this.home !== null ? this.home.course.name : ' ')
          .fontSize(fsOf('h1'))
          .lineHeight(lhOf('h1'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.home !== null) {
          Text(this.headerSub())
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.home !== null) {
        IconBtn({
          icon: 'settings',
          label: str.courseSettings,
          onTap: () => {
            this.settingsOpen = true;
          },
        })
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  body() {
    if (this.error !== '' && this.home === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.home === null) {
      Column({ space: 16 }) {
        Skeleton({ boxHeight: 96, radius: 20 })
        MapSkeleton({ count: 40 })
      }
      .width('100%')
    } else if (this.compact()) {
      Column({ space: 24 }) {
        this.summaryBlock()
        this.mapBlock()
        this.nextBlock()
        this.weakBlock()
        this.entriesBlock()
        Row().height(8)
      }
      .width('100%')
    } else {
      Row({ space: 24 }) {
        Column({ space: 24 }) {
          this.summaryBlock()
          this.mapBlock()
        }
        .layoutWeight(2)
        .alignItems(HorizontalAlign.Start)
        Column({ space: 24 }) {
          this.nextBlock()
          this.weakBlock()
          this.entriesBlock()
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
  }

  build() {
    Stack() {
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

      if (this.settingsOpen && this.home !== null) {
        CourseSettingsSheet({
          course: this.home.course,
          onClose: () => {
            this.settingsOpen = false;
          },
        })
      }
      if (this.mockTask !== null) {
        MockSheet({
          task: this.mockTask as Task,
          onConfirm: () => {
            const t = this.mockTask;
            this.mockTask = null;
            if (t !== null) confirmMock(t);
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
