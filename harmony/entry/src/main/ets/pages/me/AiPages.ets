// AI 模型与用量（04 第 2–5 节）：密钥只进不出，只显示末 4 位；能力不够时说清楚影响什么，并给补齐的办法。
import { checkProvider, limits as apiLimits, models as apiModels, providers as apiProviders, removeProvider, setLimits, setModels, updateProvider, usage as apiUsage } from '../../api/Api';
import { Json } from '../../api/Http';
import { Connection, Limits, Models, RecentUsage, RoleBinding, TallyCourse, TallyFeature, TallyPlugin, Usage } from '../../model/Types';
import { data, errorText, nav, ui } from '../../store/Stores';
import { money, shortDate, tokens } from '../../common/Format';
import { featureText, roleText, str } from '../../common/Strings';
import { ConnectFlow } from '../../features/ai/ConnectFlow';
import { ChartBar, ChartRow, Columns, HBars } from '../../ui/Charts';
import { confirmDialog } from '../../ui/Dialogs';
import { iconRes } from '../../ui/Icons';
import { Btn, ErrorView, Field, fsOf, gutter, IconBtn, lhOf, PageHead, SectionHead, SegOption, Segmented, Skeleton, NumStepper, Tag } from '../../ui/Kit';
import { ItemRow } from '../../ui/List';

const ROLES: string[] = ['chat', 'organize', 'generate', 'vision'];

class ModelChoice {
  connection: Connection;
  model: string;

  constructor(connection: Connection, model: string) {
    this.connection = connection;
    this.model = model;
  }
}

function statusLabel(s: string): string {
  if (s === 'ok') return '已连接';
  if (s === 'invalid') return '密钥无效';
  if (s === 'limited') return '余额不足';
  return '待检查';
}

function statusTone(s: string): string {
  if (s === 'ok') return 'success';
  if (s === 'invalid') return 'danger';
  if (s === 'limited') return 'warning';
  return 'neutral';
}

@ComponentV2
export struct AiModelsPage {
  @Local providers: Connection[] = [];
  @Local modelsData: Models | null = null;
  @Local limitsData: Limits | null = null;
  @Local usageData: Usage | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local adding: string = '';
  @Local rekey: Connection | null = null;
  @Local keyInput: string = '';
  @Local advanced: boolean = false;
  @Local busy: boolean = false;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['providers', 'limits', 'usage'], () => {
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
      this.providers = await apiProviders();
      this.modelsData = await apiModels();
      this.limitsData = await apiLimits();
      this.usageData = await apiUsage('week');
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  async reloadLimits(): Promise<void> {
    try {
      this.limitsData = await apiLimits();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  async reloadProviders(): Promise<void> {
    try {
      this.providers = await apiProviders();
      this.modelsData = await apiModels();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  okConnections(): Connection[] {
    const out: Connection[] = [];
    for (const p of this.providers) {
      if (p.status === 'ok') out.push(p);
    }
    return out;
  }

  choices(vision: boolean): ModelChoice[] {
    const out: ModelChoice[] = [];
    for (const p of this.okConnections()) {
      const canVision = p.capabilities !== null && p.capabilities.vision;
      if (vision && !canVision) continue;
      for (const m of p.models) {
        out.push(new ModelChoice(p, m));
      }
    }
    return out;
  }

  roleValue(r: string): string {
    const m = this.modelsData;
    if (m !== null) {
      const b = m.roles[r];
      if (b !== undefined && b !== null) return b.model;
    }
    return r === 'vision' ? '未配置' : '未选择';
  }

  hasVisionRole(): boolean {
    const m = this.modelsData;
    if (m === null) return false;
    const b = m.roles['vision'];
    return b !== undefined && b !== null;
  }

  weekTokens(): number {
    const u = this.usageData;
    return u !== null ? u.total.tokens_in + u.total.tokens_out : 0;
  }

  weekValue(): string {
    const u = this.usageData;
    if (u === null) return '';
    return `${tokens(this.weekTokens())} token · 约 ${money(u.total.cost)}`;
  }

  async check(c: Connection): Promise<void> {
    try {
      const r = await checkProvider(c.id);
      await this.reloadProviders();
      data.invalidate(['providers']);
      const ok = r.connection.status === 'ok';
      const msg = ok ? str.connected(c.name) : (r.connection.status_message !== null ? r.connection.status_message : '连接没有成功');
      ui.toast(msg, ok ? 'default' : 'danger');
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  providerMenu(p: Connection): MenuElement[] {
    return [
      {
        value: '重新检查',
        icon: iconRes('retry'),
        action: () => {
          void this.check(p);
        },
      },
      {
        value: '更换密钥',
        icon: iconRes('key'),
        action: () => {
          this.keyInput = '';
          this.rekey = p;
        },
      },
      {
        value: str.actionDelete,
        icon: iconRes('trash'),
        action: () => {
          this.askRemove(p);
        },
      },
    ];
  }

  async setRoles(roles: string[], connectionId: string, model: string): Promise<void> {
    const rec: Record<string, RoleBinding | null> = {};
    for (const r of roles) {
      const b: RoleBinding = { connection_id: connectionId, model: model };
      rec[r] = b;
    }
    try {
      this.modelsData = await setModels(rec);
      data.invalidate(['providers']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  choiceMenu(roles: string[], vision: boolean): MenuElement[] {
    const out: MenuElement[] = [];
    for (const c of this.choices(vision)) {
      const item: MenuElement = {
        value: `${c.connection.name} · ${c.model}`,
        action: () => {
          void this.setRoles(roles, c.connection.id, c.model);
        },
      };
      out.push(item);
    }
    return out;
  }

  saveRekey(): void {
    const c = this.rekey;
    if (c === null) return;
    const k = this.keyInput.trim();
    this.rekey = null;
    const patch: Json = { 'key': k };
    updateProvider(c.id, patch).then(() => {
      return this.check(c);
    }).catch((e: Error) => {
      ui.toast(errorText(e), 'danger');
    });
  }

  async doRemove(c: Connection): Promise<void> {
    try {
      await removeProvider(c.id);
      data.invalidate(['providers']);
      await this.reloadProviders();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  askRemove(c: Connection): void {
    confirmDialog(this.getUIContext(), `删除 ${c.name} 的连接？`, '密钥立即失效，用它的功能需要换一个连接。', str.actionDelete, () => {
      void this.doRemove(c);
    });
  }

  setConfirmTokens(v: number): void {
    const patch: Json = { 'confirm_tokens': v };
    setLimits(patch).then(() => {
      return this.reloadLimits();
    }).catch((e: Error) => {
      ui.toast(errorText(e), 'danger');
    });
  }

  setDailyTokens(v: number): void {
    const patch: Json = { 'daily_tokens': v };
    setLimits(patch).then(() => {
      return this.reloadLimits();
    }).catch((e: Error) => {
      ui.toast(errorText(e), 'danger');
    });
  }

  toggleDaily(on: boolean): void {
    const patch: Json = { 'daily_tokens': on ? 200000 : null };
    setLimits(patch).then(() => {
      return this.reloadLimits();
    }).catch((e: Error) => {
      ui.toast(errorText(e), 'danger');
    });
  }

  confirmTokens(): number {
    const l = this.limitsData;
    return l !== null ? l.confirm_tokens : 50000;
  }

  dailyOn(): boolean {
    const l = this.limitsData;
    return l !== null && l.daily_tokens !== null;
  }

  dailyLimit(): number {
    const l = this.limitsData;
    if (l === null || l.daily_tokens === null) return 200000;
    return l.daily_tokens;
  }

  dailySub(): string {
    const l = this.limitsData;
    if (l === null) return '';
    if (l.daily_tokens !== null) return `今天已用 ${tokens(l.today_tokens)}`;
    return '默认不设上限';
  }

  visionSub(): string {
    return this.hasVisionRole() ? '' : '图里的文字仍会识别，示意图和流程图不会被理解';
  }

  visionValue(): string {
    return this.hasVisionRole() ? this.roleValue('vision') : '';
  }

  addTitle(): string {
    return this.adding === 'vision' ? str.aiAddVision : str.aiAddProvider;
  }

  rekeyTitle(): string {
    const c = this.rekey;
    return c !== null ? `更换 ${c.name} 的密钥` : '';
  }

  providerSub(p: Connection): string {
    const tail = p.status_message !== null && p.status_message !== '' ? ` · ${p.status_message}` : '';
    return `••••${p.key_last4}${tail}`;
  }

  providerValue(p: Connection): string {
    const vision = p.capabilities !== null && p.capabilities.vision;
    return vision ? `能看图 · ${statusLabel(p.status)}` : statusLabel(p.status);
  }

  providerTone(p: Connection): string {
    return statusTone(p.status);
  }

  @Builder
  header() {
    Row() {
      Column() {
        PageHead({
          title: str.aiTitle,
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
  }

  @Builder
  providerRow(p: Connection, first: boolean) {
    Column() {
      if (!first) {
        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))
      }
      Row({ space: 4 }) {
        Row() {
          ItemRow({
            icon: 'key',
            title: p.name,
            subtitle: this.providerSub(p),
            value: this.providerValue(p),
            trailing: 'none',
            clickable: false,
          })
        }
        .layoutWeight(1)

        Row({ space: 6 }) {
          Tag({ text: statusLabel(p.status), tone: this.providerTone(p) })
          Row() {
            IconBtn({ icon: 'more', btnSize: 'sm', bg: 'none', label: str.actionMore })
          }
          .hitTestBehavior(HitTestMode.Block)
          .bindMenu(this.providerMenu(p))
        }
        .padding({ right: 10 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }

  @Builder
  providersGroup() {
    Column({ space: 12 }) {
      SectionHead({
        title: '服务商',
        action: str.aiAddProvider,
        onAction: () => {
          this.adding = 'any';
        },
      })
      Column() {
        if (this.loading && this.providers.length === 0) {
          Column() {
            Skeleton({ boxHeight: 56 })
          }
          .padding(12)
        } else if (this.providers.length === 0) {
          ItemRow({
            icon: 'key',
            title: '还没有连接 AI 模型',
            subtitle: '连接后才能整理资料、出题和使用助手',
            trailing: 'chevron',
            onTap: () => {
              this.adding = 'any';
            },
          })
        } else {
          ForEach(this.providers, (p: Connection, i: number) => {
            this.providerRow(p, i === 0)
          }, (p: Connection) => `pv-${p.id}-${p.status}-${p.key_last4}`)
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

  @Builder
  modelRow(r: string, first: boolean) {
    Column() {
      if (!first) {
        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))
      }
      Row({ space: 4 }) {
        Row() {
          ItemRow({
            title: roleText(r),
            value: this.roleValue(r),
            trailing: 'none',
            clickable: false,
          })
        }
        .layoutWeight(1)

        if (this.choices(r === 'vision').length > 0) {
          Row() {
            IconBtn({ icon: 'chevronDown', btnSize: 'sm', bg: 'none', label: roleText(r) })
          }
          .padding({ right: 8 })
          .hitTestBehavior(HitTestMode.Block)
          .bindMenu(this.choiceMenu([r], r === 'vision'))
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }

  @Builder
  modelsGroup() {
    Column({ space: 12 }) {
      SectionHead({ title: str.aiDefaultModel })
      Column() {
        Row({ space: 4 }) {
          Row() {
            ItemRow({
              icon: 'bot',
              title: str.aiDefaultModel,
              value: this.roleValue('chat'),
              trailing: 'none',
              clickable: false,
            })
          }
          .layoutWeight(1)

          if (this.choices(false).length > 1) {
            Row() {
              IconBtn({ icon: 'chevronDown', btnSize: 'sm', bg: 'none', label: str.aiDefaultModel })
            }
            .padding({ right: 8 })
            .hitTestBehavior(HitTestMode.Block)
            .bindMenu(this.choiceMenu(['chat', 'organize', 'generate'], false))
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))

        Row({ space: 8 }) {
          Row() {
            ItemRow({
              icon: 'image',
              title: str.aiVision,
              subtitle: this.visionSub(),
              value: this.visionValue(),
              trailing: 'none',
              clickable: false,
            })
          }
          .layoutWeight(1)

          if (!this.hasVisionRole()) {
            Row() {
              Btn({
                label: str.aiAddVision,
                variant: 'secondary',
                btnSize: 'sm',
                onTap: () => {
                  this.adding = 'vision';
                },
              })
            }
            .padding({ right: 12 })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))

        ItemRow({
          icon: 'scan',
          title: str.aiOcr,
          value: str.aiBuiltin,
          trailing: 'none',
          clickable: false,
        })
        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))
        ItemRow({
          icon: 'mic',
          title: str.aiSpeech,
          value: str.aiSpeechOff,
          trailing: 'none',
          clickable: false,
        })
        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))
        ItemRow({
          icon: 'settings',
          title: str.aiAdvanced,
          trailing: this.advanced ? 'check' : 'chevron',
          onTap: () => {
            this.advanced = !this.advanced;
          },
        })
        if (this.advanced) {
          ForEach(ROLES, (r: string) => {
            this.modelRow(r, false)
          }, (r: string) => `mr-${r}-${this.roleValue(r)}-${this.choices(r === 'vision').length}`)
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

  @Builder
  usageGroup() {
    Column({ space: 12 }) {
      SectionHead({ title: str.aiUsage })
      Column() {
        ItemRow({
          icon: 'gauge',
          title: '最近 7 天',
          value: this.weekValue(),
          trailing: 'chevron',
          onTap: () => nav.go('/me/ai/usage'),
        })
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

  @Builder
  limitsGroup() {
    if (this.limitsData !== null) {
      Column({ space: 12 }) {
        SectionHead({ title: str.aiLimits })
        Column() {
          Row({ space: 8 }) {
            Text(str.aiConfirmAt)
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            NumStepper({
              value: this.confirmTokens(),
              min: 5000,
              max: 200000,
              step: 5000,
              format: 'tokens',
              onChange: (v: number) => this.setConfirmTokens(v),
            })
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 10, bottom: 10 })
          .alignItems(VerticalAlign.Center)

          Row()
            .width('100%')
            .height(1)
            .backgroundColor($r('app.color.line'))

          ItemRow({
            title: str.aiDaily,
            subtitle: this.dailySub(),
            trailing: 'switch',
            checked: this.dailyOn(),
            onSwitch: (on: boolean) => this.toggleDaily(on),
          })
          if (this.dailyOn()) {
            Row() {
              NumStepper({
                value: this.dailyLimit(),
                min: 10000,
                max: 2000000,
                step: 10000,
                format: 'tokens',
                onChange: (v: number) => this.setDailyTokens(v),
              })
            }
            .width('100%')
            .padding({ left: 16, right: 16, bottom: 12 })
            .justifyContent(FlexAlign.End)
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
  }

  @Builder
  addSheet() {
    if (this.adding !== '') {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.adding = '';
          })
        Column({ space: 12 }) {
          Row({ space: 8 }) {
            Text(this.addTitle())
              .fontSize(fsOf('h3'))
              .lineHeight(lhOf('h3'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            IconBtn({
              icon: 'close',
              label: str.actionClose,
              onTap: () => {
                this.adding = '';
              },
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Scroll() {
            Column() {
              ConnectFlow({
                visionOnly: this.adding === 'vision',
                onDone: () => {
                  this.adding = '';
                  data.invalidate(['providers', 'materials', 'courses']);
                },
              })
            }
            .width('100%')
          }
          .layoutWeight(1)
          .scrollBar(BarState.Off)
          .align(Alignment.Top)
        }
        .width('92%')
        .height('84%')
        .constraintSize({ maxWidth: 560 })
        .padding(16)
        .borderRadius(24)
        .backgroundColor($r('app.color.bg_raised'))
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  rekeySheet() {
    if (this.rekey !== null) {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.rekey = null;
          })
        Column({ space: 12 }) {
          Text(this.rekeyTitle())
            .fontSize(fsOf('h3'))
            .lineHeight(lhOf('h3'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
          Field({
            label: str.aiKeyLabel,
            value: this.keyInput,
            placeholder: 'sk-…',
            inputType: 'password',
            onInput: (v: string) => {
              this.keyInput = v;
            },
          })
          Btn({
            label: str.aiStep3,
            variant: 'primary',
            fill: true,
            disabled: this.keyInput.trim().length < 8,
            onTap: () => this.saveRekey(),
          })
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .padding(16)
        .borderRadius({ topLeft: 24, topRight: 24 })
        .backgroundColor($r('app.color.bg_raised'))
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  body() {
    if (this.error !== '' && this.providers.length === 0) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else {
      Column({ space: 20 }) {
        this.providersGroup()
        this.modelsGroup()
        this.usageGroup()
        this.limitsGroup()
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    Stack() {
      Column() {
        this.header()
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

      this.addSheet()
      this.rekeySheet()
    }
    .width('100%')
    .height('100%')
  }
}

@ComponentV2
export struct UsagePage {
  @Local period: string = 'week';
  @Local u: Usage | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';

  aboutToAppear(): void {
    void this.load();
  }

  async load(): Promise<void> {
    this.loading = true;
    this.error = '';
    try {
      this.u = await apiUsage(this.period);
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  setPeriod(p: string): void {
    if (this.period === p) return;
    this.period = p;
    void this.load();
  }

  periodOptions(): SegOption[] {
    return [new SegOption('week', '本周'), new SegOption('month', '本月')];
  }

  totalTokens(): number {
    const u = this.u;
    return u !== null ? u.total.tokens_in + u.total.tokens_out : 0;
  }

  bigNumber(): string {
    return `${Math.round(this.totalTokens() / 1000)}`;
  }

  costText(): string {
    const u = this.u;
    return u !== null ? `约 ${money(u.total.cost)}` : '';
  }

  rangeText(): string {
    return this.period === 'week' ? '最近 7 天' : '最近 30 天';
  }

  dailyBars(): ChartBar[] {
    const u = this.u;
    if (u === null) return [];
    const out: ChartBar[] = [];
    for (const d of u.daily) {
      out.push(new ChartBar(d.date, shortDate(d.date), d.tokens));
    }
    return out;
  }

  featureRows(): ChartRow[] {
    const u = this.u;
    if (u === null) return [];
    const out: ChartRow[] = [];
    for (const f of u.by_feature) {
      out.push(new ChartRow(f.feature, featureText(f.feature), f.tokens_in + f.tokens_out));
    }
    return out;
  }

  courseRows(): ChartRow[] {
    const u = this.u;
    if (u === null) return [];
    const out: ChartRow[] = [];
    for (const c of u.by_course) {
      out.push(new ChartRow(c.course_id, c.name, c.tokens_in + c.tokens_out));
    }
    return out;
  }

  featureItems(): TallyFeature[] {
    return this.u !== null ? this.u.by_feature : [];
  }

  courseItems(): TallyCourse[] {
    return this.u !== null ? this.u.by_course : [];
  }

  pluginItems(): TallyPlugin[] {
    return this.u !== null ? this.u.by_plugin : [];
  }

  @Builder
  content() {
    if (this.error !== '' && this.u === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load();
        },
      })
    } else if (this.loading && this.u === null) {
      Column() {
        Skeleton({ boxHeight: 240, radius: 20 })
      }
      .width('100%')
    } else if (this.u !== null) {
      Column({ space: 20 }) {
        Column({ space: 12 }) {
          Row({ space: 8 }) {
            Text(this.rangeText())
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_secondary'))
              .layoutWeight(1)
            Segmented({ options: this.periodOptions(), value: this.period, onChange: (v: string) => this.setPeriod(v) })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: 8 }) {
            Text(this.bigNumber())
              .fontSize(40)
              .lineHeight(48)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('千 token')
              .fontSize(fsOf('h3'))
              .lineHeight(lhOf('h3'))
              .fontColor($r('app.color.text_secondary'))
            Text(this.costText())
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_secondary'))
          }
          .alignItems(VerticalAlign.Bottom)

          Column() {
            Columns({ data: this.dailyBars(), format: 'tokens' })
          }
          .width('100%')
          .margin({ top: 8 })
        }
        .width('100%')
        .padding(16)
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .alignItems(HorizontalAlign.Start)

        Column({ space: 12 }) {
          SectionHead({ title: '按功能' })
          Column() {
            HBars({ rows: this.featureRows(), format: 'tokens' })
          }
          .width('100%')
          .padding(16)
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        Column({ space: 12 }) {
          SectionHead({ title: '按课程' })
          Column() {
            HBars({ rows: this.courseRows(), format: 'tokens' })
          }
          .width('100%')
          .padding(16)
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        if (this.pluginItems().length > 0) {
          Column({ space: 12 }) {
            SectionHead({ title: '按插件' })
            Column() {
              ForEach(this.pluginItems(), (p: TallyPlugin, i: number) => {
                ItemRow({
                  icon: 'plugin',
                  title: p.name,
                  value: `${tokens(p.tokens_in + p.tokens_out)} · 约 ${money(p.cost)}`,
                  trailing: 'none',
                  divider: i > 0,
                  clickable: false,
                })
              }, (p: TallyPlugin) => `up-${p.plugin_id}-${p.tokens_in}-${p.tokens_out}`)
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

        Column({ space: 12 }) {
          SectionHead({ title: '用量较大的操作' })
          Column() {
            ForEach(this.u.recent, (r: RecentUsage, i: number) => {
              ItemRow({
                title: r.label,
                subtitle: r.course_name !== null ? r.course_name : '',
                value: `${tokens(r.tokens)} · 约 ${money(r.cost)}`,
                trailing: 'none',
                divider: i > 0,
                clickable: false,
              })
            }, (r: RecentUsage) => `ur-${r.id}-${r.tokens}`)
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .clip(true)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        Text('金额按服务商公开价格估算，以服务商账单为准。')
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.meUsage,
            showBack: true,
            onBack: () => nav.go('/me/ai'),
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
            this.content()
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
