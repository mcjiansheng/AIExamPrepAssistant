// 连接 AI：选服务商 → 填密钥 → 检查连接（移植自 client/src/features/ai/ConnectFlow.tsx，04 第 2.1 节）。
// 首次引导、设置页、当场连接三处共用。
import { ApiError, Json } from '../../api/Http';
import { addProvider, checkProvider, presets as apiPresets, removeProvider } from '../../api/Api';
import { CheckResult, CheckStep, Preset } from '../../model/Types';
import { data } from '../../store/Stores';
import { str, checkText } from '../../common/Strings';
import { Btn, Field, fsOf, Icon, IconBtn, lhOf, Skeleton } from '../../ui/Kit';

@ComponentV2
export struct ConnectFlow {
  @Param visionOnly: boolean = false;
  @Event onDone: () => void = () => {};

  @Local presets: Preset[] = [];
  @Local loaded: boolean = false;
  @Local step: number = 1;
  @Local preset: Preset | null = null;
  @Local customMode: boolean = false;
  @Local more: boolean = false;
  @Local draftKey: string = '';
  @Local show: boolean = false;
  @Local cName: string = '';
  @Local cBase: string = '';
  @Local cModel: string = '';
  @Local error: string = '';
  @Local busy: boolean = false;
  @Local result: CheckResult | null = null;
  @Local revealed: number = 0;
  @Local helpOpen: boolean = false;
  private revealTimer = -1;

  aboutToAppear(): void {
    void this.loadPresets();
  }

  aboutToDisappear(): void {
    this.stopReveal();
  }

  async loadPresets(): Promise<void> {
    try {
      const list = await apiPresets();
      const out: Preset[] = [];
      for (const p of list) {
        if (!this.visionOnly) {
          out.push(p);
        } else {
          for (const m of p.models) {
            if (m.vision) {
              out.push(p);
              break;
            }
          }
        }
      }
      this.presets = out;
    } catch (e) {
      this.presets = [];
    }
    this.loaded = true;
  }

  list(): Preset[] {
    return this.presets;
  }

  shown(): Preset[] {
    if (this.more) return this.presets;
    return this.presets.slice(0, 4);
  }

  name(): string {
    if (this.customMode) return this.cName !== '' ? this.cName : '自定义服务商';
    const p = this.preset;
    return p === null ? '' : p.name;
  }

  canCheck(): boolean {
    if (this.draftKey.trim().length < 8) return false;
    if (this.customMode && this.cBase.trim() === '') return false;
    return true;
  }

  allRevealed(): boolean {
    const r = this.result;
    if (r === null) return false;
    return this.revealed >= r.steps.length;
  }

  revealedSteps(): CheckStep[] {
    const r = this.result;
    if (r === null) return [];
    return r.steps.slice(0, this.revealed);
  }

  keySteps(): string[] {
    const p = this.preset;
    return p === null ? [] : p.key_steps;
  }

  keyUrl(): string {
    const p = this.preset;
    return p === null ? '' : p.key_url;
  }

  pickPreset(p: Preset): void {
    this.preset = p;
    this.customMode = false;
    this.error = '';
    this.step = 2;
  }

  pickCustom(): void {
    this.preset = null;
    this.customMode = true;
    this.error = '';
    this.step = 2;
  }

  stopReveal(): void {
    if (this.revealTimer >= 0) {
      clearInterval(this.revealTimer);
      this.revealTimer = -1;
    }
  }

  startReveal(): void {
    this.stopReveal();
    this.revealTimer = setInterval(() => {
      const r = this.result;
      if (r === null || this.revealed >= r.steps.length) {
        this.stopReveal();
        return;
      }
      this.revealed += 1;
    }, 380);
  }

  async check(): Promise<void> {
    if (this.busy || !this.canCheck()) return;
    this.busy = true;
    this.error = '';
    try {
      const body: Json = {};
      if (this.customMode) {
        body['name'] = this.cName !== '' ? this.cName : '自定义服务商';
        body['protocol'] = 'openai';
        body['base_url'] = this.cBase.trim();
        body['key'] = this.draftKey.trim();
        if (this.cModel.trim() !== '') body['model'] = this.cModel.trim();
      } else {
        const p = this.preset;
        if (p === null) {
          this.busy = false;
          return;
        }
        body['preset_id'] = p.id;
        body['key'] = this.draftKey.trim();
      }
      const conn = await addProvider(body);
      data.invalidate(['providers']);
      this.step = 3;
      this.result = null;
      this.revealed = 0;
      const r = await checkProvider(conn.id);
      data.invalidate(['providers']);
      const first = r.steps.length > 0 ? r.steps[0] : null;
      if (first === null || !first.ok) {
        try {
          await removeProvider(conn.id);
        } catch (e) {
          // 回滚失败不遮挡原错误
        }
        data.invalidate(['providers']);
        this.step = 2;
        this.error = first !== null && first.message !== null && first.message !== '' ? first.message : '连接没有成功';
      } else {
        this.result = r;
        this.startReveal();
      }
    } catch (e) {
      this.step = 2;
      this.error = e instanceof ApiError ? e.message : '连接没有成功，请检查密钥';
    } finally {
      this.busy = false;
    }
  }

  @Builder
  dots() {
    Row({ space: 6 }) {
      ForEach([1, 2, 3], (n: number) => {
        Row()
          .width(n === this.step ? 18 : 8)
          .height(6)
          .borderRadius(3)
          .backgroundColor(n <= this.step ? $r('app.color.accent') : $r('app.color.bg_sunken'))
      }, (n: number) => `dot-${n}-${this.step}`)
    }
    .accessibilityText(`第 ${this.step} 步，共 3 步`)
  }

  @Builder
  stepOne() {
    Column({ space: 16 }) {
      Text(str.aiStep1)
        .fontSize(fsOf('h2'))
        .lineHeight(lhOf('h2'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))

      if (!this.loaded) {
        Column({ space: 12 }) {
          Skeleton({ boxHeight: 84, radius: 16 })
          Skeleton({ boxHeight: 84, radius: 16 })
        }
        .width('100%')
      } else {
        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(this.shown(), (p: Preset) => {
            Column({ space: 4 }) {
              Row({ space: 8 }) {
                Text(p.name)
                  .fontSize(fsOf('h3'))
                  .lineHeight(lhOf('h3'))
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Text('¥'.repeat(Math.max(1, p.price_tier)))
                  .fontSize(fsOf('caption'))
                  .lineHeight(lhOf('caption'))
                  .fontColor($r('app.color.accent'))
                  .accessibilityText(`价格${str.priceTierLabel(p.price_tier)}`)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)

              Text(p.tagline)
                .fontSize(fsOf('bodySm'))
                .lineHeight(lhOf('bodySm'))
                .fontColor($r('app.color.text_secondary'))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
            .width('100%')
            .padding(16)
            .borderRadius(16)
            .backgroundColor($r('app.color.bg_sunken'))
            .alignItems(HorizontalAlign.Start)
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.98 })
            .accessibilityText(p.name)
            .onClick(() => this.pickPreset(p))
          }, (p: Preset) => p.id)
        }
        .width('100%')
      }

      Flex({ wrap: FlexWrap.Wrap }) {
        if (!this.more && this.list().length > 4) {
          Row() {
            Btn({ label: str.aiMore, variant: 'text', btnSize: 'sm', icon: 'chevronDown', onTap: () => { this.more = true; } })
          }
          .margin({ right: 8, bottom: 4 })
        }
        if (!this.visionOnly) {
          Row() {
            Btn({ label: str.aiCustom, variant: 'text', btnSize: 'sm', icon: 'link', onTap: () => this.pickCustom() })
          }
          .margin({ right: 8, bottom: 4 })
        }
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  stepTwo() {
    Column({ space: 16 }) {
      Row({ space: 4 }) {
        IconBtn({ icon: 'back', btnSize: 'sm', label: str.actionBack, onTap: () => { this.step = 1; this.error = ''; } })
        Text(this.name())
          .fontSize(fsOf('h2'))
          .lineHeight(lhOf('h2'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.customMode) {
        Field({
          label: str.aiName,
          value: this.cName,
          placeholder: '例如：学校的模型服务',
          onInput: (v: string) => { this.cName = v; },
        })
        Field({
          label: str.aiBaseUrl,
          value: this.cBase,
          placeholder: 'https://api.example.com/v1',
          note: '填根地址会自动拼接 /chat/completions；以 # 结尾表示完整地址',
          onInput: (v: string) => { this.cBase = v; },
        })
        Field({
          label: str.aiModelName,
          value: this.cModel,
          placeholder: '可留空，检查时自动拉取',
          onInput: (v: string) => { this.cModel = v; },
        })
      }

      Field({
        label: str.aiKeyLabel,
        value: this.draftKey,
        placeholder: 'sk-…',
        inputType: this.show ? 'text' : 'password',
        error: this.error,
        onInput: (v: string) => { this.draftKey = v; },
        onSubmit: () => {
          if (this.canCheck()) void this.check();
        },
      })

      Row() {
        Btn({
          label: this.show ? '隐藏密钥' : '显示密钥',
          variant: 'text',
          btnSize: 'sm',
          icon: this.show ? 'eyeOff' : 'eye',
          onTap: () => { this.show = !this.show; },
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)

      if (!this.customMode && this.preset !== null) {
        Column({ space: 8 }) {
          Row() {
            Btn({
              label: str.aiKeyHelp,
              variant: 'text',
              btnSize: 'sm',
              icon: this.helpOpen ? 'chevronUp' : 'chevronDown',
              onTap: () => { this.helpOpen = !this.helpOpen; },
            })
          }
          .width('100%')

          if (this.helpOpen) {
            Column({ space: 8 }) {
              ForEach(this.keySteps(), (stepText: string, i: number) => {
                Row({ space: 8 }) {
                  Text(`${i + 1}`)
                    .fontSize(fsOf('caption'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.on_accent'))
                    .textAlign(TextAlign.Center)
                    .width(20)
                    .height(20)
                    .borderRadius(10)
                    .backgroundColor($r('app.color.accent'))
                  Text(stepText)
                    .fontSize(fsOf('bodySm'))
                    .lineHeight(lhOf('bodySm'))
                    .fontColor($r('app.color.text_primary'))
                    .layoutWeight(1)
                }
                .width('100%')
                .alignItems(VerticalAlign.Top)
              }, (stepText: string, i: number) => `ks-${i}-${stepText}`)

              Text(`打开 ${this.name()} 控制台：${this.keyUrl()}`)
                .fontSize(fsOf('bodySm'))
                .lineHeight(lhOf('bodySm'))
                .fontColor($r('app.color.accent'))
                .copyOption(CopyOptions.LocalDevice)
                .width('100%')
            }
            .width('100%')
            .padding(12)
            .borderRadius(12)
            .backgroundColor($r('app.color.bg_sunken'))
            .alignItems(HorizontalAlign.Start)
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }

      Row({ space: 8 }) {
        Icon({ name: 'shield', dim: 16, tone: 'tertiary' })
        Text(str.aiPrivacy)
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
          .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Btn({
        label: str.aiStep3,
        variant: 'primary',
        btnSize: 'lg',
        fill: true,
        loading: this.busy,
        disabled: !this.canCheck(),
        onTap: () => {
          void this.check();
        },
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  stepThree() {
    Column({ space: 16 }) {
      Text(this.allRevealed() ? str.connected(this.name()) : str.aiChecking)
        .fontSize(fsOf('h2'))
        .lineHeight(lhOf('h2'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))

      if (this.result !== null) {
        Column({ space: 12 }) {
          ForEach(this.revealedSteps(), (st: CheckStep) => {
            Row({ space: 10 }) {
              Icon({ name: st.ok ? 'checkCircle' : 'wrongCircle', dim: 20, tone: st.ok ? 'success' : 'tertiary' })
              Column({ space: 2 }) {
                Text(checkText(st.id))
                  .fontSize(fsOf('body'))
                  .lineHeight(lhOf('body'))
                  .fontColor($r('app.color.text_primary'))
                if (st.message !== null && st.message !== '') {
                  Text(st.message)
                    .fontSize(fsOf('caption'))
                    .lineHeight(lhOf('caption'))
                    .fontColor($r('app.color.text_secondary'))
                }
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
          }, (st: CheckStep) => `${st.id}-${st.ok ? 1 : 0}`)
        }
        .width('100%')
      }

      if (!this.allRevealed()) {
        Row({ space: 10 }) {
          LoadingProgress()
            .width(20)
            .height(20)
            .color($r('app.color.accent'))
          Text(str.aiChecking)
            .fontSize(fsOf('body'))
            .lineHeight(lhOf('body'))
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }

      if (this.allRevealed()) {
        Btn({
          label: str.actionDone,
          variant: 'primary',
          btnSize: 'lg',
          fill: true,
          onTap: () => this.onDone(),
        })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: 24 }) {
      this.dots()
      if (this.step === 1) {
        this.stepOne()
      } else if (this.step === 2) {
        this.stepTwo()
      } else {
        this.stepThree()
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

