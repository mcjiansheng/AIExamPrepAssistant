// 原页浏览器（/m/:mid/p/:page）：从知识点页、出处跳来时定位到页并高亮引文。
import { page as apiPage } from '../api/Api';
import { Page } from '../model/Types';
import { nav } from '../store/Stores';
import { PageBrowser } from '../features/materials/PagePreview';
import { gutter, PageHead } from '../ui/Kit';

@ComponentV2
export struct PageViewerPage {
  @Local current: Page | null = null;

  aboutToAppear(): void {
    void this.load();
  }

  mid(): string {
    const m = nav.param.mid;
    return m !== undefined ? m : '';
  }

  pageNo(): number {
    const p = nav.param.page;
    return p !== undefined && p > 0 ? p : 1;
  }

  courseId(): string {
    const c = nav.param.cid;
    return c !== undefined ? c : '';
  }

  quote(): string {
    const q = nav.param.q;
    return q !== undefined ? q : '';
  }

  async load(): Promise<void> {
    try {
      this.current = await apiPage(this.mid(), this.pageNo());
    } catch (e) {
      this.current = null;
    }
  }

  title(): string {
    const c = this.current;
    if (c === null) return ' ';
    return c.material_title.replace(/\.\w+$/, '');
  }

  goBack(): void {
    const cid = this.courseId();
    if (cid !== '') nav.go(`/c/${cid}/materials`);
    else nav.back();
  }

  goPage(p: number): void {
    const cid = this.courseId();
    const suffix = cid !== '' ? `?c=${cid}` : '';
    nav.replace(`/m/${this.mid()}/p/${p}${suffix}`);
  }

  build() {
    Column() {
      Row() {
        Column() {
          PageHead({ title: this.title(), showBack: true, onBack: () => this.goBack() })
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
            PageBrowser({
              materialId: this.mid(),
              page: this.pageNo(),
              quote: this.quote(),
              courseId: this.courseId(),
              onPage: (p: number) => this.goPage(p),
            })
          }
          .width('100%')
          .constraintSize({ maxWidth: 720 })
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
