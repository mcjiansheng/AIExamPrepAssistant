// 课程列表：每门课还差多少。按考试日期排序，卡片点开放大成课程主页。
import { courses as apiCourses } from '../api/Api';
import { Course } from '../model/Types';
import { breakpoint, data, errorText, nav, PageContext, ui } from '../store/Stores';
import { str } from '../common/Strings';
import { CourseCard } from '../features/course/CourseParts';
import { Btn, EmptyState, ErrorView, gutter, PageHead, Skeleton } from '../ui/Kit';

@ComponentV2
export struct CoursesPage {
  @Local list: Course[] = [];
  @Local loading: boolean = true;
  @Local error: string = '';
  private sub = -1;

  aboutToAppear(): void {
    const ctx = new PageContext();
    ctx.route = '/courses';
    ctx.chips = [];
    ui.setContext(ctx);
    this.sub = data.subscribe(['courses'], () => {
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
      this.list = await apiCourses();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  cols(): number {
    const bp = breakpoint.bp;
    if (bp === 'xl') return 3;
    if (bp === 'lg') return 2;
    return 1;
  }

  colWidth(): string {
    return `${100 / this.cols()}%`;
  }

  skeletons(): number[] {
    return [0, 1, 2];
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({
            title: str.courseList,
            actionLabel: str.actionAddCourse,
            actionIcon: 'plus',
            onAction: () => nav.go('/courses/new'),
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
            if (this.error !== '' && this.list.length === 0) {
              ErrorView({
                message: this.error,
                onRetry: () => {
                  void this.load(true);
                },
              })
            } else if (this.loading) {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.skeletons(), (i: number) => {
                  Column() {
                    Skeleton({ boxHeight: 176, radius: 16 })
                  }
                  .width('50%')
                  .padding({ right: 12, bottom: 12 })
                }, (i: number) => `sk-${i}`)
              }
              .width('100%')
            } else if (this.list.length === 0) {
              EmptyState({
                icon: 'courses',
                title: '还没有课程',
                action: str.actionAddCourse,
                onAction: () => nav.go('/courses/new'),
              })
            } else {
              Flex({ wrap: FlexWrap.Wrap }) {
                ForEach(this.list, (c: Course) => {
                  Column() {
                    CourseCard({ course: c })
                  }
                  .width(this.colWidth())
                  .padding({ right: 12, bottom: 12 })
                }, (c: Course) => `cc-${c.id}-${data.version}`)
              }
              .width('100%')
            }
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
