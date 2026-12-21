// 基础控件（移植自 client/src/ui/controls.module.css、feedback.module.css 与 ui/Text.tsx、Button.tsx、Chip.tsx、Inputs.tsx、Feedback.tsx）。
// 全部用 @ComponentV2 + @Param/@Event；样式数值取自 design tokens，颜色/字号一律走资源以跟随深浅色。
import { breakpoint } from '../store/Stores';
import { courseColor, toneBg, toneColor } from '../common/Theme';
import { iconRes } from './Icons';
import { tokens } from '../common/Format';

// ---------- 排版 ----------

export function fsOf(v: string): Resource {
  if (v === 'display') return $r('app.float.fs_display');
  if (v === 'h1') return $r('app.float.fs_h1');
  if (v === 'h2') return $r('app.float.fs_h2');
  if (v === 'h3') return $r('app.float.fs_h3');
  if (v === 'bodySm') return $r('app.float.fs_body_sm');
  if (v === 'caption') return $r('app.float.fs_caption');
  if (v === 'label') return $r('app.float.fs_label');
  return $r('app.float.fs_body');
}

export function lhOf(v: string): Resource {
  if (v === 'display') return $r('app.float.lh_display');
  if (v === 'h1') return $r('app.float.lh_h1');
  if (v === 'h2') return $r('app.float.lh_h2');
  if (v === 'h3') return $r('app.float.lh_h3');
  if (v === 'bodySm') return $r('app.float.lh_body_sm');
  if (v === 'caption') return $r('app.float.lh_caption');
  if (v === 'label') return $r('app.float.lh_label');
  return $r('app.float.lh_body');
}

export function fsPx(v: string): number {
  if (v === 'display') return 40;
  if (v === 'h1') return 24;
  if (v === 'h2') return 20;
  if (v === 'h3') return 16;
  if (v === 'bodySm') return 14;
  if (v === 'caption') return 12;
  if (v === 'label') return 10;
  return 16;
}

/** 页面左右留白：手机 16、中屏 24、宽屏 32 */
export function gutter(): number {
  const bp = breakpoint.bp;
  if (bp === 'lg' || bp === 'xl') return 32;
  if (bp === 'md') return 24;
  return 16;
}

export function isCompact(): boolean {
  const bp = breakpoint.bp;
  return bp === 'xs' || bp === 'sm';
}

function alignOf(a: string): TextAlign {
  if (a === 'center') return TextAlign.Center;
  if (a === 'end') return TextAlign.End;
  return TextAlign.Start;
}

@ComponentV2
export struct Txt {
  @Param text: string = '';
  @Param variant: string = 'body';
  @Param tone: string = 'primary';
  @Param weight: number = 400;
  /** 0 表示不限行数 */
  @Param lines: number = 0;
  @Param ellipsis: boolean = false;
  @Param txtAlign: string = 'start';
  @Param strike: boolean = false;

  build() {
    Text(this.text)
      .fontSize(fsOf(this.variant))
      .lineHeight(lhOf(this.variant))
      .fontColor(toneColor(this.tone))
      .fontWeight(this.weight)
      .textAlign(alignOf(this.txtAlign))
      .maxLines(this.lines > 0 ? this.lines : 1000)
      .textOverflow({ overflow: this.ellipsis ? TextOverflow.Ellipsis : TextOverflow.Clip })
      .decoration({ type: this.strike ? TextDecorationType.LineThrough : TextDecorationType.None })
  }
}

class RichSeg {
  text: string = '';
  bold: boolean = false;
}

/** 把 `**粗体**` 切成若干段（对应 Web 端 RichTxt） */
export function richSegments(text: string): RichSeg[] {
  const out: RichSeg[] = [];
  const parts = text.split('**');
  for (let i = 0; i < parts.length; i += 1) {
    if (parts[i] === '') continue;
    const seg = new RichSeg();
    seg.text = parts[i];
    seg.bold = i % 2 === 1;
    out.push(seg);
  }
  return out;
}

@ComponentV2
export struct RichTxt {
  @Param text: string = '';
  @Param variant: string = 'body';
  @Param tone: string = 'primary';
  @Param weight: number = 400;

  build() {
    Text() {
      ForEach(richSegments(this.text), (seg: RichSeg, i: number) => {
        Span(seg.text).fontWeight(seg.bold ? 700 : this.weight)
      }, (seg: RichSeg, i: number) => `${i}-${seg.text}`)
    }
    .fontSize(fsOf(this.variant))
    .lineHeight(lhOf(this.variant))
    .fontColor(toneColor(this.tone))
  }
}

// ---------- 图标 ----------

@ComponentV2
export struct Icon {
  @Param name: string = 'info';
  @Param dim: number = 20;
  @Param tone: string = 'primary';

  build() {
    Image(iconRes(this.name))
      .width(this.dim)
      .height(this.dim)
      .objectFit(ImageFit.Contain)
      .fillColor(toneColor(this.tone))
      .flexShrink(0)
  }
}

// ---------- 按钮 ----------

@ComponentV2
export struct Btn {
  @Param label: string = '';
  /** primary | secondary | neutral | text | danger | dangerSolid */
  @Param variant: string = 'primary';
  /** sm | md | lg */
  @Param btnSize: string = 'md';
  @Param icon: string = '';
  @Param loading: boolean = false;
  @Param disabled: boolean = false;
  @Param fill: boolean = false;
  @Event onTap: () => void = () => {};

  fgColor(): ResourceColor {
    if (this.variant === 'primary' || this.variant === 'dangerSolid') return $r('app.color.on_accent');
    if (this.variant === 'secondary' || this.variant === 'text') return $r('app.color.accent');
    if (this.variant === 'danger') return $r('app.color.danger');
    return $r('app.color.text_primary');
  }

  bgColor(): ResourceColor {
    if (this.variant === 'primary') return $r('app.color.accent');
    if (this.variant === 'secondary') return $r('app.color.accent_soft');
    if (this.variant === 'neutral') return $r('app.color.bg_sunken');
    if (this.variant === 'danger') return $r('app.color.danger_soft');
    if (this.variant === 'dangerSolid') return $r('app.color.danger');
    return Color.Transparent;
  }

  heightOf(): number {
    if (this.btnSize === 'sm') return 32;
    if (this.btnSize === 'lg') return 48;
    return 40;
  }

  hPad(): number {
    if (this.variant === 'text') return 8;
    if (this.btnSize === 'sm') return 12;
    if (this.btnSize === 'lg') return 24;
    return 20;
  }

  iconSize(): number {
    return this.btnSize === 'sm' ? 16 : (this.btnSize === 'lg' ? 20 : 18);
  }

  build() {
    Row({ space: 6 }) {
      if (this.loading) {
        LoadingProgress()
          .width(this.iconSize())
          .height(this.iconSize())
          .color(this.fgColor())
      } else if (this.icon !== '') {
        Image(iconRes(this.icon))
          .width(this.iconSize())
          .height(this.iconSize())
          .objectFit(ImageFit.Contain)
          .fillColor(this.fgColor())
      }
      if (this.label !== '') {
        Text(this.label)
          .fontSize(fsOf(this.btnSize === 'sm' ? 'bodySm' : 'body'))
          .fontWeight(FontWeight.Medium)
          .fontColor(this.fgColor())
          .maxLines(1)
      }
    }
    .height(this.heightOf())
    .padding({ left: this.hPad(), right: this.hPad() })
    .backgroundColor(this.bgColor())
    .borderRadius(999)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .constraintSize({ minWidth: this.fill ? '100%' : 0 })
    .opacity(this.disabled || this.loading ? 0.38 : 1)
    .enabled(!this.disabled && !this.loading)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.96 })
    .onClick(() => {
      if (!this.disabled && !this.loading) this.onTap();
    })
  }
}

@ComponentV2
export struct IconBtn {
  @Param icon: string = 'more';
  /** sm | md */
  @Param btnSize: string = 'md';
  /** none | sunken | accent | surface */
  @Param bg: string = 'none';
  @Param tone: string = 'primary';
  @Param iconSize: number = 0;
  @Param badge: boolean = false;
  @Param disabled: boolean = false;
  /** 读屏文字 */
  @Param label: string = '';
  @Event onTap: () => void = () => {};

  boxSize(): number {
    return this.btnSize === 'sm' ? 32 : 40;
  }

  bgColor(): ResourceColor {
    if (this.bg === 'sunken') return $r('app.color.bg_sunken');
    if (this.bg === 'accent') return $r('app.color.accent');
    if (this.bg === 'surface') return $r('app.color.bg_surface');
    return Color.Transparent;
  }

  glyphSize(): number {
    if (this.iconSize > 0) return this.iconSize;
    return this.btnSize === 'sm' ? 18 : 20;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      Image(iconRes(this.icon))
        .width(this.glyphSize())
        .height(this.glyphSize())
        .objectFit(ImageFit.Contain)
        .fillColor(this.bg === 'accent' ? $r('app.color.on_accent') : toneColor(this.tone))
      if (this.badge) {
        Row()
          .width(8)
          .height(8)
          .borderRadius(4)
          .backgroundColor($r('app.color.danger'))
          .position({ x: '62%', y: '14%' })
      }
    }
    .width(this.boxSize())
    .height(this.boxSize())
    .backgroundColor(this.bgColor())
    .borderRadius(999)
    .opacity(this.disabled ? 0.38 : 1)
    .enabled(!this.disabled)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.92 })
    .accessibilityText(this.label)
    .onClick(() => {
      if (!this.disabled) this.onTap();
    })
  }
}

// ---------- 标签、小件 ----------

@ComponentV2
export struct Tag {
  @Param text: string = '';
  /** neutral | accent | danger | warning | success | strong */
  @Param tone: string = 'neutral';

  fg(): ResourceColor {
    if (this.tone === 'accent') return $r('app.color.accent');
    if (this.tone === 'danger') return $r('app.color.danger');
    if (this.tone === 'warning') return $r('app.color.warning');
    if (this.tone === 'success') return $r('app.color.success');
    if (this.tone === 'strong') return $r('app.color.text_primary');
    return $r('app.color.text_secondary');
  }

  bg(): ResourceColor {
    if (this.tone === 'strong') return $r('app.color.bg_surface');
    return toneBg(this.tone);
  }

  build() {
    Text(this.text)
      .fontSize(fsOf('caption'))
      .lineHeight(lhOf('caption'))
      .fontWeight(FontWeight.Medium)
      .fontColor(this.fg())
      .padding({ left: 6, right: 6 })
      .height(20)
      .backgroundColor(this.bg())
      .borderRadius(6)
      .maxLines(1)
  }
}

@ComponentV2
export struct CheckMark {
  @Param on: boolean = false;

  build() {
    Row() {
      if (this.on) {
        Icon({ name: 'check', dim: 20, tone: 'accent' })
      }
    }
    .width(20)
    .height(20)
  }
}

@ComponentV2
export struct Avatar {
  @Param name: string = '';
  @Param dim: number = 36;

  build() {
    Text(this.name === '' ? '?' : this.name.slice(0, 1))
      .width(this.dim)
      .height(this.dim)
      .textAlign(TextAlign.Center)
      .fontSize(Math.round(this.dim * 0.42))
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.accent'))
      .backgroundColor($r('app.color.accent_soft'))
      .borderRadius(this.dim / 2)
  }
}

@ComponentV2
export struct Dot {
  @Param color: string = '#3A6FF7';
  @Param dim: number = 10;

  build() {
    Row()
      .width(this.dim)
      .height(this.dim)
      .borderRadius(this.dim / 2)
      .backgroundColor(this.color)
  }
}

@ComponentV2
export struct CourseDot {
  @Param color: number = 0;
  @Param dim: number = 10;

  build() {
    Row()
      .width(this.dim)
      .height(this.dim)
      .borderRadius(this.dim / 2)
      .backgroundColor(courseColor(this.color))
  }
}

export function courseColorRes(color: number): ResourceColor {
  if (color === 0) return $r('app.color.course_0');
  if (color === 1) return $r('app.color.course_1');
  if (color === 2) return $r('app.color.course_2');
  if (color === 3) return $r('app.color.course_3');
  if (color === 4) return $r('app.color.course_4');
  if (color === 5) return $r('app.color.course_5');
  if (color === 6) return $r('app.color.course_6');
  if (color === 7) return $r('app.color.course_7');
  return courseColor(color);
}

// ---------- 反馈 ----------

@ComponentV2
export struct Spinner {
  @Param dim: number = 18;
  @Param tone: string = 'accent';

  build() {
    LoadingProgress()
      .width(this.dim)
      .height(this.dim)
      .color(toneColor(this.tone))
  }
}

@ComponentV2
export struct ProgressBar {
  /** 0..1 */
  @Param ratio: number = 0;
  @Param barHeight: number = 4;

  build() {
    Stack({ alignContent: Alignment.Start }) {
      Row()
        .width('100%')
        .height(this.barHeight)
        .borderRadius(this.barHeight / 2)
        .backgroundColor($r('app.color.bg_sunken'))
      Row()
        .width(`${Math.max(0, Math.min(1, this.ratio)) * 100}%`)
        .height(this.barHeight)
        .borderRadius(this.barHeight / 2)
        .backgroundColor($r('app.color.accent'))
    }
    .width('100%')
    .height(this.barHeight)
  }
}

@ComponentV2
export struct Ring {
  /** 0..100 */
  @Param value: number = 0;
  @Param dim: number = 64;
  @Param stroke: number = 4;
  /** accent | success | mastered */
  @Param tone: string = 'accent';

  ringColor(): ResourceColor {
    if (this.tone === 'success') return $r('app.color.success');
    if (this.tone === 'mastered') return $r('app.color.mastery_mastered');
    return $r('app.color.accent');
  }

  build() {
    Progress({ value: Math.max(0, Math.min(100, this.value)), total: 100, type: ProgressType.Ring })
      .width(this.dim)
      .height(this.dim)
      .style({ strokeWidth: this.stroke })
      .color(this.ringColor())
      .backgroundColor($r('app.color.bg_sunken'))
  }
}

@ComponentV2
export struct Chip {
  @Param label: string = '';
  @Param selected: boolean = false;
  @Param icon: string = '';
  @Event onTap: () => void = () => {};

  build() {
    Row({ space: 6 }) {
      if (this.icon !== '') {
        Image(iconRes(this.icon))
          .width(16)
          .height(16)
          .objectFit(ImageFit.Contain)
          .fillColor(this.selected ? $r('app.color.on_accent') : $r('app.color.text_primary'))
      }
      Text(this.label)
        .fontSize(fsOf('bodySm'))
        .fontWeight(this.selected ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.selected ? $r('app.color.on_accent') : $r('app.color.text_primary'))
        .maxLines(1)
    }
    .height(32)
    .padding({ left: 12, right: 12 })
    .backgroundColor(this.selected ? $r('app.color.accent') : $r('app.color.bg_sunken'))
    .borderRadius(999)
    .alignItems(VerticalAlign.Center)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.95 })
    .onClick(() => this.onTap())
  }
}

@ComponentV2
export struct NumStepper {
  @Param value: number = 0;
  @Param min: number = 0;
  @Param max: number = 1000;
  @Param step: number = 1;
  /// normal | duration | tokens
  @Param format: string = 'normal';
  @Event onChange: (v: number) => void = (v: number) => {};

  text(): string {
    if (this.format === 'tokens') return tokens(this.value);
    if (this.format === 'duration') {
      if (this.value < 60) return `${this.value} 分钟`;
      const h = Math.floor(this.value / 60);
      const m = this.value % 60;
      return m > 0 ? `${h} 小时 ${m} 分` : `${h} 小时`;
    }
    return `${this.value}`;
  }

  build() {
    Row({ space: 4 }) {
      Row() {
        Row()
          .width(12)
          .height(2)
          .borderRadius(1)
          .backgroundColor($r('app.color.text_primary'))
      }
      .width(32)
      .height(32)
      .borderRadius(16)
      .backgroundColor($r('app.color.bg_surface'))
      .opacity(this.value <= this.min ? 0.38 : 1)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        if (this.value > this.min) this.onChange(Math.max(this.min, this.value - this.step));
      })
      Text(this.text())
        .fontSize(fsOf('bodySm'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .textAlign(TextAlign.Center)
        .constraintSize({ minWidth: 64 })
      Row() {
        Icon({ name: 'plus', dim: 16, tone: 'primary' })
      }
      .width(32)
      .height(32)
      .borderRadius(16)
      .backgroundColor($r('app.color.bg_surface'))
      .opacity(this.value >= this.max ? 0.38 : 1)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        if (this.value < this.max) this.onChange(Math.min(this.max, this.value + this.step));
      })
    }
    .height(36)
    .padding({ left: 4, right: 4 })
    .backgroundColor($r('app.color.bg_sunken'))
    .borderRadius(999)
    .alignItems(VerticalAlign.Center)
  }
}

@ComponentV2
export struct Notice {
  @Param text: string = '';
  /** info | warn | danger */
  @Param tone: string = 'info';
  @Param icon: string = '';

  iconName(): string {
    if (this.icon !== '') return this.icon;
    if (this.tone === 'danger') return 'warning';
    if (this.tone === 'warn') return 'warning';
    return 'info';
  }

  fg(): ResourceColor {
    if (this.tone === 'danger') return $r('app.color.danger');
    if (this.tone === 'warn') return $r('app.color.warning');
    return $r('app.color.accent');
  }

  bg(): ResourceColor {
    if (this.tone === 'danger') return $r('app.color.danger_soft');
    if (this.tone === 'warn') return $r('app.color.warning_soft');
    return $r('app.color.accent_soft');
  }

  build() {
    Row({ space: 8 }) {
      Image(iconRes(this.iconName()))
        .width(16)
        .height(16)
        .objectFit(ImageFit.Contain)
        .fillColor(this.fg())
        .flexShrink(0)
      Text(this.text)
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor(this.fg())
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding({ top: 10, bottom: 10, left: 14, right: 14 })
    .borderRadius(12)
    .backgroundColor(this.bg())
  }
}

@ComponentV2
export struct Skeleton {
  @Param boxHeight: number = 56;
  @Param boxWidth: string = '100%';
  @Param radius: number = 20;

  build() {
    Row()
      .width(this.boxWidth)
      .height(this.boxHeight)
      .borderRadius(this.radius)
      .backgroundColor($r('app.color.bg_sunken'))
  }
}

@ComponentV2
export struct LoadingView {
  @Param text: string = '';

  build() {
    Column({ space: 12 }) {
      LoadingProgress().width(28).height(28).color($r('app.color.accent'))
      if (this.text !== '') {
        Text(this.text).fontSize(fsOf('bodySm')).fontColor($r('app.color.text_secondary'))
      }
    }
    .width('100%')
    .padding({ top: 48, bottom: 48 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}

@ComponentV2
export struct EmptyState {
  @Param icon: string = 'info';
  @Param title: string = '';
  @Param body: string = '';
  @Param action: string = '';
  @Event onAction: () => void = () => {};

  build() {
    Column({ space: 16 }) {
      Row() {
        Image(iconRes(this.icon))
          .width(28)
          .height(28)
          .objectFit(ImageFit.Contain)
          .fillColor($r('app.color.text_secondary'))
      }
      .width(56)
      .height(56)
      .borderRadius(28)
      .backgroundColor($r('app.color.bg_sunken'))
      .justifyContent(FlexAlign.Center)
      if (this.title !== '') {
        Text(this.title).fontSize(fsOf('h3')).fontWeight(FontWeight.Medium).fontColor($r('app.color.text_primary')).textAlign(TextAlign.Center)
      }
      if (this.body !== '') {
        Text(this.body).fontSize(fsOf('bodySm')).lineHeight(lhOf('bodySm')).fontColor($r('app.color.text_secondary')).textAlign(TextAlign.Center)
      }
      if (this.action !== '') {
        Btn({ label: this.action, variant: 'secondary', onTap: () => this.onAction() })
      }
    }
    .width('100%')
    .padding({ top: 48, bottom: 48, left: 24, right: 24 })
    .alignItems(HorizontalAlign.Center)
  }
}

@ComponentV2
export struct ErrorView {
  @Param message: string = '操作没有完成，请重试';
  @Event onRetry: () => void = () => {};

  build() {
    EmptyState({
      icon: 'warning', title: '出了点问题', body: this.message, action: '重试',
      onAction: () => this.onRetry(),
    })
  }
}

// ---------- 页头、分组标题 ----------

@ComponentV2
export struct PageHead {
  @Param title: string = '';
  @Param sub: string = '';
  @Param showBack: boolean = false;
  @Param actionLabel: string = '';
  @Param actionIcon: string = '';
  @Event onAction: () => void = () => {};
  @Event onBack: () => void = () => {};

  build() {
    Row({ space: 8 }) {
      if (this.showBack) {
        IconBtn({ icon: 'back', btnSize: 'md', label: '返回', onTap: () => this.onBack() })
      }
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(fsOf('h1'))
          .lineHeight(lhOf('h1'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.sub !== '') {
          Text(this.sub).fontSize(fsOf('caption')).lineHeight(lhOf('caption')).fontColor($r('app.color.text_secondary')).maxLines(2)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      if (this.actionLabel !== '') {
        Btn({ label: this.actionLabel, variant: 'secondary', btnSize: 'sm', icon: this.actionIcon, onTap: () => this.onAction() })
      } else if (this.actionIcon !== '') {
        IconBtn({ icon: this.actionIcon, btnSize: 'md', label: this.actionLabel, onTap: () => this.onAction() })
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ top: 8, bottom: 8 })
  }
}

@ComponentV2
export struct SectionHead {
  @Param title: string = '';
  @Param action: string = '';
  @Event onAction: () => void = () => {};

  build() {
    Row({ space: 12 }) {
      Text(this.title)
        .fontSize(fsOf('h3'))
        .lineHeight(lhOf('h3'))
        .fontWeight(600)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      if (this.action !== '') {
        Btn({ label: this.action, variant: 'text', btnSize: 'sm', onTap: () => this.onAction() })
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 32 })
    .alignItems(VerticalAlign.Center)
  }
}

// ---------- 输入 ----------

@ComponentV2
export struct Field {
  @Param label: string = '';
  @Param value: string = '';
  @Param placeholder: string = '';
  /** text | number | phone | code | password */
  @Param inputType: string = 'text';
  @Param error: string = '';
  @Param note: string = '';
  @Param disabled: boolean = false;
  @Param maxLength: number = 0;
  @Event onInput: (v: string) => void = (v: string) => {};
  @Event onSubmit: () => void = () => {};

  typeOf(): InputType {
    if (this.inputType === 'number') return InputType.Number;
    if (this.inputType === 'phone') return InputType.PhoneNumber;
    if (this.inputType === 'code') return InputType.Number;
    if (this.inputType === 'password') return InputType.Password;
    return InputType.Normal;
  }

  build() {
    Column({ space: 6 }) {
      if (this.label !== '') {
        Text(this.label).fontSize(fsOf('bodySm')).fontColor($r('app.color.text_secondary'))
      }
      TextInput({ text: this.value, placeholder: this.placeholder })
        .type(this.typeOf())
        .height(48)
        .fontSize(fsOf('body'))
        .fontColor($r('app.color.text_primary'))
        .placeholderColor($r('app.color.text_tertiary'))
        .placeholderFont({ size: 16 })
        .backgroundColor($r('app.color.bg_sunken'))
        .borderRadius(12)
        .padding({ left: 14, right: 14 })
        .enabled(!this.disabled)
        .maxLength(this.maxLength > 0 ? this.maxLength : 100000)
        .border({
          width: this.error !== '' ? 2 : 0,
          color: this.error !== '' ? $r('app.color.danger') : Color.Transparent,
        })
        .onChange((v: string) => this.onInput(v))
        .onSubmit(() => this.onSubmit())
      if (this.error !== '') {
        Text(this.error).fontSize(fsOf('caption')).fontColor($r('app.color.danger'))
      } else if (this.note !== '') {
        Text(this.note).fontSize(fsOf('caption')).fontColor($r('app.color.text_tertiary'))
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

export class SegOption {
  value: string = '';
  label: string = '';

  constructor(value: string, label: string) {
    this.value = value;
    this.label = label;
  }
}

/** 分段选择（单选，对应 Web 端 Segmented） */
@ComponentV2
export struct Segmented {
  @Param options: SegOption[] = [];
  @Param value: string = '';
  @Event onChange: (v: string) => void = (v: string) => {};

  build() {
    Row({ space: 2 }) {
      ForEach(this.options, (o: SegOption) => {
        Text(o.label)
          .fontSize(fsOf('bodySm'))
          .fontWeight(o.value === this.value ? FontWeight.Medium : FontWeight.Normal)
          .fontColor(o.value === this.value ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
          .textAlign(TextAlign.Center)
          .maxLines(1)
          .height(32)
          .layoutWeight(1)
          .backgroundColor(o.value === this.value ? $r('app.color.bg_surface') : Color.Transparent)
          .borderRadius(8)
          .onClick(() => {
            if (o.value !== this.value) this.onChange(o.value);
          })
      }, (o: SegOption) => `${o.value}-${o.value === this.value ? '1' : '0'}`)
    }
    .width('100%')
    .padding(2)
    .backgroundColor($r('app.color.bg_sunken'))
    .borderRadius(10)
    .alignItems(VerticalAlign.Center)
  }
}

@ComponentV2
export struct AreaField {
  @Param label: string = '';
  @Param value: string = '';
  @Param placeholder: string = '';
  @Param minHeight: number = 96;
  @Param maxLength: number = 0;
  @Event onInput: (v: string) => void = (v: string) => {};

  build() {
    Column({ space: 6 }) {
      if (this.label !== '') {
        Text(this.label).fontSize(fsOf('bodySm')).fontColor($r('app.color.text_secondary'))
      }
      TextArea({ text: this.value, placeholder: this.placeholder })
        .constraintSize({ minHeight: this.minHeight })
        .fontSize(fsOf('body'))
        .fontColor($r('app.color.text_primary'))
        .placeholderColor($r('app.color.text_tertiary'))
        .placeholderFont({ size: 16 })
        .backgroundColor($r('app.color.bg_sunken'))
        .borderRadius(12)
        .padding(12)
        .maxLength(this.maxLength > 0 ? this.maxLength : 20000)
        .onChange((v: string) => this.onInput(v))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
