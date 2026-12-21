// 题目视图：题干块、选项或输入区、作答后的对错反馈和解析（移植自 client/src/ui/Question.tsx）。练习页、小测、对话里的题目卡共用。
import { LengthMetrics } from '@kit.ArkUI';
import { Attempt, Question, QuestionOption, Ref, RubricItem, SolutionStep } from '../model/Types';
import { str, markText, qtypeText } from '../common/Strings';
import { Blocks, RefChip } from './Blocks';
import { AreaField, Field, fsOf, Icon, lhOf, Notice, Segmented, SegOption, Tag, Txt } from './Kit';

const EMPTY_MARKS: Record<string, string> = {};

@ComponentV2
export struct QuestionMeta {
  @Require @Param q: Question;
  @Param showKp: boolean = true;

  build() {
    Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center }) {
      Row() {
        Tag({ text: qtypeText(this.q.type), tone: 'neutral' })
      }
      .margin({ right: 8, bottom: 4 })

      Text(`${this.q.score} 分`)
        .fontSize(fsOf('caption'))
        .lineHeight(lhOf('caption'))
        .fontColor($r('app.color.text_tertiary'))
        .margin({ right: 8, bottom: 4 })

      if (this.showKp) {
        Text(`· ${this.q.kp.title}`)
          .fontSize(fsOf('caption'))
          .lineHeight(lhOf('caption'))
          .fontColor($r('app.color.text_tertiary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .margin({ right: 8, bottom: 4 })
      }
      if (this.q.check === 'checking' && this.q.status === 'ready') {
        Row() {
          Tag({ text: str.sessionChecking, tone: 'accent' })
        }
        .margin({ right: 8, bottom: 4 })
      }
      if (this.q.check === 'unchecked') {
        Row() {
          Tag({ text: str.sessionUnchecked, tone: 'warning' })
        }
        .margin({ right: 8, bottom: 4 })
      }
      if (this.q.peeked) {
        Row() {
          Tag({ text: str.sessionPeeked, tone: 'warning' })
        }
        .margin({ right: 8, bottom: 4 })
      }
    }
    .width('100%')
  }
}

@ComponentV2
export struct QuestionBody {
  @Require @Param q: Question;
  @Param draft: string = '';
  @Event onDraft: (v: string) => void = (v: string) => {};
  @Event onSubmitEnter: () => void = () => {};

  answered(): boolean {
    return this.q.attempt !== null;
  }

  pickedId(o: QuestionOption): boolean {
    const a: Attempt | null = this.q.attempt;
    if (a !== null) return a.response === o.id;
    return this.draft === o.id;
  }

  solutionAnswer(): string {
    const s = this.q.solution;
    return s === null ? '' : s.answer;
  }

  optRight(o: QuestionOption): boolean {
    return this.answered() && o.id === this.solutionAnswer();
  }

  optWrong(o: QuestionOption): boolean {
    return this.answered() && this.pickedId(o) && !this.optRight(o);
  }

  optBg(o: QuestionOption): ResourceColor {
    if (this.optRight(o)) return $r('app.color.success_soft');
    if (this.optWrong(o)) return $r('app.color.danger_soft');
    if (!this.answered() && this.pickedId(o)) return $r('app.color.accent_soft');
    return $r('app.color.bg_sunken');
  }

  optStroke(o: QuestionOption): ResourceColor {
    if (this.optRight(o)) return $r('app.color.success');
    if (this.optWrong(o)) return $r('app.color.danger');
    if (!this.answered() && this.pickedId(o)) return $r('app.color.accent');
    return Color.Transparent;
  }

  letterBg(o: QuestionOption): ResourceColor {
    if (this.optRight(o)) return $r('app.color.success');
    if (this.optWrong(o)) return $r('app.color.danger');
    if (!this.answered() && this.pickedId(o)) return $r('app.color.accent');
    return $r('app.color.bg_surface');
  }

  letterFg(o: QuestionOption): ResourceColor {
    if (this.optRight(o) || this.optWrong(o)) return '#FFFFFF';
    if (!this.answered() && this.pickedId(o)) return $r('app.color.on_accent');
    return $r('app.color.text_primary');
  }

  responseText(): string {
    const a = this.q.attempt;
    if (a === null || a.response === null) return '';
    return a.response;
  }

  isSingle(): boolean {
    return this.q.type === 'single';
  }

  isChoiceBlank(): boolean {
    return (this.q.type === 'fill' || this.q.type === 'calc') && !this.answered();
  }

  isEssay(): boolean {
    return (this.q.type === 'short' || this.q.type === 'proof' || this.q.type === 'design') && !this.answered();
  }

  fillPlaceholder(): string {
    return this.q.type === 'fill' ? str.sessionFill : str.sessionCalc;
  }

  build() {
    Column({ space: 20 }) {
      Blocks({ blocks: this.q.stem })

      if (this.isSingle() && this.q.options !== null) {
        Column({ space: 8 }) {
          ForEach(this.q.options as QuestionOption[], (o: QuestionOption) => {
            Row({ space: 12 }) {
              Stack({ alignContent: Alignment.Center }) {
                if (this.optRight(o)) {
                  Image($r('app.media.ic_check'))
                    .width(16)
                    .height(16)
                    .objectFit(ImageFit.Contain)
                    .fillColor($r('app.color.on_accent'))
                } else if (this.optWrong(o)) {
                  Image($r('app.media.ic_close'))
                    .width(16)
                    .height(16)
                    .objectFit(ImageFit.Contain)
                    .fillColor($r('app.color.on_accent'))
                } else {
                  Text(o.id)
                    .fontSize(fsOf('bodySm'))
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.letterFg(o))
                }
              }
              .width(28)
              .height(28)
              .borderRadius(14)
              .backgroundColor(this.letterBg(o))
              .flexShrink(0)

              Text(o.text)
                .fontSize(fsOf('body'))
                .lineHeight(22)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
            }
            .width('100%')
            .constraintSize({ minHeight: 52 })
            .padding({ left: 14, right: 14, top: 10, bottom: 10 })
            .borderRadius(14)
            .backgroundColor(this.optBg(o))
            .border({ width: this.optRight(o) || this.optWrong(o) || (!this.answered() && this.pickedId(o)) ? 1.5 : 0, color: this.optStroke(o) })
            .alignItems(VerticalAlign.Center)
            .enabled(!this.answered())
            .clickEffect({ level: ClickEffectLevel.LIGHT, scale: 0.985 })
            .accessibilityText(`${o.id}. ${o.text}`)
            .onClick(() => {
              if (!this.answered()) this.onDraft(o.id);
            })
          }, (o: QuestionOption) => `${this.q.id}-${o.id}-${this.optRight(o) ? 'r' : this.optWrong(o) ? 'w' : (!this.answered() && this.pickedId(o)) ? 'p' : ''}`)
        }
        .width('100%')
      }

      if (this.isChoiceBlank()) {
        Field({
          label: '',
          value: this.draft,
          placeholder: this.fillPlaceholder(),
          inputType: 'text',
          onInput: (v: string) => this.onDraft(v),
          onSubmit: () => this.onSubmitEnter(),
        })
      }

      if (this.isEssay()) {
        AreaField({
          label: '',
          value: this.draft,
          placeholder: str.sessionText,
          minHeight: 110,
          onInput: (v: string) => this.onDraft(v),
        })
      }

      if (this.answered() && !this.isSingle() && this.responseText() !== '') {
        Column({ space: 4 }) {
          Txt({ text: str.sessionYourAnswer, variant: 'caption', tone: 'tertiary' })
          Txt({ text: this.responseText(), variant: 'body', tone: 'primary' })
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct Verdict {
  @Require @Param q: Question;

  graded(): boolean {
    return this.q.attempt !== null && this.q.attempt.state === 'graded';
  }

  score(): number {
    const a = this.q.attempt;
    if (a === null || a.score === null) return 0;
    return a.score;
  }

  full(): boolean {
    return this.score() >= this.q.score;
  }

  none(): boolean {
    return this.score() === 0;
  }

  tone(): string {
    if (this.full()) return 'success';
    if (this.none()) return 'danger';
    return 'warning';
  }

  icon(): string {
    if (this.full()) return 'checkCircle';
    if (this.none()) return 'wrongCircle';
    return 'warning';
  }

  label(): string {
    if (this.full()) return str.sessionCorrect;
    if (this.none()) return str.sessionWrong;
    return str.sessionPartial;
  }

  build() {
    Column() {
      if (this.graded()) {
        Row({ space: 8 }) {
          Icon({ name: this.icon(), size: 20, tone: this.tone() })
          Text(this.label())
            .fontSize(16)
            .lineHeight(24)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.tone() === 'success' ? $r('app.color.success') : this.tone() === 'danger' ? $r('app.color.danger') : $r('app.color.warning'))
          Text(`${this.score()}/${this.q.score} 分`)
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
        }
        .alignItems(VerticalAlign.Center)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct SolutionView {
  @Require @Param q: Question;
  @Param courseId: string = '';

  hasSolution(): boolean {
    return this.q.solution !== null;
  }

  flagged(): boolean {
    return this.q.check === 'flagged';
  }

  flaggedText(): string {
    const n = this.q.check_note;
    if (n !== null && n !== '') return n;
    return str.sessionFlagged;
  }

  answerText(): string {
    const s = this.q.solution;
    if (s === null) return '';
    if (this.q.type === 'single' && this.q.options !== null) {
      let text = '';
      for (let i = 0; i < this.q.options.length; i += 1) {
        if (this.q.options[i].id === s.answer) {
          text = this.q.options[i].text;
          break;
        }
      }
      return `${s.answer}. ${text}`;
    }
    return s.answer;
  }

  steps(): SolutionStep[] {
    const s = this.q.solution;
    if (s === null) return [];
    return s.steps;
  }

  multiStep(): boolean {
    return this.steps().length > 1;
  }

  build() {
    Column() {
      if (this.hasSolution()) {
        Column({ space: 16 }) {
          if (this.flagged()) {
            Notice({ text: this.flaggedText(), tone: 'danger', icon: 'flag' })
          }
          Column({ space: 4 }) {
            Txt({ text: str.sessionAnswer, variant: 'caption', tone: 'tertiary' })
            Text(this.answerText())
              .fontSize(fsOf('body'))
              .lineHeight(lhOf('body'))
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Column({ space: 12 }) {
            Txt({ text: str.sessionSolution, variant: 'caption', tone: 'tertiary' })
            ForEach(this.steps(), (step: SolutionStep) => {
              Row({ space: 12 }) {
                if (this.multiStep()) {
                  Stack({ alignContent: Alignment.Center }) {
                    Text(`${step.n}`)
                      .fontSize(fsOf('caption'))
                      .fontWeight(FontWeight.Medium)
                      .fontColor($r('app.color.text_primary'))
                  }
                  .width(22)
                  .height(22)
                  .borderRadius(11)
                  .backgroundColor($r('app.color.bg_sunken'))
                  .flexShrink(0)
                }
                Column() {
                  Blocks({ blocks: step.blocks })
                }
                .layoutWeight(1)
                .alignItems(HorizontalAlign.Start)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
            }, (step: SolutionStep, i: number) => `${this.q.id}-s${step.n}-${i}-${step.blocks.length}`)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          if (this.q.refs.length > 0) {
            Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
              ForEach(this.q.refs, (r: Ref, i: number) => {
                RefChip({ source: r, courseId: this.courseId })
              }, (r: Ref, i: number) => `${i}-${r.material_id}-${r.page}-${r.quote ?? ''}`)
            }
            .width('100%')
          }
        }
        .width('100%')
        .padding(16)
        .borderRadius(16)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
  }
}

@ComponentV2
export struct SelfGrade {
  @Require @Param q: Question;
  @Param marks: Record<string, string> = EMPTY_MARKS;
  @Event onMark: (id: string, value: string) => void = (id: string, value: string) => {};

  markOf(id: string): string {
    const v = this.marks[id];
    return v === undefined ? 'none' : v;
  }

  options(): SegOption[] {
    return [new SegOption('full', markText('full')), new SegOption('partial', markText('partial')), new SegOption('none', markText('none'))];
  }

  rubric(): RubricItem[] {
    const s = this.q.solution;
    if (s === null || s.rubric === null) return [];
    return s.rubric;
  }

  build() {
    Column({ space: 10 }) {
      Txt({ text: str.sessionSelfGrade, variant: 'bodySm', tone: 'secondary', weight: 500 })
      ForEach(this.rubric(), (r: RubricItem) => {
        Row({ space: 12 }) {
          Text() {
            Span(r.point).fontSize(fsOf('bodySm')).fontColor($r('app.color.text_primary'))
            Span(`（${r.score} 分）`).fontSize(fsOf('caption')).fontColor($r('app.color.text_tertiary'))
          }
          .layoutWeight(1)
          Row() {
            Segmented({
              options: this.options(),
              value: this.markOf(r.id),
              onChange: (v: string) => {
                this.onMark(r.id, v);
              },
            })
          }
          .width(176)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }, (r: RubricItem) => `${r.id}-${this.markOf(r.id)}`)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

@ComponentV2
export struct HintCard {
  @Param level: number = 1;
  @Param text: string = '';

  title(): string {
    if (this.level === 1) return str.sessionHint1;
    if (this.level === 2) return str.sessionHint2;
    return str.sessionHint3;
  }

  build() {
    Row({ space: 12 }) {
      Icon({ name: 'hint', size: 20, tone: this.level === 3 ? 'accent' : 'warning' })
      Column({ space: 2 }) {
        Txt({ text: this.title(), variant: 'caption', tone: 'secondary', weight: 500 })
        Txt({ text: this.text, variant: 'bodySm', tone: 'primary' })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 14, bottom: 14 })
    .borderRadius(16)
    .backgroundColor(this.level === 3 ? $r('app.color.accent_soft') : $r('app.color.warning_soft'))
    .alignItems(VerticalAlign.Top)
  }
}
