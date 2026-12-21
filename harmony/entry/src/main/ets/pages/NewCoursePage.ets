// 新建课程引导：一屏一问，每步立即保存，任何一步都能“稍后再说”；整理在后台进行。
import { common } from '@kit.AbilityKit';
import { addFragments, course as apiCourse, createCourse, examFormat as apiExamFormat, PickedFile, setExamFormat, updateCourse, updateMe, uploadMaterial } from '../api/Api';
import { Json } from '../api/Http';
import { Course, ExamFormat, ExamFormatInput, ExamType, Task } from '../model/Types';
import { breakpoint, data, errorText, isCompactBp, nav, session, ui } from '../store/Stores';
import { duration } from '../common/Format';
import { qtypeText, str } from '../common/Strings';
import { confirmIngest } from '../features/course/CourseParts';
import { pickDocuments, pickPhotos } from '../features/materials/Pick';
import { AreaField, Btn, Chip, Field, fsOf, gutter, Icon, IconBtn, lhOf, Skeleton, NumStepper } from '../ui/Kit';
import { MapSkeleton } from '../ui/KnowledgeMap';

@ComponentV2
export struct NewCoursePage {
  @Local step: number = 1;
  @Local course: Course | null = null;
  @Local name: string = '';
  @Local date: string = '';
  @Local files: string[] = [];
  @Local focus: string = '';
  @Local types: ExamType[] = [];
  @Local typesLoaded: boolean = false;
  @Local formatMeta: ExamFormat | null = null;
  @Local cap: number = 0;
  @Local busy: boolean = false;

  steps(): number[] {
    return [1, 2, 3, 4, 5, 6];
  }

  caps(): number[] {
    return [30, 45, 60, 90, 120];
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  goStep(n: number): void {
    this.step = n;
    if (n === 4) void this.loadFormat();
  }

  async loadFormat(): Promise<void> {
    const c = this.course;
    if (c === null || this.typesLoaded) return;
    try {
      const f = await apiExamFormat(c.id);
      this.formatMeta = f;
      this.types = f.types.slice();
      this.typesLoaded = true;
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  async guard(fn: () => Promise<void>): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await fn();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  async doCreate(): Promise<void> {
    await this.guard(async () => {
      const c = await createCourse({ 'name': this.name.trim(), 'exam_date': this.date !== '' ? this.date : null });
      this.course = c;
      data.invalidate(['courses', 'threads']);
      const user = session.user;
      if (user !== null && user.onboarding.course !== 'done') {
        const onb: Record<string, Object | null> = { 'ai': user.onboarding.ai, 'course': 'done' };
        const patch: Json = { 'onboarding': onb };
        const next = await updateMe(patch);
        session.setUser(next);
      }
      this.goStep(2);
    });
  }

  async upload(source: string): Promise<void> {
    const c = this.course;
    if (c === null) return;
    const ctx = getContext(this) as common.UIAbilityContext;
    let picked: PickedFile[] = [];
    if (source === 'photo') picked = await pickPhotos();
    else picked = await pickDocuments(ctx);
    if (picked.length === 0) return;
    const list = picked;
    await this.guard(async () => {
      const r = await uploadMaterial(c.id, list, source);
      const next: string[] = [];
      for (const f of this.files) next.push(f);
      for (const f of list) next.push(f.name);
      this.files = next;
      data.invalidate(['courses', 'materials']);
      if (await confirmIngest(r.job)) data.invalidate(['courses', 'materials']);
    });
  }

  next(): void {
    if (this.step === 1) {
      void this.doCreate();
      return;
    }
    const c = this.course;
    if (c === null) return;
    if (this.step === 3 && this.focus.trim() !== '') {
      const text = this.focus.trim();
      void this.guard(async () => {
        await addFragments(c.id, text);
        this.focus = '';
        this.goStep(4);
      });
      return;
    }
    if (this.step === 4 && this.typesLoaded) {
      void this.guard(async () => {
        const body: ExamFormatInput = {
          types: this.types,
          duration_min: this.formatMeta !== null ? this.formatMeta.duration_min : null,
          open_book: this.formatMeta !== null ? this.formatMeta.open_book : null,
        };
        await setExamFormat(c.id, body);
        this.goStep(5);
      });
      return;
    }
    if (this.step === 5) {
      void this.guard(async () => {
        if (this.cap > 0) await updateCourse(c.id, { 'daily_cap_min': this.cap });
        data.invalidate(['today', 'schedule']);
        this.goStep(6);
      });
      return;
    }
    if (this.step === 6) {
      nav.replace(`/c/${c.id}`);
      return;
    }
    this.goStep(this.step + 1);
  }

  close(): void {
    const c = this.course;
    if (c !== null) {
      nav.replace(`/c/${c.id}`);
    } else if (nav.param.first === true) {
      nav.go('/');
    } else {
      nav.back();
    }
  }

  primaryLabel(): string {
    return this.step === 6 ? str.wizardEnter : '下一步';
  }

  primaryDisabled(): boolean {
    return this.step === 1 && this.name.trim() === '';
  }

  setTypeCount(type: string, v: number): void {
    const next: ExamType[] = [];
    for (const t of this.types) {
      if (t.type === type) next.push({ type: t.type, count: v, score: t.score });
      else next.push(t);
    }
    this.types = next;
  }

  async recheckCourse(): Promise<void> {
    const c = this.course;
    if (c === null) return;
    try {
      const fresh = await apiCourse(c.id);
      this.course = fresh;
    } catch (e) {
      // 忽略
    }
  }

  @Builder
  stepOne() {
    Text(str.wizardTitle)
      .fontSize(fsOf('h1'))
      .lineHeight(lhOf('h1'))
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.text_primary'))
    Field({
      label: str.wizardName,
      value: this.name,
      placeholder: str.wizardNamePlaceholder,
      onInput: (v: string) => {
        this.name = v;
      },
      onSubmit: () => {
        if (this.name.trim() !== '') void this.doCreate();
      },
    })
    Column({ space: 8 }) {
      Field({
        label: str.wizardDate,
        value: this.date,
        placeholder: '2026-06-20',
        onInput: (v: string) => {
          this.date = v.trim();
        },
      })
      Row({ space: 8 }) {
        Chip({
          label: str.wizardUnknown,
          selected: this.date === '',
          onTap: () => {
            this.date = '';
          },
        })
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  stepTwo() {
    Column({ space: 8 }) {
      Text(str.wizardMaterials)
        .fontSize(fsOf('h1'))
        .lineHeight(lhOf('h1'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
      Text(str.wizardMaterialsNote)
        .fontSize(fsOf('body'))
        .fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)

    Column({ space: 12 }) {
      Icon({ name: 'upload', dim: 28, tone: 'accent' })
      Text('选择要整理的资料文件，或从相册选照片')
        .fontSize(fsOf('bodySm'))
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)
      Row({ space: 8 }) {
        Btn({
          label: '选文件',
          variant: 'secondary',
          icon: 'file',
          loading: this.busy,
          onTap: () => {
            void this.upload('file');
          },
        })
        if (this.compact()) {
          Btn({
            label: str.materialsPhoto,
            variant: 'secondary',
            icon: 'camera',
            onTap: () => {
              void this.upload('photo');
            },
          })
        }
      }
    }
    .width('100%')
    .padding(24)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: 1, color: $r('app.color.line_strong') })
    .alignItems(HorizontalAlign.Center)

    if (this.files.length > 0) {
      Column({ space: 8 }) {
        ForEach(this.files, (f: string, i: number) => {
          Row({ space: 8 }) {
            Icon({ name: 'checkCircle', dim: 18, tone: 'success' })
            Text(f)
              .fontSize(fsOf('bodySm'))
              .fontColor($r('app.color.text_primary'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }, (f: string, i: number) => `wf-${i}-${f}`)
        Text('已开始整理，不用等，继续下一步')
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
          .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  stepThree() {
    Column({ space: 8 }) {
      Text(str.wizardFocus)
        .fontSize(fsOf('h1'))
        .lineHeight(lhOf('h1'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
      Text(`老师说过哪些考、哪些不考、题型是什么？${str.wizardFocusNote}`)
        .fontSize(fsOf('body'))
        .fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    AreaField({
      value: this.focus,
      placeholder: '例如：银行家算法一定会考大题，第五章不考。',
      minHeight: 120,
      onInput: (v: string) => {
        this.focus = v;
      },
    })
  }

  @Builder
  stepFour() {
    Column({ space: 8 }) {
      Text(str.wizardFormat)
        .fontSize(fsOf('h1'))
        .lineHeight(lhOf('h1'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
      Text(str.wizardFormatNote)
        .fontSize(fsOf('body'))
        .fontColor($r('app.color.text_secondary'))
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)

    if (!this.typesLoaded) {
      Skeleton({ boxHeight: 240, radius: 20 })
    } else {
      Column() {
        ForEach(this.types, (t: ExamType, i: number) => {
          Row({ space: 8 }) {
            Column({ space: 2 }) {
              Text(qtypeText(t.type))
                .fontSize(fsOf('body'))
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
              Text(`每题 ${t.score} 分`)
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.text_tertiary'))
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)
            NumStepper({
              value: t.count,
              min: 0,
              max: 30,
              step: 1,
              onChange: (v: number) => this.setTypeCount(t.type, v),
            })
            Text('道')
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.text_secondary'))
          }
          .width('100%')
          .padding({ left: 16, right: 12, top: 10, bottom: 10 })
          .alignItems(VerticalAlign.Center)
          .border({ width: { top: i > 0 ? 1 : 0 }, color: $r('app.color.line') })
        }, (t: ExamType) => `ft-${t.type}`)
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .clip(true)
    }
  }

  @Builder
  stepFive() {
    Text(str.wizardTime)
      .fontSize(fsOf('h1'))
      .lineHeight(lhOf('h1'))
      .fontWeight(FontWeight.Bold)
      .fontColor($r('app.color.text_primary'))
    Flex({ wrap: FlexWrap.Wrap }) {
      Row() {
        Chip({
          label: str.courseAuto,
          selected: this.cap === 0,
          onTap: () => {
            this.cap = 0;
          },
        })
      }
      .margin({ right: 8, bottom: 8 })
      ForEach(this.caps(), (m: number) => {
        Row() {
          Chip({
            label: duration(m),
            selected: this.cap === m,
            onTap: () => {
              this.cap = m;
            },
          })
        }
        .margin({ right: 8, bottom: 8 })
      }, (m: number) => `cap-${m}`)
    }
    .width('100%')
  }

  @Builder
  stepSix() {
    Column({ space: 24 }) {
      Icon({ name: 'checkCircle', dim: 32, tone: 'success' })
      Text(str.wizardDone)
        .fontSize(fsOf('h1'))
        .lineHeight(lhOf('h1'))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .textAlign(TextAlign.Center)
      Column() {
        MapSkeleton({ count: 32 })
      }
      .width('100%')
      .padding(16)
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
    }
    .width('100%')
    .padding({ top: 16 })
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  stepBody() {
    if (this.step === 1) {
      this.stepOne()
    } else if (this.step === 2) {
      this.stepTwo()
    } else if (this.step === 3) {
      this.stepThree()
    } else if (this.step === 4) {
      this.stepFour()
    } else if (this.step === 5) {
      this.stepFive()
    } else {
      this.stepSix()
    }
  }

  build() {
    Column() {
      Row() {
        IconBtn({ icon: 'close', label: str.actionClose, onTap: () => this.close() })
        Row({ space: 6 }) {
          ForEach(this.steps(), (n: number) => {
            Row()
              .width(n === this.step ? 24 : 16)
              .height(4)
              .borderRadius(2)
              .backgroundColor(n <= this.step ? $r('app.color.accent') : $r('app.color.line_strong'))
          }, (n: number) => `dot-${n}-${n <= this.step ? '1' : '0'}`)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .accessibilityText(`第 ${this.step} 步，共 6 步`)
        Row().width(40)
      }
      .width('100%')
      .height(56)
      .padding({ left: 8, right: 8 })
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Row() {
          Column({ space: 20 }) {
            this.stepBody()
          }
          .width('100%')
          .constraintSize({ maxWidth: 560 })
          .padding({ top: 12, bottom: 32 })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .padding({ left: gutter(), right: gutter() })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)

      Column({ space: 8 }) {
        Btn({
          label: this.primaryLabel(),
          variant: 'primary',
          btnSize: 'lg',
          fill: true,
          loading: this.busy,
          disabled: this.primaryDisabled(),
          onTap: () => this.next(),
        })
        if (this.step > 1 && this.step < 6) {
          Btn({
            label: str.actionLater,
            variant: 'text',
            btnSize: 'md',
            onTap: () => this.goStep(this.step + 1),
          })
        }
      }
      .width('100%')
      .constraintSize({ maxWidth: 560 })
      .padding({ left: gutter(), right: gutter(), top: 10, bottom: 16 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
