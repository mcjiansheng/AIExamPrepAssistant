// 内容块：文字、列表、表格、代码、公式、图片（移植自 client/src/ui/Blocks.tsx，api-v1 Block）。
import { Block, Ref } from '../model/Types';
import { nav } from '../store/Stores';
import { fsOf, lhOf, RichText, Txt } from './Kit';
import { iconRes } from './Icons';

@ComponentV2
export struct Blocks {
  @Param blocks: Block[] = [];

  build() {
    Column({ space: 12 }) {
      ForEach(this.blocks, (b: Block, i: number) => {
        if (b.kind === 'text') {
          Column() {
            RichText({ text: b.text ?? '', variant: 'body', tone: 'primary' })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        } else if (b.kind === 'list') {
          Column({ space: 6 }) {
            ForEach((b.items ?? []) as string[], (item: string, j: number) => {
              Row({ space: 6 }) {
                if (b.ordered === true) {
                  Text(`${j + 1}.`)
                    .fontSize(fsOf('body'))
                    .lineHeight(lhOf('body'))
                    .fontColor($r('app.color.text_secondary'))
                    .width(20)
                } else {
                  Text('•')
                    .fontSize(fsOf('body'))
                    .lineHeight(lhOf('body'))
                    .fontColor($r('app.color.text_secondary'))
                    .width(12)
                }
                Column() {
                  RichText({ text: item, variant: 'body', tone: 'primary' })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
            }, (item: string, j: number) => `${i}-${j}-${item}`)
          }
          .width('100%')
          .padding({ left: 8 })
          .alignItems(HorizontalAlign.Start)
        } else if (b.kind === 'table') {
          Column() {
            Row() {
              ForEach((b.header ?? []) as string[], (h: string, j: number) => {
                Text(h)
                  .fontSize(fsOf('bodySm'))
                  .lineHeight(lhOf('bodySm'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_secondary'))
                  .padding({ left: 10, right: 10, top: 8, bottom: 8 })
                  .layoutWeight(1)
              }, (h: string, j: number) => `th-${i}-${j}-${h}`)
            }
            .width('100%')
            .backgroundColor($r('app.color.bg_sunken'))
            ForEach((b.rows ?? []) as string[][], (row: string[], j: number) => {
              Row() {
                ForEach(row, (cell: string, k: number) => {
                  Text(cell)
                    .fontSize(fsOf('bodySm'))
                    .lineHeight(lhOf('bodySm'))
                    .fontColor($r('app.color.text_primary'))
                    .padding({ left: 10, right: 10, top: 8, bottom: 8 })
                    .layoutWeight(1)
                }, (cell: string, k: number) => `td-${i}-${j}-${k}-${cell}`)
              }
              .width('100%')
              .border({ width: { top: 1 }, color: $r('app.color.line') })
            }, (row: string[], j: number) => `tr-${i}-${j}-${row.join('|')}`)
          }
          .width('100%')
          .borderRadius(12)
          .clip(true)
          .border({ width: 1, color: $r('app.color.line_strong') })
        } else if (b.kind === 'code') {
          Text(b.text ?? '')
            .fontSize(13)
            .lineHeight(20)
            .fontColor($r('app.color.text_primary'))
            .fontFamily('monospace')
            .padding({ left: 14, right: 14, top: 12, bottom: 12 })
            .backgroundColor($r('app.color.bg_sunken'))
            .borderRadius(12)
            .width('100%')
            .maxLines(1000)
        } else if (b.kind === 'formula') {
          Row() {
            Text(b.text ?? '')
              .fontSize(14)
              .lineHeight(20)
              .fontColor($r('app.color.text_primary'))
              .fontFamily('monospace')
          }
          .padding({ left: 12, right: 12, top: 6, bottom: 6 })
          .backgroundColor($r('app.color.bg_sunken'))
          .borderRadius(10)
        } else if (b.kind === 'image') {
          Image(b.url ?? '')
            .width('100%')
            .objectFit(ImageFit.Contain)
            .borderRadius(12)
            .accessibilityText(b.alt ?? '')
        }
      }, (b: Block, i: number) => `blk-${i}-${b.kind}-${(b.text ?? '').length}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

/** 出处：资料名 · 页码，点开看原页（H15） */
@ComponentV2
export struct RefChip {
  @Param source: Ref | null = null;
  @Param courseId: string = '';

  shortTitle(): string {
    const r = this.source;
    if (r === null) return '';
    return r.material_title.replace(/\.\w+$/, '');
  }

  pageNo(): number {
    const r = this.source;
    return r === null ? 1 : r.page;
  }

  fullTitle(): string {
    const r = this.source;
    return r === null ? '' : r.material_title;
  }

  open(): void {
    const r = this.source;
    if (r === null) return;
    let to = `/m/${r.material_id}/p/${r.page}`;
    let sep = '?';
    if (this.courseId !== '') {
      to += `?c=${this.courseId}`;
      sep = '&';
    }
    if (r.quote !== null && r.quote !== '') {
      to += `${sep}q=${encodeURIComponent(r.quote)}`;
    }
    nav.go(to);
  }

  build() {
    if (this.source !== null) {
      Row({ space: 6 }) {
        Image(iconRes('file'))
          .width(16)
          .height(16)
          .objectFit(ImageFit.Contain)
          .fillColor($r('app.color.text_secondary'))
        Text(`${this.shortTitle()} · 第 ${this.pageNo()} 页`)
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
      }
      .constraintSize({ maxWidth: '100%' })
      .height(28)
      .padding({ left: 10, right: 10 })
      .borderRadius(999)
      .backgroundColor($r('app.color.bg_sunken'))
      .alignItems(VerticalAlign.Center)
      .accessibilityText(`出处：${this.fullTitle()} 第 ${this.pageNo()} 页`)
      .onClick(() => this.open())
    }
  }
}

@ComponentV2
export struct LabelCaption {
  @Param text: string = '';

  build() {
    Txt({ text: this.text, variant: 'caption', tone: 'tertiary' })
  }
}
