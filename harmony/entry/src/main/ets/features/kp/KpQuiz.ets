// 知识点页的小测：作答即判（单选、填空），主观题对照评分点自评；答对时页头地图格子变色（移植自 client/src/features/kp/KpQuiz.tsx）。
import { attempt as apiAttempt, grade as apiGrade } from '../../api/Api';
import { Question } from '../../model/Types';
import { data, errorText, ui } from '../../store/Stores';
import { str } from '../../common/Strings';
import { Btn } from '../../ui/Kit';
import { QuestionBody, QuestionMeta, SelfGrade, SolutionView, Verdict } from '../../ui/Question';

@ComponentV2
export struct KpQuiz {
  @Require @Param questions: Question[];
  @Param courseId: string = '';
  @Event onAnswered: () => void = () => {};

  build() {
    Column({ space: 16 }) {
      ForEach(this.questions, (q: Question) => {
        QuizItem({
          initial: q,
          courseId: this.courseId,
          onAnswered: () => this.onAnswered(),
        })
      }, (q: Question) => q.id)
    }
    .width('100%')
  }
}

@ComponentV2
struct QuizItem {
  @Require @Param initial: Question;
  @Param courseId: string = '';
  @Event onAnswered: () => void = () => {};

  @Local q: Question | null = null;
  @Local draft: string = '';
  @Local marks: Record<string, string> = {};
  @Local feedback: string = '';
  @Local busy: boolean = false;

  aboutToAppear(): void {
    this.q = this.initial;
  }

  cur(): Question {
    return this.q !== null ? this.q : this.initial;
  }

  hasAttempt(): boolean {
    return this.cur().attempt !== null;
  }

  hasRubric(): boolean {
    const c = this.cur();
    return c.solution !== null && c.solution.rubric !== null;
  }

  selfGrading(): boolean {
    const a = this.cur().attempt;
    return a !== null && a.state === 'needs_self_grade' && this.hasRubric();
  }

  submitBlocked(): boolean {
    return this.cur().type === 'single' && this.draft === '';
  }

  setDraft(v: string): void {
    this.draft = v;
  }

  setMark(id: string, value: string): void {
    const next: Record<string, string> = {};
    for (const k of Object.keys(this.marks)) {
      next[k] = this.marks[k];
    }
    next[id] = value;
    this.marks = next;
  }

  async submit(): Promise<void> {
    const c = this.cur();
    if (c.type === 'single' && this.draft === '') return;
    if (this.busy) return;
    this.busy = true;
    try {
      const r = await apiAttempt(c.id, this.draft !== '' ? this.draft : null);
      this.q = r.question;
      const a = r.question.attempt;
      if (a !== null && a.state === 'graded') {
        this.feedback = a.correct === true ? 'correct' : 'wrong';
      }
      if (r.mastery.length > 0) {
        data.invalidate(['map', 'kp', 'course']);
        this.onAnswered();
      }
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  async doGrade(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const r = await apiGrade(this.cur().id, this.marks);
      this.q = r.question;
      if (r.mastery.length > 0) {
        data.invalidate(['map', 'kp', 'course']);
        this.onAnswered();
      }
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  build() {
    Column({ space: 16 }) {
      QuestionMeta({ q: this.cur(), showKp: false })
      QuestionBody({
        q: this.cur(),
        draft: this.draft,
        onDraft: (v: string) => this.setDraft(v),
        onSubmitEnter: () => {
          void this.submit();
        },
      })
      if (!this.hasAttempt()) {
        Row() {
          Btn({
            label: str.actionSubmit,
            variant: 'secondary',
            loading: this.busy,
            disabled: this.submitBlocked(),
            onTap: () => {
              void this.submit();
            },
          })
        }
        .width('100%')
      }
      if (this.hasAttempt()) {
        Verdict({ q: this.cur() })
      }
      if (this.selfGrading()) {
        SelfGrade({
          q: this.cur(),
          marks: this.marks,
          onMark: (id: string, value: string) => this.setMark(id, value),
        })
        Row() {
          Btn({
            label: str.actionConfirm,
            variant: 'secondary',
            loading: this.busy,
            onTap: () => {
              void this.doGrade();
            },
          })
        }
        .width('100%')
      }
      if (this.hasAttempt()) {
        SolutionView({ q: this.cur(), courseId: this.courseId })
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_surface'))
    .alignItems(HorizontalAlign.Start)
  }
}
