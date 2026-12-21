// 欢迎、登录（验证码 / 扫码）与首次引导（移植自 client/src/pages/WelcomePage.tsx、LoginPage.tsx、features/auth/LoginForm.tsx、QrPattern.tsx、OnboardingPage.tsx）。
import { ApiError, Json } from '../../api/Http';
import { guest as apiGuest, login as apiLogin, qr as apiQr, qrStatus as apiQrStatus, sms as apiSms, updateMe } from '../../api/Api';
import { OnboardingState, QrTicket, Tokens } from '../../model/Types';
import { breakpoint, data, errorText, isCompactBp, nav, session, ui } from '../../store/Stores';
import { deviceInfo } from '../Start';
import { str } from '../../common/Strings';
import { legalText } from '../../common/Legal';
import { alertDialog } from '../../ui/Dialogs';
import { Btn, Field, fsOf, gutter, IconBtn, lhOf, SegOption, Segmented } from '../../ui/Kit';
import { Logo } from '../../ui/Logo';
import { ConnectFlow } from '../ai/ConnectFlow';

// ---------- 扫码图案 ----------

const QR_N = 25;
const ROWS25: number[] = [
  0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24,
];

function imul32(a: number, b: number): number {
  const ah = (a >>> 16) & 0xffff;
  const al = a & 0xffff;
  const bh = (b >>> 16) & 0xffff;
  const bl = b & 0xffff;
  return (((al * bl) + ((((ah * bl + al * bh) << 16) >>> 0))) | 0);
}

function inFinder(x: number, y: number): boolean {
  return (x < 7 && y < 7) || (x >= QR_N - 7 && y < 7) || (x < 7 && y >= QR_N - 7);
}

function finderOn(x: number, y: number): boolean {
  let ex = 0;
  let ey = 0;
  if (x >= QR_N - 7 && y < 7) ex = QR_N - 7;
  else if (x < 7 && y >= QR_N - 7) ey = QR_N - 7;
  const dx = x - ex;
  const dy = y - ey;
  if (dx === 0 || dx === 6 || dy === 0 || dy === 6) return true;
  return dx >= 2 && dx <= 4 && dy >= 2 && dy <= 4;
}

function qrBits(seed: string): boolean[] {
  let h = 2166136261 | 0;
  for (let i = 0; i < seed.length; i += 1) {
    h = imul32(h ^ seed.charCodeAt(i), 16777619);
  }
  const rand = (): number => {
    h = h ^ ((h << 13) | 0);
    h = h ^ (h >>> 17);
    h = h ^ ((h << 5) | 0);
    return ((h >>> 0) % 1000) / 1000;
  };
  const bits: boolean[] = [];
  for (let y = 0; y < QR_N; y += 1) {
    for (let x = 0; x < QR_N; x += 1) {
      if (inFinder(x, y)) bits.push(finderOn(x, y));
      else bits.push(rand() > 0.52);
    }
  }
  return bits;
}

/** 按内容生成稳定的点阵图案（演示版扫码图，与 Web 端同一算法） */
@ComponentV2
export struct QrPattern {
  @Param seed: string = '';
  @Param dim: number = 184;
  @Local bits: boolean[] = [];

  aboutToAppear(): void {
    this.bits = qrBits(this.seed);
  }

  cell(): number {
    return this.dim / QR_N;
  }

  on(x: number, y: number): boolean {
    const i = y * QR_N + x;
    return i < this.bits.length && this.bits[i];
  }

  build() {
    Column() {
      ForEach(ROWS25, (y: number) => {
        Row() {
          ForEach(ROWS25, (x: number) => {
            Row()
              .width(this.cell())
              .height(this.cell())
              .backgroundColor(this.on(x, y) ? '#000000' : Color.Transparent)
          }, (x: number) => `${y}-${x}-${this.on(x, y) ? 1 : 0}`)
        }
        .height(this.cell())
      }, (y: number) => `row-${y}-${this.seed}`)
    }
    .width(this.dim)
    .height(this.dim)
    .backgroundColor(Color.White)
    .accessibilityText('登录二维码')
  }
}

// ---------- 欢迎 ----------

@ComponentV2
export struct WelcomeView {
  @Event onStart: () => void = () => {};
  @Local busy: boolean = false;

  async sample(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const tokens = await apiGuest(deviceInfo());
      session.signIn(tokens);
    } catch (e) {
      ui.toast('暂时进不去，请重试', 'danger');
    } finally {
      this.busy = false;
    }
  }

  build() {
    Column() {
      Row().layoutWeight(1)

      Column({ space: 10 }) {
        Logo({ dim: 56 })
        Text(str.appName)
          .fontSize(fsOf('display'))
          .lineHeight(lhOf('display'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Text(str.appIntro)
          .fontSize(fsOf('body'))
          .lineHeight(lhOf('body'))
          .fontColor($r('app.color.text_secondary'))
          .textAlign(TextAlign.Center)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)

      Row().layoutWeight(1)

      Column({ space: 12 }) {
        Btn({ label: str.authStart, variant: 'primary', btnSize: 'lg', fill: true, onTap: () => this.onStart() })
        Btn({ label: str.authSample, variant: 'text', btnSize: 'lg', loading: this.busy, onTap: () => { void this.sample(); } })
        Text(str.appSlogan)
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
          .margin({ top: 4 })
      }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 24, bottom: 32 })
    .backgroundColor($r('app.color.bg_page'))
    .alignItems(HorizontalAlign.Center)
  }
}

// ---------- 验证码登录 ----------

@ComponentV2
struct CodeLogin {
  @Event onDone: (tokens: Tokens) => void = (tokens: Tokens) => {};

  @Local phone: string = '';
  @Local code: string = '';
  @Local agree: boolean = false;
  @Local agreeHint: boolean = false;
  @Local cooldown: number = 0;
  @Local devCode: string = '';
  @Local error: string = '';
  @Local busy: boolean = false;
  private timer = -1;

  aboutToDisappear(): void {
    this.stopTimer();
  }

  stopTimer(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  startCooldown(sec: number): void {
    this.stopTimer();
    this.cooldown = sec;
    this.timer = setInterval(() => {
      if (this.cooldown <= 1) {
        this.cooldown = 0;
        this.stopTimer();
      } else {
        this.cooldown -= 1;
      }
    }, 1000);
  }

  valid(): boolean {
    if (this.phone.length !== 11) return false;
    return this.phone.charAt(0) === '1';
  }

  onPhone(v: string): void {
    const digits = v.replace(/\D/g, '');
    this.phone = digits.slice(0, 11);
  }

  onCode(v: string): void {
    const digits = v.replace(/\D/g, '');
    this.code = digits.slice(0, 6);
    if (this.code.length === 6) void this.login(this.code);
  }

  async send(): Promise<void> {
    if (!this.valid() || this.cooldown > 0) return;
    this.error = '';
    try {
      const r = await apiSms(this.phone);
      this.startCooldown(r.cooldown_sec);
      this.devCode = r.dev_code !== null ? r.dev_code : '';
    } catch (e) {
      this.error = e instanceof ApiError ? e.message : '验证码没有发出去，请重试';
    }
  }

  async login(value: string): Promise<void> {
    // 没勾协议时提示勾选，而不是拒绝（05 第 2.1 节）
    if (!this.agree) {
      this.agreeHint = true;
      return;
    }
    if (!this.valid() || value.length !== 6 || this.busy) return;
    this.busy = true;
    this.error = '';
    try {
      const tokens = await apiLogin(this.phone, value, deviceInfo());
      session.signIn(tokens);
      this.onDone(tokens);
    } catch (e) {
      this.error = e instanceof ApiError ? e.message : '登录没有成功，请重试';
      this.code = '';
    } finally {
      this.busy = false;
    }
  }

  showLegal(id: string, title: string): void {
    alertDialog(this.getUIContext(), title, legalText(id));
  }

  build() {
    Column({ space: 16 }) {
      Row({ space: 8 }) {
        Column() {
          Field({
            label: str.authPhone,
            value: this.phone,
            placeholder: str.authPhone,
            inputType: 'phone',
            maxLength: 11,
            onInput: (v: string) => this.onPhone(v),
          })
        }
        .layoutWeight(1)

        Btn({
          label: this.cooldown > 0 ? str.resend(this.cooldown) : str.authGetCode,
          variant: 'text',
          btnSize: 'sm',
          disabled: !this.valid() || this.cooldown > 0,
          onTap: () => {
            void this.send();
          },
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Bottom)

      Field({
        label: str.authCode,
        value: this.code,
        placeholder: str.authCode,
        inputType: 'code',
        maxLength: 6,
        error: this.error,
        onInput: (v: string) => this.onCode(v),
      })

      if (this.devCode !== '') {
        Text(str.devCode(this.devCode))
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
          .width('100%')
      }

      Column({ space: 4 }) {
        Row({ space: 6 }) {
          Checkbox()
            .select(this.agree)
            .selectedColor($r('app.color.accent'))
            .width(20)
            .height(20)
            .onChange((on: boolean) => {
              this.agree = on;
              if (on) this.agreeHint = false;
            })
          Text(str.authAgree)
            .fontSize(fsOf('bodySm'))
            .lineHeight(lhOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
          Text(str.authTerms)
            .fontSize(fsOf('bodySm'))
            .lineHeight(lhOf('bodySm'))
            .fontColor($r('app.color.accent'))
            .onClick(() => this.showLegal('terms', '用户协议'))
          Text('和')
            .fontSize(fsOf('bodySm'))
            .lineHeight(lhOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
          Text(str.authPrivacy)
            .fontSize(fsOf('bodySm'))
            .lineHeight(lhOf('bodySm'))
            .fontColor($r('app.color.accent'))
            .onClick(() => this.showLegal('privacy', '隐私政策'))
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        if (this.agreeHint && !this.agree) {
          Text(str.authAgreeFirst)
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.danger'))
            .width('100%')
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Btn({
        label: str.actionLogin,
        variant: 'primary',
        btnSize: 'lg',
        fill: true,
        loading: this.busy,
        disabled: !this.valid() || this.code.length !== 6,
        onTap: () => {
          void this.login(this.code);
        },
      })
    }
    .width('100%')
  }
}

// ---------- 扫码登录 ----------

@ComponentV2
struct QrLogin {
  @Event onDone: (tokens: Tokens) => void = (tokens: Tokens) => {};

  @Local ticket: QrTicket | null = null;
  @Local status: string = 'waiting';
  private poll = -1;

  aboutToAppear(): void {
    void this.loadTicket();
  }

  aboutToDisappear(): void {
    this.stopPoll();
  }

  stopPoll(): void {
    if (this.poll >= 0) {
      clearInterval(this.poll);
      this.poll = -1;
    }
  }

  async loadTicket(): Promise<void> {
    this.stopPoll();
    this.status = 'waiting';
    this.ticket = null;
    try {
      const t = await apiQr(deviceInfo());
      this.ticket = t;
      this.startPoll();
    } catch (e) {
      // 拿不到票据时停在等待文案，可点刷新重试
    }
  }

  startPoll(): void {
    this.stopPoll();
    this.poll = setInterval(() => {
      void this.tick();
    }, 1500);
  }

  async tick(): Promise<void> {
    const t = this.ticket;
    if (t === null || this.status === 'expired' || this.status === 'confirmed') {
      this.stopPoll();
      return;
    }
    try {
      const r = await apiQrStatus(t.id);
      this.status = r.status;
      if (r.status === 'confirmed' && r.tokens !== null) {
        this.stopPoll();
        session.signIn(r.tokens);
        this.onDone(r.tokens);
      } else if (r.status === 'expired') {
        this.stopPoll();
      }
    } catch (e) {
      // 网络抖动，下一轮再试
    }
  }

  payload(): string {
    const t = this.ticket;
    return t === null ? '' : t.payload;
  }

  hasTicket(): boolean {
    return this.ticket !== null;
  }

  build() {
    Column({ space: 16 }) {
      Stack({ alignContent: Alignment.Center }) {
        if (this.hasTicket()) {
          QrPattern({ seed: this.payload(), dim: 184 })
        } else {
          Row().width(184).height(184)
        }
      }
      .padding(16)
      .borderRadius(20)
      .backgroundColor(Color.White)
      .opacity(this.status === 'expired' ? 0.3 : 1)

      Text(this.status === 'scanned' ? str.authQrScanned : (this.status === 'expired' ? str.authQrExpired : str.authQrWaiting))
        .fontSize(fsOf('body'))
        .lineHeight(lhOf('body'))
        .fontColor(this.status === 'scanned' ? $r('app.color.accent') : $r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)

      if (this.status === 'expired') {
        Btn({
          label: str.authRefreshQr,
          variant: 'secondary',
          icon: 'retry',
          onTap: () => {
            void this.loadTicket();
          },
        })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }
}

// ---------- 登录表单（验证码 / 扫码） ----------

@ComponentV2
export struct LoginForm {
  @Event onDone: (tokens: Tokens) => void = (tokens: Tokens) => {};
  @Local tab: string = 'code';

  build() {
    Column({ space: 24 }) {
      if (!isCompactBp(breakpoint.bp)) {
        Segmented({
          options: [new SegOption('code', str.authCodeLogin), new SegOption('qr', str.authQr)],
          value: this.tab,
          onChange: (v: string) => {
            this.tab = v;
          },
        })
      }
      if (this.tab === 'code' || isCompactBp(breakpoint.bp)) {
        CodeLogin({
          onDone: (tokens: Tokens) => {
            this.onDone(tokens);
          },
        })
      } else {
        QrLogin({
          onDone: (tokens: Tokens) => {
            this.onDone(tokens);
          },
        })
      }
    }
    .width('100%')
  }
}

// ---------- 登录页（含返回欢迎） ----------

@ComponentV2
export struct LoginView {
  @Event onBack: () => void = () => {};
  @Event onDone: (tokens: Tokens) => void = (tokens: Tokens) => {};

  build() {
    Column() {
      Row().layoutWeight(1)

      Column({ space: 24 }) {
        Row({ space: 8 }) {
          IconBtn({ icon: 'back', label: str.actionBack, onTap: () => this.onBack() })
          Logo({ dim: 24 })
          Text(`${str.actionLogin}${str.appName}`)
            .fontSize(fsOf('h2'))
            .lineHeight(lhOf('h2'))
            .fontWeight(FontWeight.Medium)
            .fontColor($r('app.color.text_primary'))
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        LoginForm({
          onDone: (tokens: Tokens) => {
            this.onDone(tokens);
          },
        })
      }
      .width('100%')
      .constraintSize({ maxWidth: 420 })

      Row().layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .padding({ left: 24, right: 24, top: 16, bottom: 24 })
    .backgroundColor($r('app.color.bg_page'))
    .alignItems(HorizontalAlign.Center)
  }
}

// ---------- 首次引导（连接 AI → 建第一门课） ----------

@ComponentV2
export struct OnboardingLayer {
  @Local step: number = 1;
  @Local busy: boolean = false;

  async mark(ai: string | null, course: string | null): Promise<boolean> {
    const u = session.user;
    if (u === null) return false;
    const next: OnboardingState = {
      ai: ai !== null ? ai : u.onboarding.ai,
      course: course !== null ? course : u.onboarding.course,
    };
    const patch: Json = {};
    patch['onboarding'] = next;
    try {
      const user = await updateMe(patch);
      session.setUser(user);
      data.invalidate(['me']);
      return true;
    } catch (e) {
      ui.toast(errorText(e), 'danger');
      return false;
    }
  }

  async skipAi(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    const ok = await this.mark('skipped', null);
    this.busy = false;
    if (ok) this.step = 2;
  }

  async skipAll(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    const u = session.user;
    const ai = u !== null && u.onboarding.ai !== null ? u.onboarding.ai : 'skipped';
    const ok = await this.mark(ai, 'skipped');
    this.busy = false;
    if (ok) nav.resetHome();
  }

  connectDone(): void {
    data.invalidate(['providers', 'materials', 'courses', 'today', 'threads']);
    this.step = 2;
  }

  @Builder
  dots() {
    Row({ space: 6 }) {
      ForEach([1, 2], (n: number) => {
        Row()
          .width(n === this.step ? 18 : 8)
          .height(6)
          .borderRadius(3)
          .backgroundColor(n <= this.step ? $r('app.color.accent') : $r('app.color.bg_sunken'))
      }, (n: number) => `ob-${n}-${this.step}`)
    }
    .accessibilityText(`第 ${this.step} 步，共 2 步`)
  }

  @Builder
  stepOne() {
    Column({ space: 24 }) {
      Column({ space: 8 }) {
        Text(str.onboardingConnect)
          .fontSize(fsOf('h1'))
          .lineHeight(lhOf('h1'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Text('满格用你自己的模型整理资料、出题和讲解。')
          .fontSize(fsOf('body'))
          .lineHeight(lhOf('body'))
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      ConnectFlow({ onDone: () => this.connectDone() })

      Row() {
        Btn({ label: str.onboardingSkip, variant: 'text', loading: this.busy, onTap: () => { void this.skipAi(); } })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  stepTwo() {
    Column({ space: 24 }) {
      Column({ space: 8 }) {
        Text(str.onboardingFirstCourse)
          .fontSize(fsOf('h1'))
          .lineHeight(lhOf('h1'))
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Text('课程名、考试日期、资料和老师说的重点，一屏一问。')
          .fontSize(fsOf('body'))
          .lineHeight(lhOf('body'))
          .fontColor($r('app.color.text_secondary'))
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Btn({
        label: str.actionAddCourse,
        variant: 'primary',
        btnSize: 'lg',
        icon: 'plus',
        fill: true,
        onTap: () => nav.go('/courses/new?first=1'),
      })
      Btn({ label: str.onboardingSkipAll, variant: 'text', loading: this.busy, onTap: () => { void this.skipAll(); } })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Column() {
      Row() {
        Row().width(80)
        Row() {
          this.dots()
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        Btn({ label: str.onboardingSkipAll, variant: 'text', btnSize: 'sm', loading: this.busy, onTap: () => { void this.skipAll(); } })
      }
      .width('100%')
      .padding({ left: gutter(), right: gutter(), top: 12, bottom: 4 })
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Row() {
          Column() {
            if (this.step === 1) {
              this.stepOne()
            } else {
              this.stepTwo()
            }
          }
          .width('100%')
          .constraintSize({ maxWidth: 560 })
          .padding({ top: 24, bottom: 48 })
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
