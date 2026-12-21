// 助手全屏（/chat/:tid）：同一线程、同一套卡片，适合长对话。
import { nav } from '../store/Stores';
import { str } from '../common/Strings';
import { AssistantPanel } from '../features/assistant/AssistantPanel';
import { gutter, PageHead } from '../ui/Kit';

@ComponentV2
export struct ChatPage {
  tid(): string {
    const t = nav.param.tid;
    return t !== undefined ? t : '';
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({ title: str.assistantTitle, showBack: true, onBack: () => nav.back() })
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ left: gutter(), right: gutter() })

      Row() {
        Column() {
          AssistantPanel({ embedded: true, threadOverride: this.tid() })
        }
        .width('100%')
        .layoutWeight(1)
        .constraintSize({ maxWidth: 720 })
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .clip(true)
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .padding({ left: gutter(), right: gutter(), bottom: 16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
