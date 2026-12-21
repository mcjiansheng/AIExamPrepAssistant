// 入口页：断点跟踪、登录/示例、引导、应用外壳与全局浮层（登录、连接 AI、用量确认、撤销条、提示、离线条）。
import { me as apiMe } from '../api/Api';
import { Estimate, Tokens } from '../model/Types';
import { breakpoint, data, eventsClient, isCompactBp, nav, runUndo, session, ToastItem, ui, UndoState } from '../store/Stores';
import { money, tokens } from '../common/Format';
import { str } from '../common/Strings';
import { AppShell } from '../shell/AppShell';
import { LoginForm, LoginView, OnboardingLayer, WelcomeView } from '../features/auth/Auth';
import { ConnectFlow } from '../features/ai/ConnectFlow';
import { Btn, fsOf, Icon, IconBtn, lhOf } from '../ui/Kit';

@Entry
@ComponentV2
struct Index {
  @Local screen: string = 'welcome';
  @Local meFor: string = '';
  private timer = -1;

  aboutToAppear(): void {
    this.timer = setInterval(() => {
      this.tick();
    }, 300);
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  tick(): void {
    const access = session.access;
    if (access === null) {
      if (this.meFor !== '') {
        this.meFor = '';
        eventsClient.sync(null);
      }
      return;
    }
    eventsClient.sync(access);
    if (this.meFor !== access) {
      this.meFor = access;
      void this.loadMe();
    }
  }

  async loadMe(): Promise<void> {
    try {
      const u = await apiMe();
      if (session.access !== null) session.setUser(u);
    } catch (e) {
      // 令牌失效由请求层处理
    }
  }

  signedIn(): boolean {
    return session.access !== null;
  }

  needOnboarding(): boolean {
    const u = session.user;
    if (u === null || u.guest) return false;
    if (u.onboarding.ai !== null || u.onboarding.course !== null) return false;
    if (nav.current === 'newCourse') return false;
    return true;
  }

  afterLogin(tokensValue: Tokens): void {
    session.signIn(tokensValue);
    this.screen = 'welcome';
    data.invalidate(['me', 'today', 'courses', 'notifications']);
  }

  onBackPress(): boolean {
    if (ui.loginOpen) {
      ui.finishLogin(false);
      return true;
    }
    if (ui.connectOpen) {
      ui.finishConnect(false);
      return true;
    }
    if (ui.estimateOpen) {
      ui.finishEstimate(false);
      return true;
    }
    if (!this.signedIn()) {
      if (this.screen === 'login') {
        this.screen = 'welcome';
        return true;
      }
      return false;
    }
    if (isCompactBp(breakpoint.bp) && ui.assistantOpen) {
      ui.closeAssistant();
      return true;
    }
    if (nav.stack.size() > 0) {
      nav.back();
      return true;
    }
    return false;
  }

  estimateCostText(e: Estimate): string {
    if (e.cost_min !== null && e.cost_max !== null) {
      return `按服务商价格约 ${money(e.cost_min)}–${money(e.cost_max)}，花的是你自己的额度。`;
    }
    return '花的是你自己的额度。';
  }

  @Builder
  loginSheet() {
    Stack({ alignContent: Alignment.Center }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.scrim'))
        .onClick(() => ui.finishLogin(false))
      Column({ space: 16 }) {
        Row({ space: 8 }) {
          Text(`${str.actionLogin}${str.appName}`)
            .fontSize(fsOf('h2'))
            .lineHeight(lhOf('h2'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          IconBtn({ icon: 'close', btnSize: 'sm', label: str.actionClose, onTap: () => ui.finishLogin(false) })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        LoginForm({
          onDone: (t: Tokens) => {
            session.signIn(t);
            ui.finishLogin(true);
            data.invalidate(['me', 'today', 'courses', 'notifications']);
          },
        })
      }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding(20)
      .borderRadius(24)
      .backgroundColor($r('app.color.bg_raised'))
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  connectSheet() {
    Stack({ alignContent: Alignment.Center }) {
      Row()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.scrim'))
        .onClick(() => ui.finishConnect(false))
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          Text(str.aiTitle)
            .fontSize(fsOf('h2'))
            .lineHeight(lhOf('h2'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          IconBtn({ icon: 'close', btnSize: 'sm', label: str.actionClose, onTap: () => ui.finishConnect(false) })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
        Scroll() {
          ConnectFlow({
            onDone: () => {
              data.invalidate(['providers', 'models', 'materials', 'courses', 'today']);
              ui.finishConnect(true);
            },
          })
        }
        .constraintSize({ maxHeight: '72%' })
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
      }
      .width('100%')
      .constraintSize({ maxWidth: 520 })
      .padding(20)
      .borderRadius(24)
      .backgroundColor($r('app.color.bg_raised'))
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  estimateSheet() {
    if (ui.estimate !== null) {
      Stack({ alignContent: Alignment.Center }) {
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => ui.finishEstimate(false))
        Column({ space: 14 }) {
          Text('这次会用较多 token')
            .fontSize(fsOf('h3'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
          Text(`约 ${tokens(ui.estimate.tokens_min)}–${tokens(ui.estimate.tokens_max)} token`)
            .fontSize(fsOf('body'))
            .fontColor($r('app.color.text_primary'))
          Text(this.estimateCostText(ui.estimate))
            .fontSize(fsOf('bodySm'))
            .lineHeight(lhOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
          Row({ space: 10 }) {
            Row().layoutWeight(1)
            Btn({ label: str.actionCancel, variant: 'neutral', btnSize: 'md', onTap: () => ui.finishEstimate(false) })
            Btn({ label: '继续', variant: 'primary', btnSize: 'md', onTap: () => ui.finishEstimate(true) })
          }
          .width('100%')
        }
        .width('100%')
        .constraintSize({ maxWidth: 420 })
        .padding(20)
        .borderRadius(24)
        .backgroundColor($r('app.color.bg_raised'))
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  undoBar(undo: UndoState) {
    Row({ space: 10 }) {
      Text(undo.label)
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
      Btn({
        label: str.actionUndo,
        variant: 'secondary',
        btnSize: 'sm',
        onTap: () => {
          ui.clearUndo();
          runUndo(undo.id).then(() => {}, (e: Error) => {});
        },
      })
    }
    .constraintSize({ maxWidth: 520 })
    .padding({ left: 16, right: 10, top: 8, bottom: 8 })
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_raised'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  toastRow(t: ToastItem) {
    Row({ space: 8 }) {
      if (t.tone === 'danger') {
        Icon({ name: 'warning', dim: 16, tone: 'danger' })
      }
      Text(t.text)
        .fontSize(fsOf('bodySm'))
        .lineHeight(lhOf('bodySm'))
        .fontColor(t.tone === 'danger' ? $r('app.color.danger') : $r('app.color.text_primary'))
        .layoutWeight(1)
    }
    .constraintSize({ maxWidth: 520 })
    .padding({ left: 16, right: 16, top: 10, bottom: 10 })
    .borderRadius(14)
    .backgroundColor($r('app.color.bg_raised'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  overlays() {
    Stack() {
      if (ui.offline) {
        Column() {
          Row({ space: 6 }) {
            Icon({ name: 'offline', dim: 14, tone: 'warning' })
            Text(str.stateOffline)
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.warning'))
          }
          .width('100%')
          .padding({ top: 6, bottom: 6 })
          .justifyContent(FlexAlign.Center)
          .backgroundColor($r('app.color.warning_soft'))
          Row().layoutWeight(1)
        }
        .width('100%')
        .height('100%')
        .hitTestBehavior(HitTestMode.Transparent)
      }

      Column({ space: 8 }) {
        Row().layoutWeight(1)
        if (ui.undo !== null) {
          this.undoBar(ui.undo)
        }
        ForEach(ui.toasts, (t: ToastItem) => {
          this.toastRow(t)
        }, (t: ToastItem) => `toast-${t.id}`)
      }
      .width('100%')
      .height('100%')
      .padding({ left: 16, right: 16, bottom: 76 })
      .hitTestBehavior(HitTestMode.Transparent)

      if (ui.loginOpen) {
        this.loginSheet()
      }
      if (ui.connectOpen) {
        this.connectSheet()
      }
      if (ui.estimateOpen) {
        this.estimateSheet()
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  content() {
    if (!this.signedIn()) {
      if (this.screen === 'welcome') {
        WelcomeView({
          onStart: () => {
            this.screen = 'login';
          },
        })
      } else {
        LoginView({
          onBack: () => {
            this.screen = 'welcome';
          },
          onDone: (t: Tokens) => this.afterLogin(t),
        })
      }
    } else if (this.needOnboarding()) {
      OnboardingLayer()
    } else {
      AppShell()
    }
  }

  build() {
    Stack() {
      Column() {
        this.content()
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_page'))

      if (this.signedIn() && !this.needOnboarding()) {
        this.overlays()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
    .onAreaChange((oldValue: Area, newValue: Area) => {
      breakpoint.setWidth(Number(newValue.width));
    })
  }
}
