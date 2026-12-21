// 不存在的路径。
import { nav } from '../store/Stores';
import { str } from '../common/Strings';
import { EmptyState, gutter, PageHead } from '../ui/Kit';

@ComponentV2
export struct NotFoundPage {
  build() {
    Column() {
      Row() {
        Column() {
          PageHead({ title: ' ', showBack: true, onBack: () => nav.go('/') })
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ left: gutter(), right: gutter() })

      Column() {
        EmptyState({
          icon: 'search',
          title: '这个页面不存在',
          action: str.resultBackToday,
          onAction: () => nav.go('/'),
        })
      }
      .width('100%')
      .constraintSize({ maxWidth: 720 })
      .padding({ left: gutter(), right: gutter() })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
