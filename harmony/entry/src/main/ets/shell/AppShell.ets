// 应用外壳：侧栏（xl）、窄栏（lg/md）、底部标签（sm 及以下）、顶部 Navigation 路由表、助手停靠区 / 抽屉。
import { notifications as apiNotifications, courses as apiCourses } from '../api/Api';
import { Course } from '../model/Types';
import { breakpoint, ContextChip, data, isCompactBp, nav, PageContext, session, ui } from '../store/Stores';
import { str } from '../common/Strings';
import { AssistantPanel } from '../features/assistant/AssistantPanel';
import { Btn, CourseDot, fsOf, Icon, IconBtn, lhOf } from '../ui/Kit';
import { Logo } from '../ui/Logo';
import { TodayPage } from '../pages/TodayPage';
import { CoursesPage } from '../pages/CoursesPage';
import { NewCoursePage } from '../pages/NewCoursePage';
import { CourseHomePage } from '../pages/CourseHomePage';
import { KpPage } from '../pages/KpPage';
import { MaterialsPage } from '../pages/MaterialsPage';
import { FocusPage } from '../pages/FocusPage';
import { CoursePracticePage, PracticePage } from '../pages/PracticePage';
import { MistakesPage } from '../pages/MistakesPage';
import { SessionPage } from '../pages/SessionPage';
import { ResultPage } from '../pages/ResultPage';
import { InsightPage } from '../pages/InsightPage';
import { SchedulePage } from '../pages/SchedulePage';
import { NotificationsPage } from '../pages/NotificationsPage';
import { PageViewerPage } from '../pages/PageViewerPage';
import { ChatPage } from '../pages/ChatPage';
import { MePage } from '../pages/MePage';
import { AiModelsPage, UsagePage } from '../pages/me/AiPages';
import { PluginDetailPage, PluginsPage } from '../pages/me/PluginPages';
import { AboutPage, AccountPage, AppearancePage, AssistantSettingsPage, DataPage, FeedbackPage, IntensityPage, RemindersPage } from '../pages/me/SettingsPages';
import { NotFoundPage } from '../pages/NotFoundPage';

class NavDef {
  name: string = '';
  label: string = '';
  icon: string = '';
  to: string = '';

  constructor(name: string, label: string, icon: string, to: string) {
    this.name = name;
    this.label = label;
    this.icon = icon;
    this.to = to;
  }
}

const MAIN_NAV: NavDef[] = [
  new NavDef('today', str.navToday, 'today', '/'),
  new NavDef('courses', str.navCourses, 'courses', '/courses'),
  new NavDef('practice', str.navPractice, 'practice', '/practice'),
  new NavDef('schedule', str.navSchedule, 'schedule', '/schedule'),
  new NavDef('me', str.navMe, 'me', '/me'),
];

const TABS: NavDef[] = [
  new NavDef('today', str.navToday, 'today', '/'),
  new NavDef('courses', str.navCourses, 'courses', '/courses'),
  new NavDef('practice', str.navPractice, 'practice', '/practice'),
  new NavDef('me', str.navMe, 'me', '/me'),
];

@ComponentV2
export struct AppShell {
  @Local courses: Course[] = [];
  @Local unread: number = 0;
  private subCourses = -1;
  private subNotif = -1;

  aboutToAppear(): void {
    this.subCourses = data.subscribe(['courses'], () => {
      void this.loadCourses();
    });
    this.subNotif = data.subscribe(['notifications'], () => {
      void this.loadUnread();
    });
    void this.loadCourses();
    void this.loadUnread();
  }

  aboutToDisappear(): void {
    if (this.subCourses >= 0) data.unsubscribe(this.subCourses);
    if (this.subNotif >= 0) data.unsubscribe(this.subNotif);
  }

  async loadCourses(): Promise<void> {
    try {
      this.courses = await apiCourses();
    } catch (e) {
      // 保留旧列表
    }
  }

  async loadUnread(): Promise<void> {
    try {
      const list = await apiNotifications();
      this.unread = list.unread;
    } catch (e) {
      // 忽略
    }
  }

  bp(): string {
    return breakpoint.bp;
  }

  isXl(): boolean {
    return this.bp() === 'xl';
  }

  isLg(): boolean {
    return this.bp() === 'lg';
  }

  isMd(): boolean {
    return this.bp() === 'md';
  }

  isCompact(): boolean {
    return isCompactBp(this.bp());
  }

  isGuest(): boolean {
    const u = session.user;
    return u !== null && u.guest;
  }

  onChat(): boolean {
    return nav.current === 'chat';
  }

  bare(): boolean {
    return nav.current === 'session' || nav.current === 'newCourse';
  }

  onRoot(): boolean {
    return nav.current === 'today';
  }

  showDock(): boolean {
    return (this.isXl() || this.isLg()) && !this.onChat() && !this.bare();
  }

  showAssistantBar(): boolean {
    return this.isCompact() && !this.bare() && (this.onRoot() || nav.current === 'courseHome');
  }

  isActive(name: string): boolean {
    return nav.current === name;
  }

  isCourseActive(id: string): boolean {
    return nav.current === 'courseHome' && nav.param.cid === id;
  }

  login(): void {
    ui.requestLogin().then((ok: boolean) => {
      if (ok) {
        data.invalidate(['me', 'today', 'courses', 'notifications']);
        void this.loadCourses();
      }
    }, (e: Error) => {});
  }

  @Builder
  sideNavItem(item: NavDef) {
    Row({ space: 12 }) {
      Icon({ name: item.icon, dim: 20, tone: this.isActive(item.name) ? 'accent' : 'secondary' })
      Text(item.label)
        .fontSize(fsOf('bodySm'))
        .fontWeight(this.isActive(item.name) ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.isActive(item.name) ? $r('app.color.accent') : $r('app.color.text_primary'))
        .layoutWeight(1)
    }
    .width('100%')
    .height(40)
    .padding({ left: 12, right: 12 })
    .borderRadius(10)
    .backgroundColor(this.isActive(item.name) ? $r('app.color.accent_soft') : Color.Transparent)
    .alignItems(VerticalAlign.Center)
    .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
    .accessibilityText(item.label)
    .onClick(() => nav.go(item.to))
  }

  @Builder
  sideBar() {
    Column() {
      Row({ space: 10 }) {
        Logo({ dim: 28 })
        Text(str.appName)
          .fontSize(fsOf('h3'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
      }
      .width('100%')
      .height(64)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)

      Column({ space: 4 }) {
        ForEach(MAIN_NAV, (item: NavDef) => {
          this.sideNavItem(item)
        }, (item: NavDef) => `nav-${item.name}`)
      }
      .width('100%')
      .padding({ left: 10, right: 10 })

      Row() {
        Text(str.courseList)
          .fontSize(fsOf('caption'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_tertiary'))
        Row().layoutWeight(1)
        Row() {
          Icon({ name: 'plus', dim: 16, tone: 'accent' })
        }
        .width(28)
        .height(28)
        .borderRadius(14)
        .justifyContent(FlexAlign.Center)
        .accessibilityText(str.actionAddCourse)
        .onClick(() => nav.go('/courses/new'))
      }
      .width('100%')
      .padding({ left: 22, right: 14, top: 20, bottom: 6 })
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column({ space: 2 }) {
          ForEach(this.courses, (c: Course) => {
            Row({ space: 10 }) {
              CourseDot({ color: c.color, dim: 10 })
              Text(c.name)
                .fontSize(fsOf('bodySm'))
                .fontColor(this.isCourseActive(c.id) ? $r('app.color.accent') : $r('app.color.text_primary'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
            }
            .width('100%')
            .height(36)
            .padding({ left: 12, right: 10 })
            .borderRadius(10)
            .backgroundColor(this.isCourseActive(c.id) ? $r('app.color.accent_soft') : Color.Transparent)
            .alignItems(VerticalAlign.Center)
            .onClick(() => nav.go(`/c/${c.id}`))
          }, (c: Course) => `sc-${c.id}`)
        }
        .width('100%')
        .padding({ left: 10, right: 10 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)

      Row({ space: 8 }) {
        IconBtn({
          icon: 'bell',
          label: str.navNotifications,
          badge: this.unread > 0,
          onTap: () => nav.go('/notifications'),
        })
        Text(str.navNotifications)
          .fontSize(fsOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
          .layoutWeight(1)
      }
      .width('100%')
      .height(56)
      .padding({ left: 12, right: 12 })
      .border({ width: { top: 1 }, color: $r('app.color.line') })
      .alignItems(VerticalAlign.Center)
    }
    .width(248)
    .height('100%')
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: { right: 1 }, color: $r('app.color.line') })
  }

  @Builder
  rail() {
    Column({ space: 6 }) {
      Row() {
        Logo({ dim: 28 })
      }
      .height(64)
      .justifyContent(FlexAlign.Center)

      ForEach(MAIN_NAV, (item: NavDef) => {
        Column({ space: 2 }) {
          Row() {
            Icon({ name: item.icon, dim: 22, tone: this.isActive(item.name) ? 'accent' : 'secondary' })
          }
          .width(48)
          .height(32)
          .borderRadius(12)
          .backgroundColor(this.isActive(item.name) ? $r('app.color.accent_soft') : Color.Transparent)
          .justifyContent(FlexAlign.Center)
          Text(item.label)
            .fontSize(fsOf('caption'))
            .fontColor(this.isActive(item.name) ? $r('app.color.accent') : $r('app.color.text_secondary'))
        }
        .width(64)
        .height(56)
        .justifyContent(FlexAlign.Center)
        .accessibilityText(item.label)
        .onClick(() => nav.go(item.to))
      }, (item: NavDef) => `rail-${item.name}`)

      if (this.isLg()) {
        Column({ space: 6 }) {
          ForEach(this.courses.slice(0, 5), (c: Course) => {
            Row() {
              CourseDot({ color: c.color, dim: 12 })
            }
            .width(32)
            .height(28)
            .justifyContent(FlexAlign.Center)
            .accessibilityText(c.name)
            .onClick(() => nav.go(`/c/${c.id}`))
          }, (c: Course) => `rc-${c.id}`)
          Row() {
            Icon({ name: 'plus', dim: 16, tone: 'accent' })
          }
          .width(32)
          .height(28)
          .justifyContent(FlexAlign.Center)
          .accessibilityText(str.actionAddCourse)
          .onClick(() => nav.go('/courses/new'))
        }
        .width('100%')
        .padding({ top: 8 })
        .alignItems(HorizontalAlign.Center)
      }

      Row().layoutWeight(1)

      Column() {
        IconBtn({
          icon: 'bell',
          label: str.navNotifications,
          badge: this.unread > 0,
          onTap: () => nav.go('/notifications'),
        })
      }
      .width('100%')
      .height(56)
      .justifyContent(FlexAlign.Center)
    }
    .width(80)
    .height('100%')
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: { right: 1 }, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  guestBanner() {
    Row({ space: 8 }) {
      Text(`${str.authGuestBanner} · ${str.authLoginToSave}`)
        .fontSize(fsOf('caption'))
        .lineHeight(lhOf('caption'))
        .fontColor($r('app.color.accent'))
        .layoutWeight(1)
      Btn({ label: str.actionLogin, variant: 'text', btnSize: 'sm', onTap: () => this.login() })
    }
    .width('100%')
    .padding({ left: 16, right: 8, top: 2, bottom: 2 })
    .backgroundColor($r('app.color.accent_soft'))
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  pageMap(name: string) {
    NavDestination() {
      if (name === 'courses') {
        CoursesPage()
      } else if (name === 'newCourse') {
        NewCoursePage()
      } else if (name === 'courseHome') {
        CourseHomePage()
      } else if (name === 'kp') {
        KpPage()
      } else if (name === 'materials') {
        MaterialsPage()
      } else if (name === 'focus') {
        FocusPage()
      } else if (name === 'coursePractice') {
        CoursePracticePage()
      } else if (name === 'insight') {
        InsightPage()
      } else if (name === 'page') {
        PageViewerPage()
      } else if (name === 'schedule') {
        SchedulePage()
      } else if (name === 'practice') {
        PracticePage()
      } else if (name === 'mistakes') {
        MistakesPage()
      } else if (name === 'session') {
        SessionPage()
      } else if (name === 'result') {
        ResultPage()
      } else if (name === 'chat') {
        ChatPage()
      } else if (name === 'notifications') {
        NotificationsPage()
      } else if (name === 'me') {
        MePage()
      } else if (name === 'meAi') {
        AiModelsPage()
      } else if (name === 'meUsage') {
        UsagePage()
      } else if (name === 'mePlugins') {
        PluginsPage()
      } else if (name === 'mePlugin') {
        PluginDetailPage()
      } else if (name === 'meReminders') {
        RemindersPage()
      } else if (name === 'meIntensity') {
        IntensityPage()
      } else if (name === 'meAppearance') {
        AppearancePage()
      } else if (name === 'meAssistant') {
        AssistantSettingsPage()
      } else if (name === 'meAccount') {
        AccountPage()
      } else if (name === 'meData') {
        DataPage()
      } else if (name === 'meAbout') {
        AboutPage()
      } else if (name === 'meFeedback') {
        FeedbackPage()
      } else {
        NotFoundPage()
      }
    }
    .hideTitleBar(true)
    .backgroundColor($r('app.color.bg_page'))
  }

  @Builder
  dock() {
    if (ui.assistantCollapsed) {
      Column({ space: 8 }) {
        IconBtn({
          icon: 'panelOpen',
          label: '展开助手',
          onTap: () => ui.setCollapsed(false),
        })
        Row() {
          Icon({ name: 'assistant', dim: 20, tone: 'secondary' })
        }
        .width(40)
        .height(40)
        .justifyContent(FlexAlign.Center)
        .accessibilityText(str.assistantTitle)
        .onClick(() => ui.setCollapsed(false))
        Row().layoutWeight(1)
      }
      .width(52)
      .height('100%')
      .padding({ top: 12 })
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: { left: 1 }, color: $r('app.color.line') })
      .alignItems(HorizontalAlign.Center)
    } else {
      Column() {
        AssistantPanel({
          canCollapse: true,
          onCollapse: () => ui.setCollapsed(true),
        })
      }
      .width(this.isXl() ? 380 : 340)
      .height('100%')
      .border({ width: { left: 1 }, color: $r('app.color.line') })
    }
  }

  @Builder
  mdDrawer() {
    Row() {
      Row()
        .layoutWeight(1)
        .height('100%')
        .backgroundColor($r('app.color.scrim'))
        .onClick(() => ui.closeAssistant())
        .accessibilityText(str.actionClose)
      Column() {
        AssistantPanel({
          canClose: true,
          onClose: () => ui.closeAssistant(),
        })
      }
      .width(380)
      .height('100%')
      .border({ width: { left: 1 }, color: $r('app.color.line') })
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  compactAssistant() {
    Column() {
      AssistantPanel({
        embedded: true,
        canClose: true,
        onClose: () => ui.closeAssistant(),
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_surface'))
  }

  @Builder
  assistantBar() {
    Row() {
      Btn({
        label: `问${str.assistantTitle}`,
        variant: 'primary',
        btnSize: 'md',
        icon: 'chat',
        onTap: () => ui.openAssistant(),
      })
    }
    .width('100%')
    .padding({ bottom: 10 })
    .justifyContent(FlexAlign.Center)
  }

  @Builder
  tabBar() {
    Row() {
      ForEach(TABS, (item: NavDef) => {
        Column({ space: 2 }) {
          Icon({ name: item.icon, dim: 22, tone: this.isActive(item.name) ? 'accent' : 'secondary' })
          Text(item.label)
            .fontSize(fsOf('caption'))
            .fontColor(this.isActive(item.name) ? $r('app.color.accent') : $r('app.color.text_secondary'))
        }
        .layoutWeight(1)
        .height(56)
        .justifyContent(FlexAlign.Center)
        .accessibilityText(item.label)
        .onClick(() => nav.go(item.to))
      }, (item: NavDef) => `tb-${item.name}`)
    }
    .width('100%')
    .height(60)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: { top: 1 }, color: $r('app.color.line') })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Row() {
        if (this.isXl()) {
          this.sideBar()
        } else if (this.isLg() || this.isMd()) {
          this.rail()
        }

        Column() {
          if (this.isGuest()) {
            this.guestBanner()
          }
          Navigation(nav.stack) {
            TodayPage()
          }
          .hideTitleBar(true)
          .mode(NavigationMode.Stack)
          .navDestination(this.pageMap)
          .onNavBarStateChange((visible: boolean) => {
            if (!visible) return;
            // Navigation 会保留今天页，返回时不会再次触发 aboutToAppear。
            const ctx = new PageContext();
            ctx.route = '/';
            ctx.chips = [new ContextChip('route', str.todayTitle)];
            ui.setContext(ctx);
          })
          .layoutWeight(1)
          .width('100%')

          if (this.showAssistantBar()) {
            this.assistantBar()
          }
          if (this.isCompact()) {
            this.tabBar()
          }
        }
        .layoutWeight(1)
        .height('100%')

        if (this.showDock()) {
          this.dock()
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_page'))

      if (this.isMd() && !this.onChat() && !this.bare() && !ui.assistantOpen) {
        Row() {
          Btn({
            label: str.assistantTitle,
            variant: 'primary',
            btnSize: 'md',
            icon: 'chat',
            onTap: () => ui.openAssistant(),
          })
        }
        .margin({ right: 20, bottom: 20 })
      }

      if (this.isMd() && !this.onChat() && !this.bare() && ui.assistantOpen) {
        this.mdDrawer()
      }

      if (this.isCompact() && ui.assistantOpen) {
        this.compactAssistant()
      }
    }
    .width('100%')
    .height('100%')
  }
}
