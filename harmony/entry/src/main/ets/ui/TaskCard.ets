// 任务卡：课程色条、类型图标、名称、时长、完成勾（移植自 client/src/ui/TaskCard.tsx，07 第 5 节）。
import { Countdown, Task } from '../model/Types';
import { duration } from '../common/Format';
import { nav, appearance } from '../store/Stores';
import { courseColor } from '../common/Theme';
import { courseColorRes, CourseDot, fsOf, Icon, IconBtn, lhOf, Tag } from './Kit';
import { iconRes } from './Icons';

/** 任务卡右上角更多菜单的一项 */
export class TaskMenuItem {
  key: string = '';
  label: string = '';
  icon: string = '';

  constructor(key: string, label: string, icon: string = '') {
    this.key = key;
    this.label = label;
    this.icon = icon;
  }
}

export function taskKindIcon(kind: string): string {
  if (kind === 'learn') return 'learn';
  if (kind === 'practice') return 'quick';
  if (kind === 'review') return 'review';
  if (kind === 'mock') return 'mock';
  if (kind === 'mistakes') return 'mistakes';
  return 'learn';
}

@ComponentV2
export struct TaskCard {
  @Require @Param task: Task;
  @Param courseName: string = '';
  @Param color: number = 0;
  @Param menu: TaskMenuItem[] = [];
  /** 是否显示完成勾（已完成列表里不显示） */
  @Param doneEnabled: boolean = true;
  @Param highlight: boolean = false;
  @Param labelMore: string = '更多';
  @Param labelDone: string = '完成';
  @Param labelDoneState: string = '已完成';
  @Param labelStart: string = '开始';
  @Event onStart: () => void = () => {};
  @Event onDone: () => void = () => {};
  @Event onMenu: (key: string) => void = (key: string) => {};
  @Local checked: boolean = false;
  @Local leaving: boolean = false;
  private timers: number[] = [];

  aboutToDisappear(): void {
    for (let i = 0; i < this.timers.length; i += 1) {
      clearTimeout(this.timers[i]);
    }
    this.timers = [];
  }

  isDone(): boolean {
    return this.task.status !== 'todo';
  }

  metaText(): string {
    const parts: string[] = [];
    if (this.courseName !== '') parts.push(this.courseName);
    parts.push(duration(this.task.minutes));
    if (this.task.progress !== null && this.task.progress.total > 1) {
      parts.push(`${this.task.progress.done}/${this.task.progress.total}`);
    }
    return parts.join(' · ');
  }

  menuItems(): MenuElement[] {
    const out: MenuElement[] = [];
    for (let i = 0; i < this.menu.length; i += 1) {
      const m = this.menu[i];
      const item: MenuElement = {
        value: m.label,
        action: () => {
          this.onMenu(m.key);
        },
      };
      if (m.icon !== '') item.icon = iconRes(m.icon);
      out.push(item);
    }
    return out;
  }

  check(): void {
    if (!this.doneEnabled || this.checked || this.isDone()) return;
    this.checked = true;
    if (appearance.reduced) {
      this.onDone();
      return;
    }
    this.timers.push(setTimeout(() => {
      this.leaving = true;
    }, 220));
    this.timers.push(setTimeout(() => {
      this.onDone();
    }, 480));
  }

  cardBg(): ResourceColor {
    if (this.checked) return $r('app.color.accent');
    if (this.highlight && !this.isDone()) return $r('app.color.accent_soft');
    return $r('app.color.bg_surface');
  }

  build() {
    Row({ space: 4 }) {
      Row({ space: 12 }) {
        // 类型图标
        Row() {
          Image(iconRes(taskKindIcon(this.task.kind)))
            .width(20)
            .height(20)
            .objectFit(ImageFit.Contain)
            .fillColor(courseColor(this.color))
        }
        .width(36)
        .height(36)
        .borderRadius(10)
        .backgroundColor(this.isDone() ? $r('app.color.bg_sunken') : courseColorRes(this.color))
        .opacity(this.isDone() ? 0.6 : 0.14)
        .justifyContent(FlexAlign.Center)

        Column({ space: 2 }) {
          Text(this.task.title)
            .fontSize(fsOf('h3'))
            .lineHeight(lhOf('h3'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .decoration({
              type: this.isDone() ? TextDecorationType.LineThrough : TextDecorationType.None,
              color: $r('app.color.text_tertiary'),
            })
          Row({ space: 6 }) {
            Text(this.metaText())
              .fontSize(fsOf('caption'))
              .lineHeight(lhOf('caption'))
              .fontColor($r('app.color.text_secondary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .flexShrink(1)
            if (this.task.moved_from !== null) {
              Tag({ text: '顺延', tone: 'warning' })
            }
            if (this.task.pinned && this.task.moved_from === null) {
              Image(iconRes('pin'))
                .width(16)
                .height(16)
                .objectFit(ImageFit.Contain)
                .fillColor($r('app.color.text_tertiary'))
                .accessibilityText('已固定')
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .layoutWeight(1)
      .alignItems(VerticalAlign.Center)
      .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.985 })
      .accessibilityText(`${this.labelStart}：${this.task.title}，${this.courseName}，${duration(this.task.minutes)}`)
      .onClick(() => this.onStart())

      if (this.menu.length > 0) {
        Row() {
          IconBtn({ icon: 'more', btnSize: 'md', label: this.labelMore })
        }
        .hitTestBehavior(HitTestMode.Block)
        .bindMenu(this.menuItems())
      }

      if (this.doneEnabled && !this.isDone()) {
        Stack({ alignContent: Alignment.Center }) {
          if (this.checked) {
            Row() {
              Image(iconRes('check'))
                .width(16)
                .height(16)
                .objectFit(ImageFit.Contain)
                .fillColor($r('app.color.on_accent'))
            }
            .width(26)
            .height(26)
            .borderRadius(13)
            .backgroundColor($r('app.color.accent'))
            .justifyContent(FlexAlign.Center)
          } else {
            Row()
              .width(26)
              .height(26)
              .borderRadius(13)
              .border({ width: 1.5, color: $r('app.color.line_strong') })
          }
        }
        .width(44)
        .height(44)
        .accessibilityText(`${this.labelDone}：${this.task.title}`)
        .onClick(() => this.check())
      } else if (this.isDone()) {
        Stack({ alignContent: Alignment.Center }) {
          Image(iconRes('checkCircle'))
            .width(24)
            .height(24)
            .objectFit(ImageFit.Contain)
            .fillColor($r('app.color.success'))
        }
        .width(44)
        .height(44)
        .accessibilityText(this.labelDoneState)
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 68 })
    .padding({ left: 16, right: 6, top: 10, bottom: 10 })
    .backgroundColor(this.cardBg())
    .borderRadius(16)
    .border({ width: { left: 4 }, color: courseColorRes(this.color) })
    .alignItems(VerticalAlign.Center)
    .opacity(this.leaving ? 0 : (this.isDone() ? 0.6 : 1))
  }
}

@ComponentV2
export struct CountdownPill {
  @Require @Param countdown: Countdown;
  @Param to: string = '';

  label(): string {
    return `${this.countdown.name}，还有 ${this.countdown.days_left} 天考试`;
  }

  build() {
    Row({ space: 8 }) {
      if (this.countdown.urgent) {
        Row().width(8).height(8).borderRadius(4).backgroundColor('#D9FFFFFF')
      } else {
        CourseDot({ color: this.countdown.color, dim: 8 })
      }
      Text(this.countdown.name)
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor(this.countdown.urgent ? '#FFFFFF' : $r('app.color.text_primary'))
        .maxLines(1)
      Text(this.countdown.days_left === 0 ? '今天' : `${this.countdown.days_left}天`)
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontWeight(FontWeight.Medium)
        .fontColor(this.countdown.urgent ? '#FFFFFF' : $r('app.color.text_primary'))
        .maxLines(1)
    }
    .height(36)
    .padding({ left: 12, right: 14 })
    .borderRadius(999)
    .backgroundColor(this.countdown.urgent ? courseColorRes(this.countdown.color) : $r('app.color.bg_surface'))
    .alignItems(VerticalAlign.Center)
    .flexShrink(0)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.97 })
    .accessibilityText(this.label())
    .onClick(() => {
      if (this.to !== '') nav.go(this.to);
    })
  }
}
