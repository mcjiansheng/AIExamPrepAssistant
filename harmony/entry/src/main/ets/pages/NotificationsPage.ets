// 站内通知：整理完成、考试临近、每日提醒。点开去对应页面并标为已读。
import { notifications as apiNotifications, readNotifications } from '../api/Api';
import { Notification, NotificationList } from '../model/Types';
import { data, errorText, nav, ui } from '../store/Stores';
import { ago } from '../common/Format';
import { str } from '../common/Strings';
import { Btn, EmptyState, ErrorView, gutter, PageHead, Skeleton } from '../ui/Kit';
import { ItemRow } from '../ui/List';

@ComponentV2
export struct NotificationsPage {
  @Local list: NotificationList | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['notifications'], () => {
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
      this.list = await apiNotifications();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  items(): Notification[] {
    const l = this.list;
    return l !== null ? l.items : [];
  }

  unread(): number {
    const l = this.list;
    return l !== null ? l.unread : 0;
  }

  iconOf(n: Notification): string {
    if (n.kind === 'job_done') return 'checkCircle';
    if (n.kind === 'job_failed') return 'warning';
    if (n.kind === 'exam_soon') return 'flag';
    if (n.kind === 'daily') return 'clock';
    return 'phone';
  }

  toneOf(n: Notification): string {
    if (n.kind === 'job_failed') return 'danger';
    if (n.kind === 'exam_soon') return 'warning';
    return 'accent';
  }

  subOf(n: Notification): string {
    const parts: string[] = [];
    if (n.body !== null && n.body !== '') parts.push(n.body);
    parts.push(ago(n.created_at));
    return parts.join(' · ');
  }

  async markRead(ids: string[]): Promise<void> {
    try {
      await readNotifications(ids);
      data.invalidate(['notifications']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  open(n: Notification): void {
    void this.markRead([n.id]);
    if (n.href !== null && n.href !== '') nav.go(n.href);
  }

  readAll(): void {
    void this.markRead([]);
  }

  build() {
    Column() {
      Row() {
        Column() {
          if (this.unread() > 0) {
            PageHead({
              title: str.navNotifications,
              showBack: true,
              actionLabel: '全部已读',
              onBack: () => nav.back(),
              onAction: () => this.readAll(),
            })
          } else {
            PageHead({ title: str.navNotifications, showBack: true, onBack: () => nav.back() })
          }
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
            if (this.error !== '' && this.list === null) {
              ErrorView({
                message: this.error,
                onRetry: () => {
                  void this.load(true);
                },
              })
            } else if (this.loading && this.list === null) {
              Skeleton({ boxHeight: 160, radius: 20 })
            } else if (this.items().length === 0) {
              EmptyState({ icon: 'bell', title: '没有通知' })
            } else {
              Column() {
                ForEach(this.items(), (n: Notification, i: number) => {
                  ItemRow({
                    title: n.title,
                    subtitle: this.subOf(n),
                    icon: this.iconOf(n),
                    iconTone: this.toneOf(n),
                    trailing: !n.read ? 'badge' : 'chevron',
                    divider: i > 0,
                    onTap: () => this.open(n),
                  })
                }, (n: Notification) => `nt-${n.id}-${data.version}`)
              }
              .width('100%')
              .borderRadius(20)
              .backgroundColor($r('app.color.bg_surface'))
              .clip(true)
            }
          }
          .width('100%')
          .constraintSize({ maxWidth: 720 })
          .padding({ top: 4, bottom: 40 })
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
