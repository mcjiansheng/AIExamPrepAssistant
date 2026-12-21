// 设置的二级页面：提醒、复习强度、外观、助手、账号与安全、数据、关于与协议、反馈（06 第 16 节、05 第 7–9 节）。
import { deleteAccount, devices as apiDevices, exportData, feedback as apiFeedback, forget as apiForget, forgetAll, job as apiJob, logout as apiLogout, me as apiMe, memory as apiMemory, reminders as apiReminders, removeDevice, restoreAccount, setReminders, settings as apiSettings, updateSettings } from '../../api/Api';
import { apiBase, Json } from '../../api/Http';
import { DailyReminder, DeleteAccountResult, Device, Job, MemoryItem, Reminders, Settings, User } from '../../model/Types';
import { applyChange, data, errorText, nav, runAction, savedApiBase, saveApiBase, session, ui } from '../../store/Stores';
import { ago, longDate } from '../../common/Format';
import { intensityNoteText, intensityText, motionText, str, themeText } from '../../common/Strings';
import { LEGAL, LegalSection } from '../../common/Legal';
import { confirmDialog } from '../../ui/Dialogs';
import { AreaField, Btn, ErrorView, Field, fsOf, gutter, IconBtn, lhOf, PageHead, SectionHead, SegOption, Segmented, Skeleton, Tag } from '../../ui/Kit';
import { ItemRow } from '../../ui/List';

// ---------------- 提醒 ----------------

@ComponentV2
export struct RemindersPage {
  @Local r: Reminders | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local timeText: string = '';
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['reminders'], () => {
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
      this.r = await apiReminders();
      this.timeText = this.r.daily.time;
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  async save(next: Reminders): Promise<void> {
    this.r = next;
    try {
      this.r = await setReminders(next);
      this.timeText = this.r.daily.time;
      data.invalidate(['notifications']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  dailyEnabled(): boolean {
    return this.r !== null && this.r.daily.enabled;
  }

  examSoon(): boolean {
    return this.r !== null && this.r.exam_soon;
  }

  jobsOn(): boolean {
    return this.r !== null && this.r.jobs;
  }

  setDailyEnabled(v: boolean): void {
    const cur = this.r;
    if (cur === null) return;
    const d: DailyReminder = { enabled: v, time: cur.daily.time };
    const next: Reminders = { daily: d, exam_soon: cur.exam_soon, jobs: cur.jobs };
    void this.save(next);
  }

  onTimeInput(v: string): void {
    this.timeText = v;
    const cur = this.r;
    if (cur === null || v.length !== 5 || v === cur.daily.time) return;
    const d: DailyReminder = { enabled: cur.daily.enabled, time: v };
    const next: Reminders = { daily: d, exam_soon: cur.exam_soon, jobs: cur.jobs };
    void this.save(next);
  }

  setExamSoon(v: boolean): void {
    const cur = this.r;
    if (cur === null) return;
    const next: Reminders = { daily: cur.daily, exam_soon: v, jobs: cur.jobs };
    void this.save(next);
  }

  setJobs(v: boolean): void {
    const cur = this.r;
    if (cur === null) return;
    const next: Reminders = { daily: cur.daily, exam_soon: cur.exam_soon, jobs: v };
    void this.save(next);
  }

  @Builder
  body() {
    if (this.error !== '' && this.r === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.r === null) {
      Column() {
        Skeleton({ boxHeight: 180, radius: 20 })
      }
      .width('100%')
    } else {
      Column() {
        ItemRow({
          icon: 'clock',
          title: str.remDaily,
          subtitle: '提醒今天还剩几项任务',
          trailing: 'switch',
          checked: this.dailyEnabled(),
          onSwitch: (v: boolean) => this.setDailyEnabled(v),
        })
        if (this.dailyEnabled()) {
          Column() {
            Field({
              label: str.remTime,
              value: this.timeText,
              placeholder: '20:00',
              maxLength: 5,
              onInput: (v: string) => this.onTimeInput(v),
            })
          }
          .width('100%')
          .padding({ left: gutter(), right: gutter(), bottom: 12 })
          .alignItems(HorizontalAlign.Start)
        }
        ItemRow({
          icon: 'flag',
          title: str.remExam,
          subtitle: '考前 3 天、前 1 天',
          trailing: 'switch',
          checked: this.examSoon(),
          divider: true,
          onSwitch: (v: boolean) => this.setExamSoon(v),
        })
        ItemRow({
          icon: 'checkCircle',
          title: str.remJobs,
          trailing: 'switch',
          checked: this.jobsOn(),
          divider: true,
          onSwitch: (v: boolean) => this.setJobs(v),
        })
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meReminders,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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

// ---------------- 复习强度 ----------------

const INTENSITIES: string[] = ['easy', 'standard', 'sprint'];

@ComponentV2
export struct IntensityPage {
  @Local s: Settings | null = null;
  @Local loading: boolean = true;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['settings'], () => {
      void this.load();
    });
    void this.load();
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  async load(): Promise<void> {
    try {
      this.s = await apiSettings();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.loading = false;
    }
  }

  current(): string {
    return this.s !== null ? this.s.intensity : '';
  }

  set(v: string): void {
    const patch: Json = { 'intensity': v };
    void applyChange(() => updateSettings(patch), false);
  }

  @Builder
  body() {
    if (this.loading && this.s === null) {
      Column() {
        Skeleton({ boxHeight: 160, radius: 20 })
      }
      .width('100%')
    } else {
      Column() {
        ForEach(INTENSITIES, (v: string, i: number) => {
          ItemRow({
            title: intensityText(v),
            subtitle: intensityNoteText(v),
            trailing: 'check',
            checked: this.current() === v,
            divider: i > 0,
            onTap: () => this.set(v),
          })
        }, (v: string) => `in-${v}-${this.current() === v ? '1' : '0'}`)
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meIntensity,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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

// ---------------- 外观 ----------------

const THEMES: string[] = ['system', 'light', 'dark'];
const MOTIONS: string[] = ['system', 'off', 'on'];

@ComponentV2
export struct AppearancePage {
  @Local s: Settings | null = null;
  @Local loading: boolean = true;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['settings'], () => {
      void this.load();
    });
    void this.load();
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  async load(): Promise<void> {
    try {
      this.s = await apiSettings();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.loading = false;
    }
  }

  currentTheme(): string {
    return this.s !== null ? this.s.theme : '';
  }

  currentMotion(): string {
    return this.s !== null ? this.s.reduce_motion : '';
  }

  setTheme(v: string): void {
    const patch: Json = { 'theme': v };
    void applyChange(() => updateSettings(patch), false);
  }

  setMotion(v: string): void {
    const patch: Json = { 'reduce_motion': v };
    void applyChange(() => updateSettings(patch), false);
  }

  themeIcon(v: string): string {
    if (v === 'dark') return 'moon';
    if (v === 'light') return 'sun';
    return 'palette';
  }

  motionLabel(v: string): string {
    if (v === 'on') return '减少动态效果';
    if (v === 'off') return '正常';
    return motionText(v);
  }

  @Builder
  body() {
    if (this.loading && this.s === null) {
      Column() {
        Skeleton({ boxHeight: 220, radius: 20 })
      }
      .width('100%')
    } else {
      Column({ space: 20 }) {
        Column({ space: 12 }) {
          SectionHead({ title: '颜色' })
          Column() {
            ForEach(THEMES, (v: string, i: number) => {
              ItemRow({
                icon: this.themeIcon(v),
                title: themeText(v),
                trailing: 'check',
                checked: this.currentTheme() === v,
                divider: i > 0,
                onTap: () => this.setTheme(v),
              })
            }, (v: string) => `th-${v}-${this.currentTheme() === v ? '1' : '0'}`)
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .clip(true)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        Column({ space: 12 }) {
          SectionHead({ title: '动态效果' })
          Column() {
            ForEach(MOTIONS, (v: string, i: number) => {
              ItemRow({
                title: this.motionLabel(v),
                trailing: 'check',
                checked: this.currentMotion() === v,
                divider: i > 0,
                onTap: () => this.setMotion(v),
              })
            }, (v: string) => `mo-${v}-${this.currentMotion() === v ? '1' : '0'}`)
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .clip(true)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meAppearance,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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

// ---------------- 助手 ----------------

@ComponentV2
export struct AssistantSettingsPage {
  @Local s: Settings | null = null;
  @Local memories: MemoryItem[] | null = null;
  @Local loading: boolean = true;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['settings', 'memory'], () => {
      void this.load();
    });
    void this.load();
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  async load(): Promise<void> {
    try {
      this.s = await apiSettings();
      this.memories = await apiMemory();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.loading = false;
    }
  }

  remember(): boolean {
    return this.s !== null && this.s.memory;
  }

  hints(): boolean {
    return this.s !== null && this.s.proactive_hints;
  }

  briefing(): boolean {
    return this.s !== null && this.s.briefing;
  }

  items(): MemoryItem[] {
    return this.memories !== null ? this.memories : [];
  }

  set(patch: Json): void {
    void applyChange(() => updateSettings(patch), false);
  }

  forgetOne(m: MemoryItem): void {
    void runAction(() => apiForget(m.id), ['memory']);
  }

  askClear(): void {
    confirmDialog(this.getUIContext(), '清空助手的记忆？', '助手会忘掉记住的全部习惯和偏好。', '清空', () => {
      void runAction(() => forgetAll(), ['memory']);
    });
  }

  sourceText(m: MemoryItem): string {
    return `${m.source === 'user' ? '你说的' : '从作答得出'} · ${ago(m.created_at)}`;
  }

  @Builder
  body() {
    if (this.loading && this.s === null) {
      Column() {
        Skeleton({ boxHeight: 220, radius: 20 })
      }
      .width('100%')
    } else {
      Column({ space: 20 }) {
        if (this.s !== null) {
          Column() {
            ItemRow({
              icon: 'brain',
              title: '记住我的习惯',
              subtitle: '作息、偏好、难点，只记你说过的或作答里明确的',
              trailing: 'switch',
              checked: this.remember(),
              onSwitch: (v: boolean) => {
                const p: Json = { 'memory': v };
                this.set(p);
              },
            })
            ItemRow({
              icon: 'hint',
              title: '卡住时主动提示',
              subtitle: '同一题停留 3 分钟，或连续答错 2 次',
              trailing: 'switch',
              checked: this.hints(),
              divider: true,
              onSwitch: (v: boolean) => {
                const p: Json = { 'proactive_hints': v };
                this.set(p);
              },
            })
            ItemRow({
              icon: 'assistant',
              title: '每日简报',
              subtitle: '每天第一次打开时，今天页顶部的两三句话',
              trailing: 'switch',
              checked: this.briefing(),
              divider: true,
              onSwitch: (v: boolean) => {
                const p: Json = { 'briefing': v };
                this.set(p);
              },
            })
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .clip(true)
        }

        Column({ space: 12 }) {
          if (this.items().length > 0) {
            Row() {
              Column() {
                SectionHead({ title: '助手记住的事' })
              }
              .layoutWeight(1)
              Row() {
                Btn({ label: '清空', variant: 'text', btnSize: 'sm', onTap: () => this.askClear() })
              }
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          } else {
            SectionHead({ title: '助手记住的事' })
          }

          Column() {
            if (this.memories === null) {
              Column() {
                Skeleton({ boxHeight: 56 })
              }
              .padding(12)
            } else if (this.items().length === 0) {
              ItemRow({ title: '还没有记住任何事', trailing: 'none', clickable: false })
            } else {
              ForEach(this.items(), (m: MemoryItem, i: number) => {
                Column() {
                  if (i > 0) {
                    Row()
                      .width('100%')
                      .height(1)
                      .backgroundColor($r('app.color.line'))
                  }
                  Row({ space: 4 }) {
                    Row() {
                      ItemRow({
                        title: m.text,
                        subtitle: this.sourceText(m),
                        trailing: 'none',
                        clickable: false,
                      })
                    }
                    .layoutWeight(1)

                    Row() {
                      IconBtn({
                        icon: 'trash',
                        label: `忘记：${m.text}`,
                        btnSize: 'sm',
                        bg: 'none',
                        onTap: () => this.forgetOne(m),
                      })
                    }
                    .padding({ right: 8 })
                  }
                  .width('100%')
                  .alignItems(VerticalAlign.Center)
                }
                .width('100%')
              }, (m: MemoryItem) => `mem-${m.id}-${data.version}`)
            }
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .clip(true)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meAssistant,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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

// ---------------- 账号与安全 ----------------

@ComponentV2
export struct AccountPage {
  @Local devices: Device[] | null = null;
  @Local loading: boolean = true;
  @Local busy: boolean = false;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['me', 'devices'], () => {
      void this.load();
    });
    void this.load();
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  async load(): Promise<void> {
    try {
      const u = await apiMe();
      session.setUser(u);
      this.devices = await apiDevices();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.loading = false;
    }
  }

  phone(): string {
    const u = session.user;
    if (u !== null && u.phone_masked !== null) return u.phone_masked;
    return '未绑定';
  }

  deviceIcon(kind: string): string {
    if (kind === 'phone') return 'phone';
    if (kind === 'tablet') return 'tablet';
    return 'laptop';
  }

  deviceList(): Device[] {
    return this.devices !== null ? this.devices : [];
  }

  async removeDev(d: Device): Promise<void> {
    try {
      await removeDevice(d.id);
      this.devices = await apiDevices();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  async doLogout(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await apiLogout();
    } catch (e) {
      // 忽略网络失败，照常退出本地会话
    }
    session.signOut();
    data.invalidate(['me', 'today', 'courses', 'notifications', 'settings', 'providers', 'plugins']);
    nav.resetHome();
    this.busy = false;
  }

  @Builder
  body() {
    Column({ space: 16 }) {
      Column() {
        ItemRow({
          icon: 'phone',
          title: str.accountPhone,
          value: this.phone(),
          trailing: 'none',
          clickable: false,
        })
        ItemRow({
          icon: 'shield',
          title: str.accountHuawei,
          subtitle: str.accountHuaweiNote,
          value: str.accountUnbound,
          trailing: 'none',
          divider: true,
          clickable: false,
        })
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)

      Column({ space: 12 }) {
        SectionHead({ title: str.accountDevices })
        Column() {
          if (this.loading && this.devices === null) {
            Column() {
              Skeleton({ boxHeight: 56 })
            }
            .padding(12)
          } else {
            ForEach(this.deviceList(), (d: Device, i: number) => {
              Column() {
                if (i > 0) {
                  Row()
                    .width('100%')
                    .height(1)
                    .backgroundColor($r('app.color.line'))
                }
                Row({ space: 4 }) {
                  Row() {
                    ItemRow({
                      icon: this.deviceIcon(d.kind),
                      iconTone: 'neutral',
                      title: d.name,
                      subtitle: ago(d.last_seen),
                      trailing: 'none',
                      clickable: false,
                    })
                  }
                  .layoutWeight(1)

                  Row() {
                    if (d.current) {
                      Tag({ text: str.accountCurrent, tone: 'accent' })
                    } else {
                      Btn({
                        label: str.accountSignOutDevice,
                        variant: 'neutral',
                        btnSize: 'sm',
                        onTap: () => {
                          void this.removeDev(d);
                        },
                      })
                    }
                  }
                  .padding({ right: 12 })
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
              }
              .width('100%')
            }, (d: Device) => `dev-${d.id}-${d.current ? '1' : '0'}`)
          }
        }
        .width('100%')
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .clip(true)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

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
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meAccount,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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

// ---------------- 数据 ----------------

@ComponentV2
export struct DataPage {
  @Local jobId: string = '';
  @Local job: Job | null = null;
  @Local exporting: boolean = false;
  @Local base: string = '';
  private sub = -1;
  private timer = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['me'], () => {
      void this.reloadMe();
    });
    const saved = savedApiBase();
    const cur: string = apiBase();
    this.base = saved !== '' ? saved : cur;
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
    this.stopPoll();
  }

  stopPoll(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  async reloadMe(): Promise<void> {
    try {
      const u = await apiMe();
      session.setUser(u);
    } catch (e) {
      // 忽略刷新失败
    }
  }

  deletionAt(): string {
    const u = session.user;
    if (u === null || u.deletion_at === null) return '';
    return u.deletion_at;
  }

  deletionTitle(): string {
    return `账号将在 ${longDate(this.deletionAt().slice(0, 10))} 删除`;
  }

  downloadUrl(): string {
    const j = this.job;
    if (j !== null && j.status === 'done' && j.result !== null && j.result.url !== null) return j.result.url;
    return '';
  }

  exportLabel(): string {
    if (this.downloadUrl() !== '') return str.dataDownload;
    if (this.jobId !== '') return str.dataExporting;
    return '导出';
  }

  async startExport(): Promise<void> {
    if (this.exporting) return;
    this.exporting = true;
    this.job = null;
    try {
      const j = await exportData();
      this.jobId = j.id;
      this.pollJob();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
      this.exporting = false;
    }
  }

  pollJob(): void {
    this.stopPoll();
    if (this.jobId === '') return;
    this.timer = setInterval(() => {
      void this.tickJob();
    }, 1000);
    void this.tickJob();
  }

  async tickJob(): Promise<void> {
    const id = this.jobId;
    if (id === '') return;
    try {
      const j = await apiJob(id);
      this.job = j;
      if (j.status === 'done' || j.status === 'failed') {
        this.exporting = false;
        this.stopPoll();
        if (j.status === 'failed' && j.error !== null) ui.toast(j.error.message, 'danger');
      }
    } catch (e) {
      this.exporting = false;
      this.stopPoll();
    }
  }

  async doDelete(): Promise<void> {
    try {
      const r: DeleteAccountResult = await deleteAccount();
      const u = session.user;
      if (u !== null) {
        const next: User = {
          id: u.id, nickname: u.nickname, avatar_url: u.avatar_url, phone_masked: u.phone_masked,
          guest: u.guest, school: u.school, major: u.major, timezone: u.timezone,
          onboarding: u.onboarding, deletion_at: r.deletion_at, created_at: u.created_at,
        };
        session.setUser(next);
      }
      ui.toast('已申请注销，7 天内可撤销');
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  askDelete(): void {
    confirmDialog(this.getUIContext(), str.dataDeleteTitle, str.dataDeleteBody, '注销', () => {
      void this.doDelete();
    });
  }

  async doRestore(): Promise<void> {
    try {
      const u = await restoreAccount();
      session.setUser(u);
      ui.toast('已撤销注销');
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  saveBase(): void {
    saveApiBase(this.base);
    ui.toast('已保存');
  }

  @Builder
  body() {
    Column({ space: 16 }) {
      Column() {
        Row({ space: 4 }) {
          Row() {
            ItemRow({
              icon: 'download',
              title: str.dataExport,
              subtitle: '课程、资料原件、笔记、作答记录、对话',
              trailing: 'none',
              clickable: false,
            })
          }
          .layoutWeight(1)

          Row() {
            Btn({
              label: this.exportLabel(),
              variant: 'secondary',
              btnSize: 'sm',
              loading: this.exporting,
              onTap: () => {
                void this.startExport();
              },
            })
          }
          .padding({ right: 12 })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        if (this.downloadUrl() !== '') {
          Column({ space: 4 }) {
            Text(this.downloadUrl())
              .fontSize(fsOf('caption'))
              .lineHeight(lhOf('caption'))
              .fontColor($r('app.color.accent'))
              .copyOption(CopyOptions.LocalDevice)
              .width('100%')
            Text('复制链接到浏览器下载')
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_tertiary'))
              .width('100%')
          }
          .width('100%')
          .padding({ left: gutter(), right: gutter(), bottom: 12 })
          .alignItems(HorizontalAlign.Start)
        }
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)

      Column() {
        if (this.deletionAt() !== '') {
          Row({ space: 4 }) {
            Row() {
              ItemRow({
                icon: 'warning',
                iconTone: 'danger',
                title: this.deletionTitle(),
                subtitle: '在这之前可以撤销',
                trailing: 'none',
                clickable: false,
              })
            }
            .layoutWeight(1)

            Row() {
              Btn({
                label: str.dataRestore,
                variant: 'secondary',
                btnSize: 'sm',
                onTap: () => {
                  void this.doRestore();
                },
              })
            }
            .padding({ right: 12 })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        } else {
          ItemRow({
            icon: 'trash',
            iconTone: 'danger',
            title: str.dataDelete,
            danger: true,
            trailing: 'none',
            onTap: () => this.askDelete(),
          })
        }
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)

      Column({ space: 12 }) {
        SectionHead({ title: str.dataApi })
        Column({ space: 8 }) {
          Field({
            label: '服务端地址',
            value: this.base,
            placeholder: 'http://127.0.0.1:8765/api/v1',
            onInput: (v: string) => {
              this.base = v;
            },
          })
          Row() {
            Text('模拟器访问本机服务端时填 10.0.2.2，真机填电脑的局域网地址')
              .fontSize(fsOf('caption'))
              .lineHeight(lhOf('caption'))
              .fontColor($r('app.color.text_tertiary'))
              .layoutWeight(1)
            Btn({
              label: str.actionSave,
              variant: 'secondary',
              btnSize: 'sm',
              onTap: () => this.saveBase(),
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meData,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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

// ---------------- 关于与协议 ----------------

@ComponentV2
export struct AboutPage {
  @Builder
  body() {
    Column({ space: 20 }) {
      Column() {
        ItemRow({
          icon: 'info',
          title: str.appName,
          value: 'v0.1 测试版',
          trailing: 'none',
          clickable: false,
        })
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)

      ForEach(LEGAL, (sec: LegalSection) => {
        Column({ space: 12 }) {
          SectionHead({ title: sec.title })
          Column({ space: 12 }) {
            ForEach(sec.body, (p: string, i: number) => {
              Text(p)
                .fontSize(fsOf('bodySm'))
                .lineHeight(lhOf('bodySm'))
                .fontColor($r('app.color.text_secondary'))
                .width('100%')
            }, (p: string, i: number) => `${sec.id}-${i}`)
          }
          .width('100%')
          .padding(16)
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }, (sec: LegalSection) => `legal-${sec.id}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meAbout,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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

// ---------------- 反馈 ----------------

@ComponentV2
export struct FeedbackPage {
  @Local kind: string = 'bug';
  @Local text: string = '';
  @Local busy: boolean = false;

  options(): SegOption[] {
    return [new SegOption('bug', '问题'), new SegOption('idea', '建议'), new SegOption('report', '举报内容')];
  }

  placeholder(): string {
    return this.kind === 'report' ? '哪道题或哪段讲解有问题？' : '遇到了什么，或希望它怎么做';
  }

  async submit(): Promise<void> {
    const t = this.text.trim();
    if (t === '' || this.busy) return;
    this.busy = true;
    try {
      await apiFeedback(this.kind, t, '/me/feedback');
      ui.toast('已收到，谢谢');
      nav.go('/me');
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  @Builder
  body() {
    Column({ space: 16 }) {
      Segmented({
        options: this.options(),
        value: this.kind,
        onChange: (v: string) => {
          this.kind = v;
        },
      })
      AreaField({
        label: '内容',
        value: this.text,
        placeholder: this.placeholder(),
        minHeight: 140,
        onInput: (v: string) => {
          this.text = v;
        },
      })
      Btn({
        label: str.actionSubmit,
        variant: 'primary',
        btnSize: 'lg',
        fill: true,
        loading: this.busy,
        disabled: this.text.trim() === '',
        onTap: () => {
          void this.submit();
        },
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meFeedback,
            showBack: true,
            onBack: () => nav.go('/me'),
          })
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
