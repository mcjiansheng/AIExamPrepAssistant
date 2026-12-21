// 学情：来得及吗（06 第 14 节）。手机上只显示结论 + 地图 + 薄弱列表；大屏加趋势、各章分布和用时。
import { courseHome as apiCourseHome, insight as apiInsight } from '../api/Api';
import { CourseHome, Insight, InsightChapter, KpBrief } from '../model/Types';
import { breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { duration, shortDate } from '../common/Format';
import { kpStateText, str, taskKindText } from '../common/Strings';
import { ChartPoint, ChartRow, DataTable, HBars, Legend, LegendItem, LineChart, SegmentBar, SegmentPart } from '../ui/Charts';
import { KnowledgeMap } from '../ui/KnowledgeMap';
import { Btn, ErrorView, fsOf, gutter, lhOf, PageHead, SectionHead, Skeleton } from '../ui/Kit';
import { ItemRow } from '../ui/List';

@ComponentV2
export struct InsightPage {
  @Local d: Insight | null = null;
  @Local home: CourseHome | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local table: boolean = false;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['insight', 'course'], () => {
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
      this.d = await apiInsight(this.cid());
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
    ctx.route = `/c/${this.cid()}/insight`;
    ctx.course_id = this.cid();
    ctx.chips = [new ContextChip('course_id', `${h.course.name} · 学情`)];
    ui.setContext(ctx);
  }

  subText(): string {
    return this.home !== null ? this.home.course.name : '';
  }

  chapters(): InsightChapter[] {
    const d = this.d;
    return d !== null ? d.chapters : [];
  }

  weak(): KpBrief[] {
    const d = this.d;
    return d !== null ? d.weak : [];
  }

  points(): ChartPoint[] {
    const d = this.d;
    if (d === null) return [];
    const out: ChartPoint[] = [];
    for (const p of d.readiness) {
      out.push(new ChartPoint(p.date, p.ratio, shortDate(p.date)));
    }
    return out;
  }

  legendItems(): LegendItem[] {
    const out: LegendItem[] = [];
    out.push(new LegendItem(kpStateText('mastered'), $r('app.color.mastery_mastered')));
    out.push(new LegendItem(kpStateText('shaky'), $r('app.color.mastery_shaky')));
    out.push(new LegendItem(kpStateText('learned'), $r('app.color.mastery_new')));
    out.push(new LegendItem(kpStateText('new'), $r('app.color.bg_sunken')));
    return out;
  }

  partsOf(c: InsightChapter): SegmentPart[] {
    const out: SegmentPart[] = [];
    out.push(new SegmentPart('mastered', kpStateText('mastered'), c.mastered, $r('app.color.mastery_mastered')));
    out.push(new SegmentPart('shaky', kpStateText('shaky'), c.shaky, $r('app.color.mastery_shaky')));
    out.push(new SegmentPart('learned', kpStateText('learned'), c.learned, $r('app.color.mastery_new')));
    out.push(new SegmentPart('new', kpStateText('new'), c.new, $r('app.color.bg_sunken')));
    return out;
  }

  columns(): string[] {
    return ['章节', kpStateText('mastered'), kpStateText('shaky'), kpStateText('learned'), kpStateText('new')];
  }

  rows(): string[][] {
    const out: string[][] = [];
    for (const c of this.chapters()) {
      out.push([c.title, `${c.mastered}`, `${c.shaky}`, `${c.learned}`, `${c.new}`]);
    }
    return out;
  }

  totalOf(c: InsightChapter): number {
    return c.mastered + c.shaky + c.learned + c.new;
  }

  timeRows(): ChartRow[] {
    const d = this.d;
    if (d === null) return [];
    const out: ChartRow[] = [];
    out.push(new ChartRow('learn', taskKindText('learn'), d.minutes.learn));
    out.push(new ChartRow('practice', taskKindText('practice'), d.minutes.practice));
    out.push(new ChartRow('review', taskKindText('review'), d.minutes.review));
    out.push(new ChartRow('mock', taskKindText('mock'), d.minutes.mock));
    return out;
  }

  totalMinutes(): string {
    return this.d !== null ? duration(this.d.minutes.total) : '';
  }

  verdictText(): string {
    return this.d !== null ? this.d.verdict : '';
  }

  @Builder
  verdictBlock() {
    Text(this.verdictText())
      .fontSize(fsOf('h2'))
      .lineHeight(lhOf('h2'))
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.text_primary'))
      .width('100%')
  }

  @Builder
  mapCard() {
    if (this.home !== null) {
      Column() {
        KnowledgeMap({ chapters: this.home.map.chapters, courseId: this.cid() })
      }
      .width('100%')
      .padding(16)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
    }
  }

  @Builder
  weakBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: str.insightWeak })
      Column() {
        if (this.weak().length === 0) {
          ItemRow({ title: '没有不稳的知识点', icon: 'checkCircle', iconTone: 'success', trailing: 'none' })
        } else {
          ForEach(this.weak(), (k: KpBrief, i: number) => {
            ItemRow({
              title: k.title,
              subtitle: k.chapter_title,
              icon: 'mistakes',
              iconTone: 'warning',
              divider: i > 0,
              onTap: () => nav.go(`/c/${this.cid()}/kp/${k.id}`),
            })
          }, (k: KpBrief) => `iw-${k.id}-${data.version}`)
        }
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  trendBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: str.insightTrend })
      Column() {
        LineChart({ points: this.points(), format: 'percent', chartHeight: 180 })
      }
      .width('100%')
      .padding(16)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  chaptersBlock() {
    Column({ space: 12 }) {
      Row() {
        Column() {
          SectionHead({ title: str.insightChapters })
        }
        .layoutWeight(1)
        Row() {
          Btn({
            label: this.table ? '图表' : '表格',
            variant: 'text',
            btnSize: 'sm',
            icon: this.table ? 'grid' : 'list',
            onTap: () => {
              this.table = !this.table;
            },
          })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Column({ space: 12 }) {
        if (this.table) {
          DataTable({ columns: this.columns(), rows: this.rows(), caption: str.insightChapters })
        } else {
          Legend({ items: this.legendItems() })
          Column({ space: 16 }) {
            ForEach(this.chapters(), (c: InsightChapter) => {
              Column({ space: 8 }) {
                Row() {
                  Text(c.title)
                    .fontSize(fsOf('bodySm'))
                    .fontColor($r('app.color.text_primary'))
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                    .layoutWeight(1)
                  Text(`掌握 ${c.mastered}/${this.totalOf(c)}`)
                    .fontSize(fsOf('caption'))
                    .fontColor($r('app.color.text_tertiary'))
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)

                SegmentBar({ parts: this.partsOf(c) })
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
            }, (c: InsightChapter) => `ic-${c.id}-${c.mastered}-${c.shaky}-${c.learned}-${c.new}`)
          }
          .width('100%')
        }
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
  timeBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: str.insightTime })
      Column({ space: 12 }) {
        Text(this.totalMinutes())
          .fontSize(fsOf('h3'))
          .lineHeight(lhOf('h3'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
        HBars({ rows: this.timeRows(), format: 'minutes' })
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
        Skeleton({ boxHeight: 64 })
        Skeleton({ boxHeight: 200, radius: 20 })
      }
      .width('100%')
    } else if (this.compact()) {
      Column({ space: 20 }) {
        this.verdictBlock()
        this.mapCard()
        this.weakBlock()
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    } else {
      Column({ space: 20 }) {
        this.verdictBlock()
        Row({ space: 24 }) {
          Column({ space: 24 }) {
            this.trendBlock()
            this.chaptersBlock()
          }
          .layoutWeight(3)
          .alignItems(HorizontalAlign.Start)
          Column({ space: 24 }) {
            this.weakBlock()
            this.timeBlock()
          }
          .layoutWeight(2)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.insightTitle,
            sub: this.subText(),
            showBack: true,
            onBack: () => nav.go(`/c/${this.cid()}`),
          })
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
