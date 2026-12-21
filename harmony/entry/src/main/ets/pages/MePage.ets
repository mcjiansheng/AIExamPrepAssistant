// 我的：头像昵称、本周学习、设置入口（06 第 16 节）。
import { logout as apiLogout, me as apiMe, plugins as apiPlugins, providers as apiProviders, settings as apiSettings, stats as apiStats } from '../api/Api';
import { Connection, Plugin, Settings, Stats, User } from '../model/Types';
import { data, errorText, nav, session, ui } from '../store/Stores';
import { duration } from '../common/Format';
import { intensityText, str, themeText } from '../common/Strings';
import { Avatar, Btn, ErrorView, fsOf, gutter, lhOf, PageHead, Skeleton } from '../ui/Kit';
import { ListItem } from '../ui/List';

@ComponentV2
export struct MePage {
  @Local stats: Stats | null = null;
  @Local settings: Settings | null = null;
  @Local providers: Connection[] = [];
  @Local pluginList: Plugin[] = [];
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local busy: boolean = false;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['me', 'stats', 'settings', 'providers', 'plugins'], () => {
      void this.load(false);
    });
    void this.load(true);
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      const u = await apiMe();
      session.setUser(u);
      this.stats = await apiStats();
      this.settings = await apiSettings();
      this.providers = await apiProviders();
      this.pluginList = await apiPlugins();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  user(): User | null {
    return session.user;
  }

  nickname(): string {
    const u = this.user();
    return u !== null ? u.nickname : '我';
  }

  subLine(): string {
    const u = this.user();
    if (u === null) return '';
    if (u.guest) return str.authGuestBanner;
    return u.phone_masked !== null ? u.phone_masked : '';
  }

  isGuest(): boolean {
    const u = this.user();
    return u !== null && u.guest;
  }

  connectedName(): string {
    for (const p of this.providers) {
      if (p.status === 'ok') return p.name;
    }
    return '未连接';
  }

  enabledCount(): string {
    let n = 0;
    for (const p of this.pluginList) {
      if (p.installed && p.enabled) n += 1;
    }
    return `${n} 个已启用`;
  }

  intensityValue(): string {
    return this.settings !== null ? intensityText(this.settings.intensity) : '';
  }

  themeValue(): string {
    return this.settings !== null ? themeText(this.settings.theme) : '';
  }

  askLogin(): void {
    ui.requestLogin().then((ok: boolean) => {
      if (ok) void this.load(false);
    }, (e: Error) => {});
  }

  async doLogout(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await apiLogout();
    } catch (e) {
      // 即使请求失败也清本地会话
    }
    session.signOut();
    data.invalidate(['me', 'today', 'courses', 'notifications', 'settings', 'providers', 'plugins']);
    nav.resetHome();
    this.busy = false;
  }

  @Builder
  profileCard() {
    Column({ space: 12 }) {
      Row({ space: 14 }) {
        Avatar({ name: this.nickname(), size: 52 })
        Column({ space: 2 }) {
          Text(this.nickname())
            .fontSize(fsOf('h2'))
            .lineHeight(lhOf('h2'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(this.subLine())
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_secondary'))
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        if (this.isGuest()) {
          Btn({
            label: str.actionLogin,
            variant: 'primary',
            size: 'sm',
            onTap: () => this.askLogin(),
          })
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.stats !== null) {
        Row({ space: 24 }) {
          Column({ space: 0 }) {
            Text(str.meWeek)
              .fontSize(fsOf('caption'))
              .lineHeight(lhOf('caption'))
              .fontColor($r('app.color.text_secondary'))
            Text(duration(this.stats.week_minutes))
              .fontSize(fsOf('h3'))
              .lineHeight(lhOf('h3'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
          }
          .alignItems(HorizontalAlign.Start)

          if (this.stats.streak_days > 0) {
            Column({ space: 0 }) {
              Text('连续学习')
                .fontSize(fsOf('caption'))
                .lineHeight(lhOf('caption'))
                .fontColor($r('app.color.text_secondary'))
              Text(`${this.stats.streak_days} 天`)
                .fontSize(fsOf('h3'))
                .lineHeight(lhOf('h3'))
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
            }
            .alignItems(HorizontalAlign.Start)
          }
        }
        .width('100%')
        .padding({ top: 4 })
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  body() {
    if (this.error !== '' && this.loading) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.loading && this.stats === null) {
      Column({ space: 16 }) {
        Skeleton({ height: 120, radius: 20 })
        Skeleton({ height: 180, radius: 20 })
      }
      .width('100%')
    } else {
      Column({ space: 16 }) {
        this.profileCard()

        Column() {
          ListItem({
            icon: 'bot',
            title: str.meAi,
            value: this.connectedName(),
            trailing: 'chevron',
            onTap: () => nav.go('/me/ai'),
          })
          ListItem({
            icon: 'plugin',
            title: str.mePlugins,
            value: this.enabledCount(),
            trailing: 'chevron',
            divider: true,
            onTap: () => nav.go('/me/plugins'),
          })
          ListItem({
            icon: 'bell',
            title: str.meReminders,
            trailing: 'chevron',
            divider: true,
            onTap: () => nav.go('/me/reminders'),
          })
        }
        .width('100%')
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .clip(true)

        Column() {
          ListItem({
            icon: 'gauge',
            title: str.meIntensity,
            value: this.intensityValue(),
            trailing: 'chevron',
            onTap: () => nav.go('/me/intensity'),
          })
          ListItem({
            icon: 'palette',
            title: str.meAppearance,
            value: this.themeValue(),
            trailing: 'chevron',
            divider: true,
            onTap: () => nav.go('/me/appearance'),
          })
          ListItem({
            icon: 'assistant',
            title: str.meAssistant,
            trailing: 'chevron',
            divider: true,
            onTap: () => nav.go('/me/assistant'),
          })
        }
        .width('100%')
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .clip(true)

        Column() {
          ListItem({
            icon: 'shield',
            title: str.meAccount,
            trailing: 'chevron',
            onTap: () => nav.go('/me/account'),
          })
          ListItem({
            icon: 'data',
            title: str.meData,
            trailing: 'chevron',
            divider: true,
            onTap: () => nav.go('/me/data'),
          })
          ListItem({
            icon: 'info',
            title: str.meAbout,
            trailing: 'chevron',
            divider: true,
            onTap: () => nav.go('/me/about'),
          })
          ListItem({
            icon: 'mail',
            title: str.meFeedback,
            trailing: 'chevron',
            divider: true,
            onTap: () => nav.go('/me/feedback'),
          })
        }
        .width('100%')
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .clip(true)

        if (!this.isGuest()) {
          Row() {
            Btn({
              label: str.actionLogout,
              variant: 'text',
              icon: 'logout',
              loading: this.busy,
              onTap: () => {
                void this.doLogout();
              },
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({ title: str.meTitle })
        }
        .width('100%')
        .constraintSize({ maxWidth: 720 })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
      .padding({ left: gutter(), right: gutter() })

      Scroll() {
        Row() {
          Column() {
            this.body()
          }
          .width('100%')
          .constraintSize({ maxWidth: 720 })
          .padding({ top: 4, bottom: 40 })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: gutter(), right: gutter() })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
