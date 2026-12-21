// 提示阶梯：方向 → 关键一步 → 完整解析；第 3 级前提示“会记为看过答案”（移植自 client/src/features/session/HintPanel.tsx）。
import { hint as apiHint } from '../../api/Api';
import { Hint, Question, Ref } from '../../model/Types';
import { errorText, ui } from '../../store/Stores';
import { str } from '../../common/Strings';
import { RefChip } from '../../ui/Blocks';
import { Btn, Notice, Skeleton } from '../../ui/Kit';
import { HintCard } from '../../ui/Question';

@ComponentV2
export struct HintPanel {
  @Require @Param q: Question;
  @Event onQuestion: (q: Question) => void = (q: Question) => {};

  @Local busy: boolean = false;
  @Local warn: boolean = false;

  aboutToAppear(): void {
    if (this.q.hints.length === 0 && this.q.attempt === null) {
      void this.ask(1);
    }
  }

  next(): number {
    return (this.q.hints.length > 0 ? this.q.hints[this.q.hints.length - 1].level : 0) + 1;
  }

  async ask(level: number): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      const r = await apiHint(this.q.id, level);
      this.onQuestion(r.question);
      this.warn = false;
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  build() {
    Column({ space: 16 }) {
      Column({ space: 12 }) {
        ForEach(this.q.hints, (h: Hint) => {
          Column({ space: 8 }) {
            HintCard({ level: h.level, text: h.text })
            if (h.refs.length > 0) {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(h.refs, (r: Ref, i: number) => {
                  Row() {
                    RefChip({ source: r })
                  }
                  .margin({ right: 8, bottom: 8 })
                }, (r: Ref, i: number) => `hr-${h.level}-${i}-${r.material_id}-${r.page}`)
              }
              .width('100%')
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }, (h: Hint) => `hint-${h.level}`)

        if (this.busy) {
          Skeleton({ boxHeight: 64, radius: 16 })
        }
      }
      .width('100%')

      if (this.warn) {
        Notice({ text: str.sessionPeekWarn, tone: 'warn', icon: 'warning' })
      }

      if (this.q.attempt === null && this.next() <= 3) {
        Flex({ wrap: FlexWrap.Wrap }) {
          if (this.next() === 2) {
            Row() {
              Btn({
                label: str.sessionMoreHint,
                variant: 'secondary',
                icon: 'hint',
                loading: this.busy,
                onTap: () => {
                  void this.ask(2);
                },
              })
            }
            .margin({ right: 8, bottom: 8 })
          }
          if (this.next() >= 2) {
            Row() {
              if (this.warn) {
                Btn({
                  label: str.sessionFullSolution,
                  variant: 'primary',
                  loading: this.busy,
                  onTap: () => {
                    void this.ask(3);
                  },
                })
              } else {
                Btn({
                  label: str.sessionFullSolution,
                  variant: 'neutral',
                  onTap: () => {
                    this.warn = true;
                  },
                })
              }
            }
            .margin({ right: 8, bottom: 8 })
          }
        }
        .width('100%')
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
