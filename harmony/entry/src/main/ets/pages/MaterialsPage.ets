// 资料：上传（文件、拍照、用手机拍）、列表、原页浏览器。自动判断的结果一行显示，带“改”（06 第 8 节）。
import { common } from '@kit.AbilityKit';
import { course as apiCourse, decide, deleteMaterial, materials as apiMaterials, photoLink, PickedFile, setMaterialKind, uploadMaterial } from '../api/Api';
import { Course, Material, MaterialDecision } from '../model/Types';
import { applyChange, breakpoint, ContextChip, data, errorText, isCompactBp, nav, PageContext, ui } from '../store/Stores';
import { materialKindText, str } from '../common/Strings';
import { confirmIngest, OrganizingNotice } from '../features/course/CourseParts';
import { QrPattern } from '../features/auth/Auth';
import { pickDocuments, pickPhotos } from '../features/materials/Pick';
import { PageBrowser } from '../features/materials/PagePreview';
import { confirmDialog } from '../ui/Dialogs';
import { iconRes } from '../ui/Icons';
import { Btn, EmptyState, ErrorView, fsOf, gutter, Icon, IconBtn, lhOf, PageHead, ProgressBar, SectionHead, Skeleton, Tag } from '../ui/Kit';
import { ItemRow } from '../ui/List';

const MATERIAL_KINDS: string[] = ['slides', 'homework', 'notes', 'review', 'past_paper', 'photo', 'other'];

@ComponentV2
export struct MaterialsPage {
  @Local course: Course | null = null;
  @Local list: Material[] | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local selected: string | null = null;
  @Local page: number = 1;
  @Local kindFor: Material | null = null;
  @Local phone: string | null = null;
  @Local showOld: boolean = false;
  @Local busy: boolean = false;
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['materials', 'course', 'courses'], () => {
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
      this.list = await apiMaterials(this.cid());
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
    ctx.route = `/c/${this.cid()}/materials`;
    ctx.course_id = this.cid();
    ctx.chips = [new ContextChip('course_id', `${c.name} · 资料`)];
    ui.setContext(ctx);
  }

  all(): Material[] {
    return this.list !== null ? this.list : [];
  }

  active(): Material[] {
    const out: Material[] = [];
    for (const m of this.all()) {
      if (m.superseded_by === null) out.push(m);
    }
    return out;
  }

  oldItems(): Material[] {
    const out: Material[] = [];
    for (const m of this.all()) {
      if (m.superseded_by !== null) out.push(m);
    }
    return out;
  }

  currentId(): string {
    if (this.selected !== null) return this.selected;
    for (const m of this.active()) {
      if (m.status === 'ready') return m.id;
    }
    return '';
  }

  kindIcon(kind: string): string {
    if (kind === 'homework') return 'edit';
    if (kind === 'notes') return 'compose';
    if (kind === 'review') return 'flag';
    if (kind === 'past_paper') return 'mock';
    if (kind === 'photo') return 'image';
    return 'file';
  }

  pickFile(source: string): void {
    const ctx = getContext(this) as common.UIAbilityContext;
    const p: Promise<PickedFile[]> = source === 'photo' ? pickPhotos() : pickDocuments(ctx);
    void p.then((files: PickedFile[]) => this.upload(files, source));
  }

  async upload(files: PickedFile[], source: string): Promise<void> {
    if (files.length === 0) return;
    try {
      const r = await uploadMaterial(this.cid(), files, source);
      data.invalidate(['materials', 'course', 'courses']);
      const paused = r.job !== null && r.job.status === 'needs_input';
      let started = r.job !== null;
      if (paused) {
        started = await confirmIngest(r.job);
        data.invalidate(['materials', 'course', 'courses']);
      }
      let tail = '正在整理';
      if (r.job === null) tail = str.materialsWaitingAi;
      else if (!started) tail = str.materialsWaitingConfirm;
      ui.toast(`已添加 ${files.length} 份，${tail}`);
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  open(m: Material): void {
    if (m.status !== 'ready') return;
    if (this.compact()) {
      nav.go(`/m/${m.id}/p/1?c=${this.cid()}`);
    } else {
      this.selected = m.id;
      this.page = 1;
    }
  }

  decisionText(d: MaterialDecision): string {
    const options = d.options;
    if (options.length > 0 && options[0].id === d.choice) return d.text;
    for (const o of options) {
      if (o.id === d.choice) return o.label;
    }
    return d.text;
  }

  decisionMenu(m: Material): MenuElement[] {
    const out: MenuElement[] = [];
    const d = m.decision;
    if (d === null) return out;
    for (const o of d.options) {
      const item: MenuElement = {
        value: o.label,
        action: () => {
          void applyChange(() => decide(m.id, o.id));
        },
      };
      if (o.id === d.choice) item.icon = iconRes('check');
      out.push(item);
    }
    return out;
  }

  rowMenu(m: Material): MenuElement[] {
    return [
      {
        value: str.materialsKindTitle,
        icon: iconRes('edit'),
        action: () => {
          this.kindFor = m;
        },
      },
      {
        value: str.actionDelete,
        icon: iconRes('trash'),
        action: () => this.askDelete(m),
      },
    ];
  }

  askDelete(m: Material): void {
    confirmDialog(this.getUIContext(), str.materialDeleteTitle(m.title),
      str.materialDeleteBody(m.kp_count !== null ? m.kp_count : 0, m.question_count), str.actionDelete,
      () => {
        void this.doDelete(m);
      });
  }

  async doDelete(m: Material): Promise<void> {
    try {
      await deleteMaterial(m.id);
      data.invalidate(['materials', 'map', 'course', 'courses', 'today']);
      ui.toast('已删除');
      if (this.selected === m.id) this.selected = null;
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  async askPhone(): Promise<void> {
    try {
      const r = await photoLink(this.cid());
      this.phone = r.url;
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    }
  }

  setKind(m: Material, kind: string): void {
    this.kindFor = null;
    void applyChange(() => setMaterialKind(m.id, kind));
  }

  @Builder
  materialRow(m: Material) {
    Column({ space: 8 }) {
      Row({ space: 10 }) {
        Icon({ name: this.kindIcon(m.kind), dim: 18, tone: 'neutral' })
        Column({ space: 4 }) {
          Text(m.title)
            .fontSize(fsOf('h3'))
            .lineHeight(lhOf('h3'))
            .fontWeight(FontWeight.Medium)
            .fontColor(m.status === 'ready' ? $r('app.color.text_primary') : $r('app.color.text_secondary'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          Flex({ wrap: FlexWrap.Wrap }) {
            Row() {
              Tag({ text: materialKindText(m.kind) })
            }
            .margin({ right: 8, bottom: 4 })
            if (m.pages !== null) {
              Row() {
                Text(str.pagesNote(m.pages))
                  .fontSize(fsOf('caption'))
                  .fontColor($r('app.color.text_secondary'))
              }
              .margin({ right: 8, bottom: 4 })
            }
            if (m.status === 'ready' && m.kp_count !== null) {
              Row() {
                Text(`· ${str.kpsNote(m.kp_count)}`)
                  .fontSize(fsOf('caption'))
                  .fontColor($r('app.color.text_secondary'))
              }
              .margin({ right: 8, bottom: 4 })
            }
          }
          .width('100%')

          if (m.status === 'reading' || m.status === 'extracting') {
            Column({ space: 4 }) {
              Text(m.stage !== null ? m.stage : '整理中')
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.accent'))
              ProgressBar({ ratio: m.progress !== null ? m.progress : 0 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
          }
          if (m.status === 'waiting_ai') {
            Text(str.materialsWaitingAi)
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.warning'))
          }
          if (m.status === 'waiting_confirm') {
            Text(str.materialsWaitingConfirm)
              .fontSize(fsOf('caption'))
              .fontColor($r('app.color.warning'))
          }
          if (m.status === 'failed' && m.error !== null) {
            Row({ space: 8 }) {
              Text(m.error.message)
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.danger'))
                .layoutWeight(1)
              Btn({
                label: str.actionReupload,
                variant: 'text',
                btnSize: 'sm',
                onTap: () => this.pickFile('file'),
              })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
          if (m.skipped_pages.length > 0) {
            Row({ space: 8 }) {
              Text(str.skippedPages(m.skipped_pages))
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.warning'))
                .layoutWeight(1)
              Btn({
                label: str.actionReupload,
                variant: 'text',
                btnSize: 'sm',
                onTap: () => this.pickFile('file'),
              })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
          if (m.decision !== null) {
            Row({ space: 4 }) {
              Text(this.decisionText(m.decision))
                .fontSize(fsOf('caption'))
                .fontColor($r('app.color.text_secondary'))
                .layoutWeight(1)
              Row() {
                IconBtn({ icon: 'edit', btnSize: 'sm', bg: 'none', label: str.actionChange })
              }
              .hitTestBehavior(HitTestMode.Block)
              .bindMenu(this.decisionMenu(m))
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Row() {
          IconBtn({ icon: 'more', btnSize: 'sm', bg: 'none', label: str.actionMore })
        }
        .hitTestBehavior(HitTestMode.Block)
        .bindMenu(this.rowMenu(m))
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .padding(14)
    .borderRadius(16)
    .backgroundColor($r('app.color.bg_surface'))
    .border({
      width: !this.compact() && this.currentId() === m.id ? 2 : 1,
      color: !this.compact() && this.currentId() === m.id ? $r('app.color.accent') : $r('app.color.line'),
    })
    .onClick(() => this.open(m))
  }

  @Builder
  listBlock() {
    Column({ space: 16 }) {
      Flex({ wrap: FlexWrap.Wrap }) {
        Row() {
          Btn({
            label: str.actionAddMaterial,
            variant: 'primary',
            icon: 'upload',
            loading: this.busy,
            onTap: () => this.pickFile('file'),
          })
        }
        .margin({ right: 8, bottom: 8 })
        if (this.compact()) {
          Row() {
            Btn({
              label: str.materialsPhoto,
              variant: 'secondary',
              icon: 'camera',
              onTap: () => this.pickFile('photo'),
            })
          }
          .margin({ right: 8, bottom: 8 })
        } else {
          Row() {
            Btn({
              label: str.materialsPhone,
              variant: 'secondary',
              icon: 'phone',
              onTap: () => {
                void this.askPhone();
              },
            })
          }
          .margin({ right: 8, bottom: 8 })
        }
      }
      .width('100%')

      if (this.course !== null) {
        OrganizingNotice({ course: this.course })
      }

      if (this.error !== '' && this.list === null) {
        ErrorView({
          message: this.error,
          onRetry: () => {
            void this.load(true);
          },
        })
      } else if (this.loading && this.list === null) {
        Column({ space: 8 }) {
          Skeleton({ boxHeight: 72, radius: 16 })
          Skeleton({ boxHeight: 72, radius: 16 })
          Skeleton({ boxHeight: 72, radius: 16 })
        }
        .width('100%')
      } else if (this.active().length === 0) {
        EmptyState({ icon: 'file', title: str.materialsEmpty })
      } else {
        Column({ space: 8 }) {
          ForEach(this.active(), (m: Material) => {
            this.materialRow(m)
          }, (m: Material) => `mt-${m.id}-${m.status}-${data.version}`)
        }
        .width('100%')
      }

      if (this.oldItems().length > 0) {
        Column({ space: 8 }) {
          Row() {
            Btn({
              label: `${str.materialsSuperseded} ${this.oldItems().length}`,
              variant: 'text',
              btnSize: 'sm',
              icon: this.showOld ? 'chevronUp' : 'chevronDown',
              onTap: () => {
                this.showOld = !this.showOld;
              },
            })
          }
          .width('100%')
          if (this.showOld) {
            Column({ space: 8 }) {
              ForEach(this.oldItems(), (m: Material) => {
                this.materialRow(m)
              }, (m: Material) => `old-${m.id}-${data.version}`)
            }
            .width('100%')
          }
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  kindSheet() {
    if (this.kindFor !== null) {
      Stack({ alignContent: Alignment.Bottom }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.kindFor = null;
          })
        Column({ space: 8 }) {
          Text(str.materialsKindTitle)
            .fontSize(fsOf('h3'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
            .padding({ left: 16, right: 16, top: 16, bottom: 8 })
          Scroll() {
            Column() {
              ForEach(MATERIAL_KINDS, (k: string) => {
                ItemRow({
                  title: materialKindText(k),
                  icon: this.kindIcon(k),
                  trailing: this.kindFor !== null && this.kindFor.kind === k ? 'check' : 'none',
                  onTap: () => {
                    const m = this.kindFor;
                    if (m !== null) this.setKind(m, k);
                  },
                })
              }, (k: string) => `mk-${k}-${this.kindFor !== null ? this.kindFor.kind : ''}`)
            }
            .width('100%')
          }
          .constraintSize({ maxHeight: 420 })
          .scrollBar(BarState.Off)
        }
        .width('100%')
        .constraintSize({ maxWidth: 520 })
        .padding({ bottom: 16 })
        .borderRadius({ topLeft: 24, topRight: 24 })
        .backgroundColor($r('app.color.bg_raised'))
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  phoneSheet() {
    if (this.phone !== null) {
      Stack({ alignContent: Alignment.Center }) {
        Column()
          .width('100%')
          .height('100%')
          .backgroundColor($r('app.color.scrim'))
          .onClick(() => {
            this.phone = null;
          })
        Column({ space: 16 }) {
          Row() {
            Text(str.materialsPhone)
              .fontSize(fsOf('h3'))
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .layoutWeight(1)
            IconBtn({
              icon: 'close',
              label: str.actionClose,
              onTap: () => {
                this.phone = null;
              },
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Column() {
            QrPattern({ seed: this.phone !== null ? this.phone : '', dim: 184 })
          }
          .padding(16)
          .borderRadius(20)
          .backgroundColor(Color.White)

          Text('用手机上的满格扫一扫，拍完直接传到这门课')
            .fontSize(fsOf('bodySm'))
            .fontColor($r('app.color.text_secondary'))
            .textAlign(TextAlign.Center)
        }
        .width('86%')
        .constraintSize({ maxWidth: 420 })
        .padding(20)
        .borderRadius(24)
        .backgroundColor($r('app.color.bg_raised'))
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
    }
  }

  @Builder
  body() {
    if (this.compact() || this.currentId() === '') {
      this.listBlock()
    } else {
      Row({ space: 24 }) {
        Column() {
          this.listBlock()
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
        Column() {
          PageBrowser({
            materialId: this.currentId(),
            page: this.page,
            courseId: this.cid(),
            onPage: (n: number) => {
              this.page = n;
            },
          })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Column() {
            PageHead({
              title: str.materialsTitle,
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
              this.body()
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

      this.kindSheet()
      this.phoneSheet()
    }
    .width('100%')
    .height('100%')
  }
}
