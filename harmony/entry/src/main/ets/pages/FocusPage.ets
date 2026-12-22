// 老师重点与考试形式：左“老师说的”，右“对应的知识点”；边界上的知识点虚线显示，点一下选入或移除（06 第 9 节）。
import { addFragments, course as apiCourse, deleteFragment, examFormat as apiExamFormat, focus as apiFocus, includeKp, resolveConflict, setExamFormat } from '../api/Api';
import { Conflict, Course, ExamFormat, ExamFormatInput, ExamType, Focus, Fragment, FragmentKp } from '../model/Types';
import { applyChange, breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { basisText, levelText, qtypeText, str } from '../common/Strings';
import { iconRes } from '../ui/Icons';
import { AreaField, Btn, Chip, ErrorView, fsOf, gutter, Icon, IconBtn, lhOf, Notice, PageHead, SegOption, Segmented, Skeleton, NumStepper, Tag } from '../ui/Kit';

@ComponentV2
export struct FocusPage {
  @Local course: Course | null = null;
  @Local focus: Focus | null = null;
  @Local format: ExamFormat | null = null;
  @Local draft: ExamFormat | null = null;
  @Local text: string = '';
  @Local busy: boolean = false;
  @Local selected: string | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['focus', 'course'], () => {
      void this.load(false);
    });
    void this.load(true);
  }

  aboutToDisappear(): void {
    if (this.sub >= 0) data.unsubscribe(this.sub);
  }

  cid(): string {
    const c = nav.param.cid;
    return c !== undefined ? c : '';
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      const c = await apiCourse(this.cid());
      this.course = c;
      const f = await apiFocus(this.cid());
      this.focus = f;
      const fmt = await apiExamFormat(this.cid());
      this.format = fmt;
      if (initial || this.draft === null) this.draft = fmt;
      this.applyContext();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  applyContext(): void {
    const c = this.course;
    if (c === null) return;
    const ctx = new PageContext();
    ctx.route = `/c/${this.cid()}/focus`;
    ctx.course_id = this.cid();
    ctx.chips = [new ContextChip('course_id', `${c.name} · 老师重点`)];
    ui.setContext(ctx);
  }

  fragments(): Fragment[] {
    const f = this.focus;
    return f !== null ? f.fragments : [];
  }

  conflictList(): Conflict[] {
    const f = this.focus;
    return f !== null ? f.conflicts : [];
  }

  hasJob(): boolean {
    const f = this.focus;
    return f !== null && f.job !== null;
  }

  current(): Fragment | null {
    const list = this.fragments();
    if (list.length === 0) return null;
    if (this.selected !== null) {
      for (const f of list) {
        if (f.id === this.selected) return f;
      }
    }
    return list[0];
  }

  isCurrent(f: Fragment): boolean {
    const c = this.current();
    return c !== null && c.id === f.id;
  }

  currentText(): string {
    const c = this.current();
    return c !== null ? c.text : '';
  }

  levelOf(f: Fragment): string {
    return f.kps.length > 0 ? f.kps[0].level : 'none';
  }

  sureKps(f: Fragment): FragmentKp[] {
    const out: FragmentKp[] = [];
    for (const k of f.kps) {
      if (k.certainty === 'sure') out.push(k);
    }
    return out;
  }

  maybeKps(f: Fragment): FragmentKp[] {
    const out: FragmentKp[] = [];
    for (const k of f.kps) {
      if (k.certainty === 'maybe') out.push(k);
    }
    return out;
  }

  includedCount(f: Fragment): number {
    let n = 0;
    for (const k of f.kps) {
      if (k.included) n += 1;
    }
    return n;
  }

  levelTone(level: string): string {
    if (level === 'excluded') return 'neutral';
    if (level === 'emphasized') return 'strong';
    return 'accent';
  }

  async add(): Promise<void> {
    const t = this.text.trim();
    if (t === '' || this.busy) return;
    this.busy = true;
    try {
      await addFragments(this.cid(), t);
      this.text = '';
      data.invalidate(['focus', 'course']);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  include(kpId: string, value: boolean | null): void {
    void applyChange(() => includeKp(this.cid(), kpId, value));
  }

  resolve(id: string, choice: string): void {
    void applyChange(() => resolveConflict(id, choice));
  }

  removeFragment(f: Fragment): void {
    void applyChange(() => deleteFragment(f.id));
  }

  fragmentMenu(f: Fragment): MenuElement[] {
    return [
      {
        value: str.actionDelete,
        icon: iconRes('trash'),
        action: () => this.removeFragment(f),
      },
    ];
  }

  // ---- 考试形式草稿 ----

  draftTypes(): ExamType[] {
    const d = this.draft;
    return d !== null ? d.types : [];
  }

  draftDuration(): number {
    const d = this.draft;
    return d !== null && d.duration_min !== null ? d.duration_min : 120;
  }

  draftOpen(): boolean {
    const d = this.draft;
    return d !== null && d.open_book === true;
  }

  draftBasis(): string {
    const d = this.draft;
    return d !== null ? d.basis : 'default';
  }

  totalScore(): number {
    let sum = 0;
    for (const t of this.draftTypes()) sum += t.count * t.score;
    return sum;
  }

  dirty(): boolean {
    const d = this.draft;
    const f = this.format;
    return d !== null && f !== null && JSON.stringify(d) !== JSON.stringify(f);
  }

  rebuild(types: ExamType[], duration: number, open: boolean): void {
    const d = this.draft;
    if (d === null) return;
    const next: ExamFormat = {
      types: types,
      duration_min: duration,
      open_book: open,
      basis: d.basis,
    };
    this.draft = next;
  }

  setCount(type: string, v: number): void {
    const next: ExamType[] = [];
    for (const t of this.draftTypes()) {
      if (t.type === type) next.push({ type: t.type, count: v, score: t.score });
      else next.push(t);
    }
    this.rebuild(next, this.draftDuration(), this.draftOpen());
  }

  setScore(type: string, v: number): void {
    const next: ExamType[] = [];
    for (const t of this.draftTypes()) {
      if (t.type === type) next.push({ type: t.type, count: t.count, score: v });
      else next.push(t);
    }
    this.rebuild(next, this.draftDuration(), this.draftOpen());
  }

  setDuration(v: number): void {
    this.rebuild(this.draftTypes(), v, this.draftOpen());
  }

  setOpen(v: string): void {
    this.rebuild(this.draftTypes(), this.draftDuration(), v === 'open');
  }

  resetDraft(): void {
    if (this.format !== null) this.draft = this.format;
  }

  saveFormat(): void {
    const d = this.draft;
    if (d === null) return;
    const body: ExamFormatInput = {
      types: d.types,
      duration_min: d.duration_min,
      open_book: d.open_book,
    };
    void applyChange(() => setExamFormat(this.cid(), body)).then(() => {
      void this.load(false);
    });
  }

  openOptions(): SegOption[] {
    return [new SegOption('closed', str.focusClosedBook), new SegOption('open', str.focusOpenBook)];
  }

  @Builder
  titleRow() {
    Row({ space: 8 }) {
      Icon({ name: 'flag', dim: 18, tone: 'accent' })
      Text(str.focusSaid)
        .fontSize(fsOf('h3'))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  kpChips(k: FragmentKp, maybe: boolean) {
    Row({ space: 4 }) {
      if (maybe && k.included) {
        Icon({ name: 'check', dim: 14, tone: 'accent' })
      }
      Text(k.title)
        .fontSize(fsOf('caption'))
        .fontColor(k.included ? $r('app.color.text_primary') : $r('app.color.text_tertiary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      if (!maybe) {
        IconBtn({
          icon: k.included ? 'close' : 'undo',
          btnSize: 'sm',
          bg: 'none',
          iconSize: 14,
          label: k.included ? `移除：${k.title}` : `恢复：${k.title}`,
          onTap: () => this.include(k.id, k.included ? false : null),
        })
      }
    }
    .padding({ left: 10, right: 6, top: 5, bottom: 5 })
    .borderRadius(999)
    .backgroundColor(k.included ? $r('app.color.bg_sunken') : Color.Transparent)
    .border({
      width: 1,
      color: k.included ? $r('app.color.line') : $r('app.color.line_strong'),
    })
    .borderStyle(k.included ? BorderStyle.Solid : BorderStyle.Dashed)
    .alignItems(VerticalAlign.Center)
    .onClick(() => {
      if (maybe) this.include(k.id, k.included ? false : true);
    })
  }

  @Builder
  fragmentKps(f: Fragment) {
    if (!f.found) {
      Text(str.focusNotFound)
        .fontSize(fsOf('bodySm'))
        .fontColor($r('app.color.text_tertiary'))
    } else {
      Column({ space: 12 }) {
        if (this.sureKps(f).length > 0) {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.sureKps(f), (k: FragmentKp) => {
              Row() {
                this.kpChips(k, false)
              }
              .margin({ right: 8, bottom: 8 })
            }, (k: FragmentKp) => `sure-${f.id}-${k.id}-${k.included ? '1' : '0'}-${data.version}`)
          }
          .width('100%')
        }
        if (this.maybeKps(f).length > 0) {
          Column({ space: 8 }) {
            Text(str.focusMaybe)
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_tertiary'))
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.maybeKps(f), (k: FragmentKp) => {
                Row() {
                  this.kpChips(k, true)
                }
                .margin({ right: 8, bottom: 8 })
              }, (k: FragmentKp) => `maybe-${f.id}-${k.id}-${k.included ? '1' : '0'}-${data.version}`)
            }
            .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  fragmentRow(f: Fragment) {
    Row({ space: 10 }) {
      Row()
        .width(4)
        .height(40)
        .borderRadius(2)
        .backgroundColor(this.levelOf(f) === 'excluded' ? $r('app.color.line_strong')
          : this.levelOf(f) === 'emphasized' ? $r('app.color.accent')
            : this.levelOf(f) === 'mentioned' ? $r('app.color.warning') : $r('app.color.line'))
      Column({ space: 6 }) {
        Text(`“${f.text}”`)
          .fontSize(fsOf('bodySm'))
          .lineHeight(lhOf('bodySm'))
          .fontColor($r('app.color.text_primary'))
        if (!f.found) {
          Row() {
            Tag({ text: str.focusNotFound, tone: 'warning' })
          }
        } else {
          Row({ space: 8 }) {
            if (this.levelOf(f) !== 'none') {
              Tag({ text: levelText(this.levelOf(f)), tone: this.levelTone(this.levelOf(f)) })
            }
            Text(`${this.includedCount(f)} 个知识点`)
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_tertiary'))
          }
          .alignItems(VerticalAlign.Center)
        }
        if (this.compact() && this.selected === f.id) {
          Column() {
            this.fragmentKps(f)
          }
          .width('100%')
          .padding({ top: 8 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Row() {
        IconBtn({ icon: 'more', btnSize: 'sm', bg: 'none', label: str.actionMore })
      }
      .hitTestBehavior(HitTestMode.Block)
      .bindMenu(this.fragmentMenu(f))
    }
    .width('100%')
    .padding({ left: 12, right: 6, top: 10, bottom: 10 })
    .borderRadius(16)
    .backgroundColor(!this.compact() && this.isCurrent(f) ? $r('app.color.bg_sunken') : $r('app.color.bg_surface'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(VerticalAlign.Top)
    .onClick(() => {
      this.selected = this.selected === f.id ? null : f.id;
    })
  }

  @Builder
  saidBlock() {
    Column({ space: 14 }) {
      this.titleRow()
      AreaField({
        value: this.text,
        placeholder: str.focusPlaceholder,
        minHeight: 96,
        onInput: (v: string) => {
          this.text = v;
        },
      })
      Row() {
        Btn({
          label: str.actionAddFocus,
          variant: 'primary',
          icon: 'plus',
          loading: this.busy,
          disabled: this.text.trim() === '',
          onTap: () => {
            void this.add();
          },
        })
      }
      .width('100%')
      .justifyContent(FlexAlign.End)

      if (this.hasJob()) {
        Notice({ text: '正在对应到知识点……', tone: 'info', icon: 'info' })
      }

      if (this.conflictList().length > 0) {
        ForEach(this.conflictList(), (c: Conflict) => {
          Column({ space: 8 }) {
            Row({ space: 8 }) {
              Icon({ name: 'warning', dim: 18, tone: 'warning' })
              Text(c.text)
                .fontSize(fsOf('bodySm'))
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
            }
            .width('100%')
            .alignItems(VerticalAlign.Top)
            Row({ space: 8 }) {
              Chip({
                label: str.levelExcluded,
                onTap: () => this.resolve(c.id, 'excluded'),
              })
              Chip({
                label: str.levelEmphasized,
                onTap: () => this.resolve(c.id, 'emphasized'),
              })
            }
          }
          .width('100%')
          .padding(12)
          .borderRadius(14)
          .backgroundColor($r('app.color.warning_soft'))
          .alignItems(HorizontalAlign.Start)
        }, (c: Conflict) => `cf-${c.id}-${c.choice !== null ? c.choice : ''}`)
      }

      if (this.loading && this.focus === null) {
        Skeleton({ boxHeight: 160, radius: 20 })
      } else if (this.fragments().length === 0) {
        Column({ space: 10 }) {
          Icon({ name: 'flag', dim: 24, tone: 'neutral' })
          Text(str.focusEmptySaid)
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
        }
        .width('100%')
        .padding(24)
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
      } else {
        Column({ space: 8 }) {
          ForEach(this.fragments(), (f: Fragment) => {
            this.fragmentRow(f)
          }, (f: Fragment) => `fr-${f.id}-${this.selected === f.id ? '1' : '0'}-${this.compact() ? 'c' : 'w'}`)
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  mappedBlock() {
    if (this.current() !== null) {
      Column({ space: 12 }) {
        Text(str.focusMapped)
          .fontSize(fsOf('h3'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
        Column({ space: 12 }) {
          Text(`“${this.currentText()}”`)
            .fontSize(fsOf('caption'))
            .fontColor($r('app.color.text_secondary'))
          if (this.current() !== null) {
            this.fragmentKps(this.current() as Fragment)
          }
        }
        .width('100%')
        .padding(16)
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  formatBlock() {
    Column({ space: 12 }) {
      Row({ space: 8 }) {
        Text(str.focusFormat)
          .fontSize(fsOf('h3'))
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
        Text(`${basisText(this.draftBasis())} · 共 ${this.totalScore()} 分`)
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (this.draft === null) {
        Skeleton({ boxHeight: 240, radius: 20 })
      } else {
        Column() {
          ForEach(this.draftTypes(), (t: ExamType, i: number) => {
            Row({ space: 6 }) {
              Text(qtypeText(t.type))
                .fontSize(fsOf('body'))
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              NumStepper({
                value: t.count,
                min: 0,
                max: 30,
                step: 1,
                onChange: (v: number) => this.setCount(t.type, v),
              })
              Text('道')
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.text_secondary'))
              NumStepper({
                value: t.score,
                min: 1,
                max: 30,
                step: 1,
                onChange: (v: number) => this.setScore(t.type, v),
              })
              Text('分')
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.text_secondary'))
            }
            .width('100%')
            .padding({ left: 16, right: 12, top: 8, bottom: 8 })
            .alignItems(VerticalAlign.Center)
            .border({ width: { top: i > 0 ? 1 : 0 }, color: $r('app.color.line') })
          }, (t: ExamType) => `df-${t.type}-${t.count}-${t.score}`)

          Row({ space: 6 }) {
            Text(str.focusDuration)
              .fontSize(fsOf('body'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            NumStepper({
              value: this.draftDuration(),
              min: 30,
              max: 240,
              step: 10,
              format: 'duration',
              onChange: (v: number) => this.setDuration(v),
            })
          }
          .width('100%')
          .padding({ left: 16, right: 12, top: 8, bottom: 8 })
          .alignItems(VerticalAlign.Center)
          .border({ width: { top: 1 }, color: $r('app.color.line') })

          Row({ space: 6 }) {
            Text('形式')
              .fontSize(fsOf('body'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            Segmented({
              options: this.openOptions(),
              value: this.draftOpen() ? 'open' : 'closed',
              onChange: (v: string) => this.setOpen(v),
            })
          }
          .width('100%')
          .padding({ left: 16, right: 12, top: 8, bottom: 8 })
          .alignItems(VerticalAlign.Center)
          .border({ width: { top: 1 }, color: $r('app.color.line') })
        }
        .width('100%')
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .clip(true)

        if (this.dirty()) {
          Row({ space: 8 }) {
            Btn({
              label: str.actionCancel,
              variant: 'neutral',
              onTap: () => this.resetDraft(),
            })
            Btn({
              label: str.actionSave,
              variant: 'primary',
              onTap: () => this.saveFormat(),
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.End)
        }
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  content() {
    if (this.error !== '' && this.focus === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.compact()) {
      Column({ space: 32 }) {
        this.saidBlock()
        this.formatBlock()
      }
      .width('100%')
    } else {
      Column({ space: 32 }) {
        Row({ space: 24 }) {
          Column() {
            this.saidBlock()
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          Column() {
            this.mappedBlock()
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)
        this.formatBlock()
      }
      .width('100%')
    }
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.focusTitle,
            sub: this.course !== null ? this.course.name : '',
            showBack: true,
            onBack: () => nav.go(`/c/${this.cid()}`),
          })
        }
        .width('100%')
        .constraintSize({ maxWidth: 1120 })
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
          .constraintSize({ maxWidth: 1120 })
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
