// 列表行、分组标题（移植自 client/src/ui/Surfaces.tsx 的 ListItem / Group）。需要自定义右侧控件（菜单、按钮等）的行在页面里手写。
import { iconRes } from './Icons';
import { fsOf, lhOf, Tag } from './Kit';

@ComponentV2
export struct ListItem {
  @Param title: string = '';
  @Param subtitle: string = '';
  @Param icon: string = '';
  /** accent | neutral | danger | warning | success */
  @Param iconTone: string = 'accent';
  @Param value: string = '';
  /** auto | none | chevron | check | switch | badge */
  @Param trailing: string = 'auto';
  @Param checked: boolean = false;
  @Param danger: boolean = false;
  /** 有 onTap 时是否真的可点（不可点的纯展示行传 false） */
  @Param clickable: boolean = true;
  /** 顶部画分隔线（分组里第二行起传 true） */
  @Param divider: boolean = false;
  @Param valueStrong: boolean = false;
  @Event onTap: () => void = () => {};
  @Event onSwitch: (v: boolean) => void = (v: boolean) => {};

  iconBg(): ResourceColor {
    if (this.iconTone === 'neutral') return $r('app.color.bg_sunken');
    if (this.iconTone === 'danger') return $r('app.color.danger_soft');
    if (this.iconTone === 'warning') return $r('app.color.warning_soft');
    if (this.iconTone === 'success') return $r('app.color.success_soft');
    return $r('app.color.accent_soft');
  }

  iconFg(): ResourceColor {
    if (this.iconTone === 'neutral') return $r('app.color.text_secondary');
    if (this.iconTone === 'danger') return $r('app.color.danger');
    if (this.iconTone === 'warning') return $r('app.color.warning');
    if (this.iconTone === 'success') return $r('app.color.success');
    return $r('app.color.accent');
  }

  showChevron(): boolean {
    if (this.trailing === 'chevron') return true;
    return this.trailing === 'auto' && this.clickable;
  }

  build() {
    Row({ space: 12 }) {
      if (this.icon !== '') {
        Row() {
          Image(iconRes(this.icon))
            .width(18)
            .height(18)
            .objectFit(ImageFit.Contain)
            .fillColor(this.iconFg())
        }
        .width(28)
        .height(28)
        .borderRadius(8)
        .backgroundColor(this.iconBg())
        .justifyContent(FlexAlign.Center)
        .flexShrink(0)
      }
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(fsOf('body'))
          .lineHeight(22)
          .fontWeight(FontWeight.Regular)
          .fontColor(this.danger ? $r('app.color.danger') : $r('app.color.text_primary'))
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (this.subtitle !== '') {
          Text(this.subtitle)
            .fontSize(fsOf('bodySm'))
            .lineHeight(lhOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      if (this.value !== '') {
        Text(this.value)
          .fontSize(fsOf('bodySm'))
          .lineHeight(lhOf('bodySm'))
          .fontWeight(this.valueStrong ? FontWeight.Medium : FontWeight.Regular)
          .fontColor(this.valueStrong ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .constraintSize({ maxWidth: '45%' })
      }

      if (this.trailing === 'check') {
        if (this.checked) {
          Image(iconRes('check'))
            .width(20)
            .height(20)
            .objectFit(ImageFit.Contain)
            .fillColor($r('app.color.accent'))
        } else {
          Row().width(20).height(20)
        }
      } else if (this.trailing === 'switch') {
        Toggle({ type: ToggleType.Switch, isOn: this.checked })
          .selectedColor($r('app.color.accent'))
          .onChange((on: boolean) => {
            this.onSwitch(on);
          })
      } else if (this.trailing === 'badge') {
        Row()
          .width(8)
          .height(8)
          .borderRadius(4)
          .backgroundColor($r('app.color.accent'))
      } else if (this.showChevron()) {
        Image(iconRes('chevronRight'))
          .width(18)
          .height(18)
          .objectFit(ImageFit.Contain)
          .fillColor($r('app.color.text_tertiary'))
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .alignItems(VerticalAlign.Center)
    .border({ width: { top: this.divider ? 1 : 0 }, color: $r('app.color.line') })
    .onClick(() => {
      if (this.clickable) this.onTap();
    })
  }
}

/** 分组容器：背景表面色、圆角 20、裁切（内部放 ListItem 或自定义行） */
@ComponentV2
export struct GroupHead {
  @Param title: string = '';
  @Param action: string = '';
  @Param actionIcon: string = '';
  @Event onAction: () => void = () => {};

  build() {
    Row({ space: 12 }) {
      Text(this.title)
        .fontSize(fsOf('h3'))
        .lineHeight(lhOf('h3'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      if (this.action !== '') {
        Row({ space: 4 }) {
          if (this.actionIcon !== '') {
            Image(iconRes(this.actionIcon))
              .width(16)
              .height(16)
              .objectFit(ImageFit.Contain)
              .fillColor($r('app.color.accent'))
          }
          Text(this.action)
            .fontSize(fsOf('bodySm'))
            .lineHeight(lhOf('bodySm'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.accent'))
        }
        .height(32)
        .padding({ left: 8, right: 8 })
        .onClick(() => this.onAction())
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 32 })
    .alignItems(VerticalAlign.Center)
  }
}

/** 只读键值行：左标题、右值（如「类型 · 分值」等） */
@ComponentV2
export struct KeyValue {
  @Param label: string = '';
  @Param value: string = '';

  build() {
    Row({ space: 12 }) {
      Text(this.label)
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor($r('app.color.text_secondary'))
        .layoutWeight(1)
      Text(this.value)
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .constraintSize({ minHeight: 30 })
    .alignItems(VerticalAlign.Center)
  }
}

/** 页面里的「分组」标题 + 操作（无操作时不显示右侧） */
@ComponentV2
export struct SectionTitle {
  @Param title: string = '';
  @Param action: string = '';
  @Param actionIcon: string = '';
  @Event onAction: () => void = () => {};

  build() {
    GroupHead({ title: this.title, action: this.action, actionIcon: this.actionIcon, onAction: () => this.onAction() })
  }
}

/** 标签组：给「题型」「模式」等一排 Tag 用 */
@ComponentV2
export struct Tags {
  @Param texts: string[] = [];
  @Param tones: string[] = [];
  @Param strong: boolean = false;

  toneAt(i: number): string {
    if (i < this.tones.length) return this.tones[i];
    return this.strong ? 'strong' : 'neutral';
  }

  build() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.texts, (t: string, i: number) => {
        Row() {
          Tag({ text: t, tone: this.toneAt(i) })
        }
        .margin({ right: 8, bottom: 8 })
      }, (t: string, i: number) => `${i}-${t}-${this.toneAt(i)}`)
    }
    .width('100%')
  }
}
