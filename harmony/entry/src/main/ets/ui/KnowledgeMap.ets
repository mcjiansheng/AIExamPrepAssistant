// 知识点地图（移植自 client/src/ui/KnowledgeMap.tsx、map.module.css，07 第 6 节）：全产品的视觉主线。
// 格子边长 14/16/18（大号 22），间距 4，圆角 25%；外观：未学空心、学过中心点、不稳下半填充、掌握实心、老师强调描边、不考虚线淡显。
import { curves, LengthMetrics } from '@kit.ArkUI';
import { MapCell, MapChapter } from '../model/Types';
import { breakpoint, isCompactBp, nav } from '../store/Stores';
import { fsOf, lhOf } from './Kit';

function cellStroke(state: string): ResourceColor {
  if (state === 'shaky') return $r('app.color.mastery_shaky');
  if (state === 'mastered') return $r('app.color.mastery_mastered');
  return $r('app.color.mastery_new');
}

export function cellLabel(kp: MapCell): string {
  const parts: string[] = [kp.title];
  if (kp.state === 'learned') parts.push('学过');
  else if (kp.state === 'shaky') parts.push('不稳');
  else if (kp.state === 'mastered') parts.push('掌握');
  else parts.push('未学');
  if (kp.level === 'emphasized' || kp.level === 'conflict') parts.push('老师强调');
  if (kp.level === 'excluded') parts.push('不考');
  return parts.join('，');
}

@ComponentV2
export struct KpCell {
  @Param state: string = 'new';
  @Param level: string = 'none';
  @Param current: boolean = false;
  @Param changed: boolean = false;
  @Param size: number = 14;
  @Param labelText: string = '';
  @Event onTap: () => void = () => {};
  @Local scale: number = 1;

  outlineColor(): ResourceColor {
    if (this.current) return $r('app.color.accent');
    return $r('app.color.mark_emphasis');
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.current || this.level === 'emphasized' || this.level === 'conflict') {
        Row()
          .width(this.size + 6)
          .height(this.size + 6)
          .borderRadius(this.size * 0.25 + 2)
          .border({ width: 2, color: this.outlineColor() })
      }
      Stack({ alignContent: Alignment.Center }) {
        if (this.level === 'excluded') {
          Row().width(1).height(1)
        } else if (this.state === 'mastered') {
          Row().width('100%').height('100%').backgroundColor($r('app.color.mastery_mastered'))
        } else if (this.state === 'shaky') {
          Stack({ alignContent: Alignment.Bottom }) {
            Row()
              .width('100%')
              .height('50%')
              .backgroundColor($r('app.color.mastery_shaky'))
          }
          .width('100%')
          .height('100%')
        } else if (this.state === 'learned') {
          Row()
            .width(this.size * 0.3)
            .height(this.size * 0.3)
            .borderRadius(this.size * 0.15)
            .backgroundColor($r('app.color.mastery_new'))
        }
      }
      .width(this.size)
      .height(this.size)
      .borderRadius(this.size * 0.25)
      .clip(true)
      .border({
        width: 1.5,
        color: cellStroke(this.state),
        style: this.level === 'excluded' ? BorderStyle.Dashed : BorderStyle.Solid,
      })
    }
    .opacity(this.level === 'excluded' ? 0.35 : 1)
    .scale({ x: this.scale, y: this.scale })
    .accessibilityText(this.labelText !== '' ? this.labelText : '知识点')
    .onAppear(() => {
      if (this.changed) {
        this.getUIContext().animateTo({ duration: 280, curve: curves.springMotion(0.3, 0.55) }, () => {
          this.scale = 1.25;
        });
        setTimeout(() => {
          this.getUIContext().animateTo({ duration: 320, curve: curves.springMotion(0.3, 0.55) }, () => {
            this.scale = 1;
          });
        }, 300);
      }
    })
    .onClick(() => this.onTap())
  }
}

@ComponentV2
export struct MapSkeleton {
  @Param count: number = 24;
  @Param cell: number = 14;

  indices(): number[] {
    const out: number[] = [];
    for (let i = 0; i < this.count; i += 1) out.push(i);
    return out;
  }

  build() {
    Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(4), cross: LengthMetrics.vp(4) } }) {
      ForEach(this.indices(), (i: number) => {
        Row()
          .width(this.cell)
          .height(this.cell)
          .borderRadius(this.cell * 0.25)
          .backgroundColor($r('app.color.bg_sunken'))
      }, (i: number) => `sk-${i}-${this.cell}`)
    }
    .width('100%')
  }
}

@ComponentV2
export struct KnowledgeMap {
  @Param chapters: MapChapter[] = [];
  @Param courseId: string = '';
  @Param current: string = '';
  @Param changed: string[] = [];
  @Param organizing: boolean = false;
  /** 只显示格子，不显示章节标题 */
  @Param bare: boolean = false;
  @Param big: boolean = false;
  @Param columns: number = 1;

  cellSize(): number {
    if (this.big) return 22;
    const bp = breakpoint.bp;
    if (bp === 'md') return 16;
    if (bp === 'lg' || bp === 'xl') return 18;
    return 14;
  }

  cols(): number {
    if (isCompactBp(breakpoint.bp) || this.columns < 2) return 1;
    return 2;
  }

  isChanged(id: string): boolean {
    for (let i = 0; i < this.changed.length; i += 1) {
      if (this.changed[i] === id) return true;
    }
    return false;
  }

  chapterKey(ch: MapChapter): string {
    let marks = '';
    for (let i = 0; i < ch.kps.length; i += 1) {
      const kp = ch.kps[i];
      marks += `${kp.state[0]}${kp.level[0]}`;
    }
    return `${ch.id}-${ch.title}-${ch.mastered}-${ch.total}-${this.cellSize()}-${marks}`;
  }

  kpKey(kp: MapCell): string {
    return `${kp.id}-${kp.state}-${kp.level}-${kp.id === this.current ? 'c' : ''}-${this.isChanged(kp.id) ? 'p' : ''}-${this.cellSize()}`;
  }

  build() {
    Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Start }) {
      ForEach(this.chapters, (ch: MapChapter) => {
        Column({ space: 8 }) {
          if (!this.bare) {
            Row({ space: 8 }) {
              Text(ch.title)
                .fontSize(fsOf('bodySm'))
                .lineHeight(lhOf('bodySm'))
                .fontColor($r('app.color.text_secondary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
              Text(`${ch.mastered}/${ch.total}`)
                .fontSize(fsOf('caption'))
                .lineHeight(lhOf('caption'))
                .fontColor($r('app.color.text_tertiary'))
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
          Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(4), cross: LengthMetrics.vp(4) } }) {
            ForEach(ch.kps, (kp: MapCell) => {
              KpCell({
                state: kp.state,
                level: kp.level,
                current: kp.id === this.current,
                changed: this.isChanged(kp.id),
                size: this.cellSize(),
                labelText: cellLabel(kp),
                onTap: () => {
                  nav.go(`/c/${this.courseId}/kp/${kp.id}`);
                },
              })
            }, (kp: MapCell) => this.kpKey(kp))
          }
          .width('100%')
        }
        .width(this.cols() === 2 ? '47%' : '100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: 20 })
      }, (ch: MapChapter) => this.chapterKey(ch))
      if (this.organizing) {
        Column() {
          MapSkeleton({ count: 24, cell: this.cellSize() })
        }
        .width(this.cols() === 2 ? '47%' : '100%')
        .alignItems(HorizontalAlign.Start)
        .margin({ bottom: 20 })
      }
    }
    .width('100%')
  }
}

@ComponentV2
export struct MapLegend {
  build() {
    Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center }) {
      Row({ space: 6 }) {
        KpCell({ state: 'new', level: 'none', size: 12 })
        Text('未学').fontSize(fsOf('caption')).fontColor($r('app.color.text_secondary'))
      }
      .margin({ right: 14, bottom: 6 })
      .alignItems(VerticalAlign.Center)
      Row({ space: 6 }) {
        KpCell({ state: 'learned', level: 'none', size: 12 })
        Text('学过').fontSize(fsOf('caption')).fontColor($r('app.color.text_secondary'))
      }
      .margin({ right: 14, bottom: 6 })
      .alignItems(VerticalAlign.Center)
      Row({ space: 6 }) {
        KpCell({ state: 'shaky', level: 'none', size: 12 })
        Text('不稳').fontSize(fsOf('caption')).fontColor($r('app.color.text_secondary'))
      }
      .margin({ right: 14, bottom: 6 })
      .alignItems(VerticalAlign.Center)
      Row({ space: 6 }) {
        KpCell({ state: 'mastered', level: 'none', size: 12 })
        Text('掌握').fontSize(fsOf('caption')).fontColor($r('app.color.text_secondary'))
      }
      .margin({ right: 14, bottom: 6 })
      .alignItems(VerticalAlign.Center)
      Row({ space: 6 }) {
        KpCell({ state: 'new', level: 'emphasized', size: 12 })
        Text('老师强调').fontSize(fsOf('caption')).fontColor($r('app.color.text_secondary'))
      }
      .margin({ right: 14, bottom: 6 })
      .alignItems(VerticalAlign.Center)
      Row({ space: 6 }) {
        KpCell({ state: 'new', level: 'excluded', size: 12 })
        Text('不考').fontSize(fsOf('caption')).fontColor($r('app.color.text_secondary'))
      }
      .margin({ right: 14, bottom: 6 })
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }
}

// ---------- 缩略图（课程卡、页头用） ----------

class MiniCellData {
  id: string = '';
  state: string = '';
  level: string = '';
  current: boolean = false;

  constructor(id: string, state: string, level: string, current: boolean) {
    this.id = id;
    this.state = state;
    this.level = level;
    this.current = current;
  }
}

@ComponentV2
export struct MiniMap {
  @Param chapters: MapChapter[] = [];
  @Param cell: number = 7;
  @Param gap: number = 2;
  @Param perRow: number = 24;
  @Param current: string = '';
  @Param label: string = '知识点地图缩略';

  private flat(): MiniCellData[] {
    const out: MiniCellData[] = [];
    for (let i = 0; i < this.chapters.length; i += 1) {
      const kps = this.chapters[i].kps;
      for (let j = 0; j < kps.length; j += 1) {
        const kp = kps[j];
        out.push(new MiniCellData(kp.id, kp.state, kp.level, kp.id === this.current));
      }
    }
    return out;
  }

  boxWidth(): number {
    const n = this.flat().length;
    if (n === 0) return this.cell;
    const cols = Math.min(n, this.perRow);
    return Math.max(this.cell, cols * (this.cell + this.gap) - this.gap);
  }

  build() {
    Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(this.gap), cross: LengthMetrics.vp(this.gap) } }) {
      ForEach(this.flat(), (c: MiniCellData, i: number) => {
        Stack({ alignContent: Alignment.Center }) {
          if (c.state === 'mastered' && c.level !== 'excluded') {
            Row().width('100%').height('100%').backgroundColor($r('app.color.mastery_mastered'))
          } else if (c.state === 'shaky' && c.level !== 'excluded') {
            Stack({ alignContent: Alignment.Bottom }) {
              Row().width('100%').height('50%').backgroundColor($r('app.color.mastery_shaky'))
            }
            .width('100%')
            .height('100%')
          } else if (c.state === 'learned' && c.level !== 'excluded') {
            Row()
              .width(this.cell * 0.3)
              .height(this.cell * 0.3)
              .borderRadius(this.cell * 0.15)
              .backgroundColor($r('app.color.mastery_new'))
          }
        }
        .width(this.cell)
        .height(this.cell)
        .borderRadius(this.cell * 0.25)
        .clip(true)
        .opacity(c.level === 'excluded' ? 0.35 : 1)
        .backgroundColor(Color.Transparent)
        .border({ width: c.current ? 1.5 : 1, color: c.current ? $r('app.color.accent') : cellStroke(c.state) })
      }, (c: MiniCellData, i: number) => `${i}-${c.id}-${c.state}-${c.level}-${c.current ? 'c' : ''}`)
    }
    .width(this.boxWidth())
    .accessibilityText(this.label)
  }
}
