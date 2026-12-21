// 图表（移植自 client/src/ui/Charts.tsx）：用 ArkUI 布局节点实现，颜色随深浅色切换；Web 端的悬停提示在触屏上不做。
import { percent, tokens } from '../common/Format';
import { fsOf, lhOf } from './Kit';

export class ChartPoint {
  x: string = '';
  y: number = 0;
  label: string = '';

  constructor(x: string = '', y: number = 0, label: string = '') {
    this.x = x;
    this.y = y;
    this.label = label;
  }
}

export class ChartBar {
  key: string = '';
  label: string = '';
  value: number = 0;

  constructor(key: string = '', label: string = '', value: number = 0) {
    this.key = key;
    this.label = label;
    this.value = value;
  }
}

export class SegmentPart {
  key: string = '';
  name: string = '';
  value: number = 0;
  color: ResourceColor = '';

  constructor(key: string, name: string, value: number, color: ResourceColor) {
    this.key = key;
    this.name = name;
    this.value = value;
    this.color = color;
  }
}

export class LegendItem {
  name: string = '';
  color: ResourceColor = '';

  constructor(name: string, color: ResourceColor) {
    this.name = name;
    this.color = color;
  }
}

export class ChartRow {
  key: string = '';
  name: string = '';
  value: number = 0;

  constructor(key: string, name: string, value: number) {
    this.key = key;
    this.name = name;
    this.value = value;
  }
}

function niceMax(v: number): number {
  if (v <= 0) return 1;
  const exp = Math.floor(Math.log10(v));
  const base = Math.pow(10, exp);
  const f = v / base;
  if (f <= 1) return base;
  if (f <= 2) return 2 * base;
  if (f <= 5) return 5 * base;
  return 10 * base;
}

// ---------- 折线图（准备度趋势） ----------

@ComponentV2
export struct LineChart {
  @Param points: ChartPoint[] = [];
  /** percent | value */
  @Param format: string = 'percent';
  @Param maxValue: number = 1;
  @Param chartHeight: number = 180;
  @Param color: ResourceColor = $r('app.color.accent');
  @Local w: number = 0;

  private padL: number = 36;
  private padR: number = 12;
  private padT: number = 12;
  private padB: number = 24;

  fmt(v: number): string {
    if (this.format === 'percent') return percent(v);
    return `${Math.round(v)}`;
  }

  plotW(): number {
    return Math.max(1, this.w - this.padL - this.padR);
  }

  plotH(): number {
    return Math.max(1, this.chartHeight - this.padT - this.padB);
  }

  xAt(i: number): number {
    const n = this.points.length;
    if (n <= 1) return this.padL;
    return this.padL + (i / (n - 1)) * this.plotW();
  }

  yAt(v: number): number {
    const ratio = Math.max(0, Math.min(1, v / this.maxValue));
    return this.padT + (1 - ratio) * this.plotH();
  }

  polyPoints(): number[][] {
    const pts: number[][] = [];
    for (let i = 0; i < this.points.length; i += 1) {
      pts.push([this.xAt(i), this.yAt(this.points[i].y)]);
    }
    return pts;
  }

  build() {
    Column({ space: 4 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        // 三条网格线 + 纵轴刻度
        ForEach([0, 0.5, 1], (r: number) => {
          Text(this.fmt(this.maxValue * r))
            .fontSize(11)
            .fontColor($r('app.color.text_tertiary'))
            .width(this.padL - 6)
            .textAlign(TextAlign.End)
            .position({ x: 0, y: this.padT + (1 - r) * this.plotH() - 7 })
        }, (r: number) => `tick-${r}`)
        ForEach([0, 0.5, 1], (r: number) => {
          Row()
            .width(this.plotW())
            .height(1)
            .backgroundColor($r('app.color.line'))
            .position({ x: this.padL, y: this.padT + (1 - r) * this.plotH() })
        }, (r: number) => `grid-${r}`)
        if (this.w > 0 && this.points.length > 1) {
          Polyline({ width: this.plotW(), height: this.plotH() })
            .points(this.polyPoints().map((p: number[]) => [p[0] - this.padL, p[1] - this.padT]))
            .fill(Color.Transparent)
            .stroke(this.color)
            .strokeWidth(2)
            .antiAlias(true)
            .position({ x: this.padL, y: this.padT })
        }
        if (this.w > 0 && this.points.length > 0) {
          Row()
            .width(10)
            .height(10)
            .borderRadius(5)
            .backgroundColor(this.color)
            .border({ width: 2, color: $r('app.color.bg_surface') })
            .position({ x: this.xAt(this.points.length - 1) - 5, y: this.yAt(this.points[this.points.length - 1].y) - 5 })
        }
        // 横轴首尾标签
        if (this.points.length > 0) {
          Text(this.points[0].label)
            .fontSize(11)
            .fontColor($r('app.color.text_tertiary'))
            .position({ x: this.padL, y: this.chartHeight - this.padB + 4 })
        }
        if (this.points.length > 1) {
          Text(this.points[this.points.length - 1].label)
            .fontSize(11)
            .fontColor($r('app.color.text_tertiary'))
            .position({ x: Math.max(this.padL, this.w - this.padR - 40), y: this.chartHeight - this.padB + 4 })
        }
      }
      .width('100%')
      .height(this.chartHeight)
      .onAreaChange((oldV: Area, newV: Area) => {
        this.w = Number(newV.width);
      })
    }
    .width('100%')
  }
}

// ---------- 柱状图（每天 token 用量） ----------

@ComponentV2
export struct Columns {
  @Param data: ChartBar[] = [];
  /** tokens | value */
  @Param format: string = 'tokens';
  @Param chartHeight: number = 160;
  @Param color: ResourceColor = $r('app.color.accent');

  maxOf(): number {
    let m = 0;
    for (let i = 0; i < this.data.length; i += 1) {
      if (this.data[i].value > m) m = this.data[i].value;
    }
    return niceMax(m);
  }

  fmt(v: number): string {
    if (this.format === 'tokens') return tokens(v);
    return `${Math.round(v)}`;
  }

  build() {
    Column({ space: 6 }) {
      Row({ space: 4 }) {
        Text(this.fmt(this.maxOf()))
          .fontSize(11)
          .fontColor($r('app.color.text_tertiary'))
          .width(40)
          .textAlign(TextAlign.End)
        Row({ space: 2 }) {
          ForEach(this.data, (d: ChartBar) => {
            Column() {
              Blank()
              Row()
                .width('60%')
                .height(Math.max(1, Math.round(d.value / this.maxOf() * (this.chartHeight - 22))))
                .backgroundColor(this.color)
                .borderRadius({ topLeft: 4, topRight: 4 })
            }
            .height(this.chartHeight - 22)
            .layoutWeight(1)
            .justifyContent(FlexAlign.End)
            .alignItems(HorizontalAlign.Center)
            .accessibilityText(`${d.label} ${this.fmt(d.value)}`)
          }, (d: ChartBar) => `${d.key}-${d.value}`)
        }
        .layoutWeight(1)
        .alignItems(VerticalAlign.Bottom)
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)
      Row() {
        if (this.data.length > 0) {
          Text(this.data[0].label).fontSize(11).fontColor($r('app.color.text_tertiary'))
          Blank()
          Text(this.data[this.data.length - 1].label).fontSize(11).fontColor($r('app.color.text_tertiary'))
        }
      }
      .width('100%')
      .padding({ left: 44 })
    }
    .width('100%')
  }
}

// ---------- 分段条（各章掌握分布） ----------

@ComponentV2
export struct SegmentBar {
  @Param parts: SegmentPart[] = [];

  total(): number {
    let t = 0;
    for (let i = 0; i < this.parts.length; i += 1) t += this.parts[i].value;
    return t;
  }

  build() {
    Row({ space: 2 }) {
      if (this.total() > 0) {
        ForEach(this.parts, (p: SegmentPart, i: number) => {
          if (p.value > 0) {
            Row()
              .height(8)
              .layoutWeight(p.value)
              .backgroundColor(p.color)
              .borderRadius(4)
          }
        }, (p: SegmentPart, i: number) => `${p.key}-${p.value}-${i}`)
      } else {
        Row().height(8).layoutWeight(1).backgroundColor($r('app.color.bg_sunken')).borderRadius(4)
      }
    }
    .width('100%')
    .height(8)
    .alignItems(VerticalAlign.Center)
  }
}

@ComponentV2
export struct Legend {
  @Param items: LegendItem[] = [];

  build() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.items, (it: LegendItem, i: number) => {
        Row({ space: 5 }) {
          Row().width(10).height(10).borderRadius(3).backgroundColor(it.color)
          Text(it.name).fontSize(fsOf('caption')).lineHeight(lhOf('caption')).fontColor($r('app.color.text_secondary'))
        }
        .margin({ right: 12, bottom: 4 })
        .alignItems(VerticalAlign.Center)
      }, (it: LegendItem, i: number) => `${i}-${it.name}`)
    }
    .width('100%')
  }
}

// ---------- 横向条（学习时间分布） ----------

@ComponentV2
export struct HBars {
  @Param rows: ChartRow[] = [];
  /** minutes | value */
  @Param format: string = 'minutes';

  maxOf(): number {
    let m = 0;
    for (let i = 0; i < this.rows.length; i += 1) {
      if (this.rows[i].value > m) m = this.rows[i].value;
    }
    return Math.max(1, m);
  }

  fmt(v: number): string {
    if (this.format === 'minutes') return `${v} 分钟`;
    if (this.format === 'tokens') return tokens(v);
    return `${Math.round(v)}`;
  }

  build() {
    Column({ space: 10 }) {
      ForEach(this.rows, (r0: ChartRow) => {
        Row({ space: 10 }) {
          Text(r0.name)
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_secondary'))
            .width(56)
            .maxLines(1)
          Stack({ alignContent: Alignment.Start }) {
            Row()
              .width(`${Math.max(0, Math.min(100, r0.value / this.maxOf() * 100))}%`)
              .height(12)
              .backgroundColor($r('app.color.accent'))
              .borderRadius({ topRight: 4, bottomRight: 4 })
          }
          .layoutWeight(1)
          .height(12)
          .backgroundColor($r('app.color.bg_sunken'))
          .borderRadius(4)
          .alignContent(Alignment.Start)
          Text(this.fmt(r0.value))
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_secondary'))
            .maxLines(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }, (r0: ChartRow) => `${r0.key}-${r0.value}`)
    }
    .width('100%')
  }
}

// ---------- 表格 ----------

@ComponentV2
export struct DataTable {
  @Param columns: string[] = [];
  @Param rows: string[][] = [];
  @Param caption: string = '';

  build() {
    Column({ space: 8 }) {
      if (this.caption !== '') {
        Text(this.caption).fontSize(fsOf('caption')).lineHeight(lhOf('caption')).fontColor($r('app.color.text_secondary'))
      }
      Column() {
        Row() {
          ForEach(this.columns, (c: string, i: number) => {
            Text(c)
              .fontSize(fsOf('caption'))
              .lineHeight(lhOf('caption'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_secondary'))
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .layoutWeight(i === 0 ? 2 : 1)
              .textAlign(i === 0 ? TextAlign.Start : TextAlign.Center)
          }, (c: string, i: number) => `h-${i}-${c}`)
        }
        .width('100%')
        .backgroundColor($r('app.color.bg_sunken'))

        ForEach(this.rows, (r: string[], ri: number) => {
          Row() {
            ForEach(r, (cell: string, ci: number) => {
              Text(cell)
                .fontSize(fsOf('caption'))
                .lineHeight(lhOf('caption'))
                .fontColor($r('app.color.text_primary'))
                .padding({ left: 10, right: 10, top: 8, bottom: 8 })
                .layoutWeight(ci === 0 ? 2 : 1)
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .textAlign(ci === 0 ? TextAlign.Start : TextAlign.Center)
            }, (cell: string, ci: number) => `c-${ri}-${ci}`)
          }
          .width('100%')
          .border({ width: { top: 1 }, color: $r('app.color.line') })
        }, (r: string[], ri: number) => `r-${ri}-${r.join('|')}`)
      }
      .width('100%')
      .borderRadius(12)
      .clip(true)
      .border({ width: 1, color: $r('app.color.line_strong') })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
