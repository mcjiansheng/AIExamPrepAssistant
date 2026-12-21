// 课件原页预览与原页浏览器（移植自 client/src/features/materials/PagePreview.tsx、PageBrowser.tsx）。
// 有渲染图时显示原图；演示数据只有文字层，按幻灯片的样子排版，引文高亮（06 第 7、8 节）。
import { page as apiPage, pages as apiPages } from '../../api/Api';
import { KpBrief, Page, PageThumb } from '../../model/Types';
import { data, nav } from '../../store/Stores';
import { str, kpStateText } from '../../common/Strings';
import { IconBtn, Skeleton } from '../../ui/Kit';

function splitQuote(line: string, quote: string): string[] {
  if (quote === '') return [line, '', ''];
  const q = quote.slice(0, 18);
  const i = line.indexOf(q);
  if (i < 0) return [line, '', ''];
  const len = Math.max(q.length, quote.length);
  return [line.slice(0, i), line.slice(i, i + len), line.slice(i + len)];
}

@ComponentV2
export struct PagePreview {
  @Param page: Page | null = null;
  @Param quote: string = '';
  @Param compact: boolean = false;
  @Param to: string = '';
  @Param loading: boolean = false;

  hasPage(): boolean {
    return this.page !== null && !this.loading;
  }

  px(): number {
    return this.compact ? 16 : 28;
  }

  pb(): number {
    return this.compact ? 30 : 40;
  }

  titleLine(): string {
    const p = this.page;
    if (p === null) return '';
    return p.text.split('\n')[0];
  }

  bodyLines(): string[] {
    const p = this.page;
    if (p === null) return [];
    const lines = p.text.split('\n').slice(1);
    return lines.slice(0, this.compact ? 4 : 12);
  }

  before(l: string): string {
    return splitQuote(l, this.quote)[0];
  }

  mark(l: string): string {
    return splitQuote(l, this.quote)[1];
  }

  after(l: string): string {
    return splitQuote(l, this.quote)[2];
  }

  footTitle(): string {
    const p = this.page;
    if (p === null) return '';
    return p.material_title.replace(/\.\w+$/, '');
  }

  pageNo(): string {
    const p = this.page;
    return p === null ? '' : `${p.page}`;
  }

  imageUrl(): string {
    const p = this.page;
    return p !== null && p.image_url !== null ? p.image_url : '';
  }

  hasImage(): boolean {
    return this.imageUrl() !== '';
  }

  accessText(): string {
    const p = this.page;
    if (p === null) return str.kpPages;
    return `${str.kpPages}：${p.material_title} 第 ${p.page} 页`;
  }

  open(): void {
    if (this.to !== '') nav.go(this.to);
  }

  @Builder
  slideBody() {
    Column({ space: this.compact ? 8 : 14 }) {
      if (this.hasImage()) {
        Image(this.imageUrl())
          .width('100%')
          .height('100%')
          .objectFit(ImageFit.Contain)
      } else {
        Text(this.titleLine())
          .fontSize(this.compact ? fsSize('h3') : fsSize('h2'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .border({ width: { left: this.compact ? 3 : 4 }, color: $r('app.color.accent') })
          .padding({ left: this.compact ? 8 : 12 })

        Column({ space: this.compact ? 4 : 8 }) {
          ForEach(this.bodyLines(), (l: string, i: number) => {
            Row({ space: 6 }) {
              Text('•')
                .fontSize(this.compact ? 12 : 14)
                .fontColor($r('app.color.text_secondary'))
              Row() {
                if (this.mark(l) !== '') {
                  Text(this.before(l))
                    .fontSize(this.compact ? 12 : 14)
                    .fontColor($r('app.color.text_secondary'))
                  Text(this.mark(l))
                    .fontSize(this.compact ? 12 : 14)
                    .fontColor($r('app.color.text_primary'))
                    .backgroundColor($r('app.color.mark_emphasis'))
                    .borderRadius(3)
                  Text(this.after(l))
                    .fontSize(this.compact ? 12 : 14)
                    .fontColor($r('app.color.text_secondary'))
                } else {
                  Text(l)
                    .fontSize(this.compact ? 12 : 14)
                    .fontColor($r('app.color.text_secondary'))
                }
              }
              .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
          }, (l: string, i: number) => `pl-${i}-${l}`)
        }
        .width('100%')
        .padding({ left: this.compact ? 6 : 10 })
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .height('100%')
    .padding({ left: this.px(), right: this.px(), top: this.px(), bottom: this.pb() })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  slideFoot() {
    Row() {
      Text(this.footTitle())
        .fontSize(fsSize('caption'))
        .fontColor($r('app.color.text_tertiary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
      Text(this.pageNo())
        .fontSize(fsSize('caption'))
        .fontColor($r('app.color.text_tertiary'))
    }
    .width('100%')
    .padding({ left: 16, right: 16, bottom: 10 })
  }

  build() {
    if (!this.hasPage()) {
      Column({ space: 12 }) {
        Skeleton({ boxHeight: 20, boxWidth: '60%' })
        Skeleton({ boxHeight: 14 })
        Skeleton({ boxHeight: 14, boxWidth: '80%' })
      }
      .width('100%')
      .aspectRatio(4 / 3)
      .padding(this.compact ? 16 : 28)
      .borderRadius(16)
      .backgroundColor($r('app.color.bg_surface'))
      .alignItems(HorizontalAlign.Start)
    } else {
      Stack({ alignContent: Alignment.Bottom }) {
        this.slideBody()
        this.slideFoot()
      }
      .width('100%')
      .aspectRatio(4 / 3)
      .borderRadius(16)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)
      .accessibilityText(this.accessText())
      .clickEffect(this.to !== '' ? { level: ClickEffectLevel.LIGHT, scale: 0.98 } : { level: ClickEffectLevel.LIGHT, scale: 1 })
      .onClick(() => this.open())
    }
  }
}

// 与 Kit 中字号比例一致：display/h1/h2/h3/body/bodySm/caption 的像素值。
function fsSize(v: string): number {
  if (v === 'display') return 34;
  if (v === 'h1') return 28;
  if (v === 'h2') return 22;
  if (v === 'h3') return 17;
  if (v === 'body') return 16;
  if (v === 'bodySm') return 14;
  return 12;
}

@ComponentV2
export struct PageBrowser {
  @Require @Param materialId: string;
  @Require @Param page: number;
  @Event onPage: (n: number) => void = (n: number) => {};
  @Param quote: string = '';
  @Param courseId: string = '';

  @Local thumbs: PageThumb[] = [];
  @Local cur: Page | null = null;
  @Local loading: boolean = true;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['pages', 'page'], () => {
      void this.load(true);
    });
    void this.load(true);
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) {
      data.unsubscribe(this.sub);
      this.sub = -1;
    }
  }

  @Monitor('page')
  onPageChanged(): void {
    void this.load(false);
  }

  async load(withThumbs: boolean): Promise<void> {
    try {
      if (withThumbs) {
        const list = await apiPages(this.materialId);
        this.thumbs = list.pages;
      }
      const p = await apiPage(this.materialId, this.page);
      this.cur = p;
    } catch (e) {
      this.cur = null;
    } finally {
      this.loading = false;
    }
  }

  total(): number {
    if (this.thumbs.length > 0) return this.thumbs.length;
    return this.cur !== null ? this.cur.total : 0;
  }

  curKps(): KpBrief[] {
    return this.cur !== null ? this.cur.kps : [];
  }

  hasCur(): boolean {
    return this.cur !== null;
  }

  pageText(): string {
    const total = this.total();
    return `第 ${this.page} / ${total > 0 ? total : '…'} 页`;
  }

  canPrev(): boolean {
    return this.page > 1;
  }

  canNext(): boolean {
    const total = this.total();
    return total > 0 && this.page < total;
  }

  go(n: number): void {
    this.onPage(n);
  }

  kpRoute(k: KpBrief): string {
    const cid = this.courseId !== '' ? this.courseId : k.course_id;
    return `/c/${cid}/kp/${k.id}`;
  }

  build() {
    Column({ space: 12 }) {
      Scroll() {
        Row({ space: 8 }) {
          ForEach(this.thumbs, (p: PageThumb) => {
            Text(`${p.page}`)
              .fontSize(fsSize('caption'))
              .fontColor(p.page === this.page ? $r('app.color.on_accent') : $r('app.color.text_secondary'))
              .textAlign(TextAlign.Center)
              .constraintSize({ minWidth: 44 })
              .height(44)
              .padding({ left: 10, right: 10 })
              .borderRadius(12)
              .backgroundColor(p.page === this.page ? $r('app.color.accent') : $r('app.color.bg_surface'))
              .border({ width: p.page === this.page ? 0 : 1, color: $r('app.color.line') })
              .onClick(() => this.go(p.page))
          }, (p: PageThumb) => `th-${p.page}`)
        }
        .padding({ left: 2, right: 2, bottom: 4 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')
      .align(Alignment.Start)

      if (this.loading && this.cur === null) {
        Skeleton({ boxHeight: 320, radius: 16 })
      } else {
        PagePreview({ page: this.cur, quote: this.quote })
      }

      Row() {
        IconBtn({
          icon: 'chevronLeft',
          label: '上一页',
          disabled: !this.canPrev(),
          onTap: () => this.go(this.page - 1),
        })
        Text(this.pageText())
          .fontSize(fsSize('caption'))
          .fontColor($r('app.color.text_secondary'))
        IconBtn({
          icon: 'chevronRight',
          label: '下一页',
          disabled: !this.canNext(),
          onTap: () => this.go(this.page + 1),
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(VerticalAlign.Center)

      if (this.hasCur() && this.curKps().length > 0) {
        Column({ space: 8 }) {
          Text('本页的知识点')
            .fontSize(fsSize('caption'))
            .fontColor($r('app.color.text_tertiary'))
            .width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.curKps(), (k: KpBrief) => {
              Text(`${k.title} · ${kpStateText(k.state)}`)
                .fontSize(fsSize('bodySm'))
                .fontColor($r('app.color.text_primary'))
                .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                .borderRadius(999)
                .backgroundColor($r('app.color.bg_surface'))
                .border({ width: 1, color: $r('app.color.line') })
                .margin({ right: 8, bottom: 8 })
                .onClick(() => nav.go(this.kpRoute(k)))
            }, (k: KpBrief) => `pk-${k.id}`)
          }
          .width('100%')
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
