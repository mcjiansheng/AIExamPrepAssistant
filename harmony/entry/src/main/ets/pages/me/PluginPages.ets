// 插件中心：已安装（开关、按课程启用、权限、用量）、内置可用、从链接安装（03 第 8.9 节）。
import { addPlugin, courses as apiCourses, installPlugin, plugin as apiPlugin, plugins as apiPlugins, updatePlugin } from '../../api/Api';
import { Json } from '../../api/Http';
import { Course, Plugin, PluginCommand, PluginDetail, PluginQType } from '../../model/Types';
import { breakpoint, data, errorText, isCompactBp, nav, runAction, ui } from '../../store/Stores';
import { tokens } from '../../common/Format';
import { str } from '../../common/Strings';
import { Btn, Chip, EmptyState, ErrorView, Field, fsOf, gutter, IconBtn, lhOf, PageHead, SectionHead, SegOption, Segmented, Skeleton, Tag } from '../../ui/Kit';
import { ItemRow } from '../../ui/List';

const PERMISSION: Record<string, string> = {
  'course.knowledge': '读取课程的知识结构',
  'course.materials': '读取课件内容',
  'questions': '新增题目',
  'mistakes': '读取错题',
  'schedule': '读取日程',
  'search': '访问网页搜索',
};

function permText(key: string, fallback: string): string {
  const v = PERMISSION[key];
  return v !== undefined ? v : fallback;
}

function permissionLines(p: Plugin): string[] {
  const lines: string[] = [];
  for (const x of p.permissions.read) lines.push(permText(x, `读取 ${x}`));
  for (const x of p.permissions.write) lines.push(permText(x, `写入 ${x}`));
  for (const x of p.permissions.network) lines.push(permText(x, `访问 ${x}`));
  if (p.permissions.model) lines.push('使用你的模型（计入用量）');
  if (lines.length === 0) lines.push('不需要任何权限');
  return lines;
}

@ComponentV2
struct InstallSheet {
  @Require @Param plugin: Plugin;
  @Event onClose: () => void = () => {};
  @Local busy: boolean = false;

  lines(): string[] {
    return permissionLines(this.plugin);
  }

  async install(): Promise<void> {
    if (this.busy) return;
    this.busy = true;
    try {
      await installPlugin(this.plugin.id);
      data.invalidate(['plugins']);
      ui.toast(`已安装 ${this.plugin.name}`);
      this.onClose();
    } catch (e) {
      ui.toast(errorText(e), 'danger');
    } finally {
      this.busy = false;
    }
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.scrim'))
        .onClick(() => this.onClose())
      Column({ space: 12 }) {
        Row({ space: 8 }) {
          Text(`安装“${this.plugin.name}”？`)
            .fontSize(fsOf('h3'))
            .lineHeight(lhOf('h3'))
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .layoutWeight(1)
          IconBtn({ icon: 'close', label: str.actionClose, onTap: () => this.onClose() })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(this.plugin.description)
          .fontSize(fsOf('bodySm'))
          .lineHeight(lhOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
          .width('100%')

        Text('它需要')
          .fontSize(fsOf('caption'))
          .fontColor($r('app.color.text_tertiary'))

        Column({ space: 6 }) {
          ForEach(this.lines(), (l: string) => {
            Text(`· ${l}`)
              .fontSize(fsOf('bodySm'))
              .lineHeight(lhOf('bodySm'))
              .fontColor($r('app.color.text_primary'))
              .width('100%')
          }, (l: string) => `pl-${l}`)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        if (this.plugin.cost !== '') {
          Text(this.plugin.cost)
            .fontSize(fsOf('caption'))
            .lineHeight(lhOf('caption'))
            .fontColor($r('app.color.text_tertiary'))
            .width('100%')
        }

        Row({ space: 12 }) {
          Column() {
            Btn({ label: str.actionCancel, variant: 'neutral', fill: true, onTap: () => this.onClose() })
          }
          .layoutWeight(1)
          Column() {
            Btn({
              label: '安装',
              variant: 'primary',
              fill: true,
              loading: this.busy,
              onTap: () => {
                void this.install();
              },
            })
          }
          .layoutWeight(1)
        }
        .width('100%')
        .padding({ top: 4 })
      }
      .width('100%')
      .constraintSize({ maxWidth: 520 })
      .padding({ left: 16, right: 16, top: 16, bottom: 20 })
      .borderRadius({ topLeft: 24, topRight: 24 })
      .backgroundColor($r('app.color.bg_raised'))
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
  }
}

@ComponentV2
export struct PluginsPage {
  @Local list: Plugin[] | null = null;
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local installing: Plugin | null = null;
  @Local url: string = '';
  private sub = -1;

  aboutToAppear(): void {
    this.sub = data.subscribe(['plugins'], () => {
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
      this.list = await apiPlugins();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  installed(): Plugin[] {
    const out: Plugin[] = [];
    const l = this.list;
    if (l !== null) {
      for (const p of l) {
        if (p.installed) out.push(p);
      }
    }
    return out;
  }

  available(): Plugin[] {
    const out: Plugin[] = [];
    const l = this.list;
    if (l !== null) {
      for (const p of l) {
        if (!p.installed) out.push(p);
      }
    }
    return out;
  }

  toggle(p: Plugin, enabled: boolean): void {
    const patch: Json = { 'enabled': enabled };
    void runAction(() => updatePlugin(p.id, patch), ['plugins']);
  }

  async addUrl(): Promise<void> {
    const u = this.url.trim();
    if (u === '') return;
    const r = await runAction(() => addPlugin(u), ['plugins']);
    if (r !== null) this.url = '';
  }

  @Builder
  installedRow(p: Plugin, first: boolean) {
    Column() {
      if (!first) {
        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))
      }
      Row({ space: 4 }) {
        Row() {
          ItemRow({
            icon: 'plugin',
            title: p.name,
            subtitle: p.description,
            trailing: 'none',
            onTap: () => nav.go(`/me/plugins/${p.id}`),
          })
        }
        .layoutWeight(1)

        Row() {
          Toggle({ type: ToggleType.Switch, isOn: p.enabled })
            .selectedColor($r('app.color.accent'))
            .onChange((on: boolean) => {
              this.toggle(p, on);
            })
        }
        .padding({ right: 12 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }

  @Builder
  availableRow(p: Plugin, first: boolean) {
    Column() {
      if (!first) {
        Row()
          .width('100%')
          .height(1)
          .backgroundColor($r('app.color.line'))
      }
      Row({ space: 4 }) {
        Row() {
          ItemRow({
            icon: 'plugin',
            iconTone: 'neutral',
            title: p.name,
            subtitle: p.description,
            trailing: 'none',
            onTap: () => nav.go(`/me/plugins/${p.id}`),
          })
        }
        .layoutWeight(1)

        Row() {
          Btn({
            label: '安装',
            variant: 'secondary',
            btnSize: 'sm',
            onTap: () => {
              this.installing = p;
            },
          })
        }
        .padding({ right: 12 })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
  }

  @Builder
  body() {
    if (this.error !== '' && this.list === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.loading && this.list === null) {
      Column() {
        Skeleton({ boxHeight: 200, radius: 20 })
      }
      .width('100%')
    } else {
      Column({ space: 20 }) {
        Column({ space: 12 }) {
          SectionHead({ title: '已安装' })
          Column() {
            if (this.installed().length === 0) {
              ItemRow({ title: '还没有安装插件', trailing: 'none', clickable: false })
            } else {
              ForEach(this.installed(), (p: Plugin, i: number) => {
                this.installedRow(p, i === 0)
              }, (p: Plugin) => `pi-${p.id}-${p.enabled}-${p.description.length}`)
            }
          }
          .width('100%')
          .borderRadius(20)
          .backgroundColor($r('app.color.bg_surface'))
          .border({ width: 1, color: $r('app.color.line') })
          .clip(true)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)

        if (this.available().length > 0) {
          Column({ space: 12 }) {
            SectionHead({ title: '内置可用' })
            Column() {
              ForEach(this.available(), (p: Plugin, i: number) => {
                this.availableRow(p, i === 0)
              }, (p: Plugin) => `pa-${p.id}-${p.installed}-${p.description.length}`)
            }
            .width('100%')
            .borderRadius(20)
            .backgroundColor($r('app.color.bg_surface'))
            .border({ width: 1, color: $r('app.color.line') })
            .clip(true)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }

        Column({ space: 12 }) {
          SectionHead({ title: '从链接安装' })
          Row({ space: 8 }) {
            Column() {
              Field({
                label: '插件地址',
                value: this.url,
                placeholder: 'Git 仓库或插件包的网址',
                onInput: (v: string) => {
                  this.url = v;
                },
              })
            }
            .layoutWeight(1)

            Btn({
              label: str.actionAdd,
              variant: 'secondary',
              btnSize: 'lg',
              disabled: this.url.trim() === '',
              onTap: () => {
                void this.addUrl();
              },
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    Stack() {
      Column() {
        Row() {
          Column() {
            PageHead({
              title: str.mePlugins,
              showBack: true,
              onBack: () => nav.go('/me'),
            })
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
              this.body()
            }
            .width('100%')
            .constraintSize({ maxWidth: 720 })
            .padding({ top: 4, bottom: 40 })
            .alignItems(HorizontalAlign.Start)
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

      if (this.installing !== null) {
        InstallSheet({
          plugin: this.installing as Plugin,
          onClose: () => {
            this.installing = null;
          },
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}

@ComponentV2
export struct PluginDetailPage {
  @Local p: PluginDetail | null = null;
  @Local courses: Course[] = [];
  @Local loading: boolean = true;
  @Local error: string = '';
  @Local installing: Plugin | null = null;
  private subId = -1;

  aboutToAppear(): void {
    this.subId = data.subscribe(['plugins', 'courses'], () => {
      void this.load(false);
    });
    void this.load(true);
  }

  aboutToDisappear(): void {
    if (this.subId >= 0) data.unsubscribe(this.subId);
  }

  pid(): string {
    const p = nav.param.pid;
    return p !== undefined ? p : '';
  }

  compact(): boolean {
    return isCompactBp(breakpoint.bp);
  }

  async load(initial: boolean): Promise<void> {
    if (initial) this.loading = true;
    this.error = '';
    try {
      this.p = await apiPlugin(this.pid());
      this.courses = await apiCourses();
    } catch (e) {
      this.error = errorText(e);
    } finally {
      this.loading = false;
    }
  }

  title(): string {
    return this.p !== null ? this.p.name : ' ';
  }

  sub(): string {
    const p = this.p;
    if (p === null) return '';
    return `${p.version} · ${p.source === 'builtin' ? '内置' : '第三方'}`;
  }

  isInstalled(): boolean {
    return this.p !== null && this.p.installed;
  }

  isEnabled(): boolean {
    return this.p !== null && this.p.enabled;
  }

  scope(): string {
    return this.p !== null ? this.p.scope : 'all';
  }

  commands(): PluginCommand[] {
    return this.p !== null ? this.p.commands : [];
  }

  qtypes(): PluginQType[] {
    return this.p !== null ? this.p.question_types : [];
  }

  permLines(): string[] {
    return this.p !== null ? permissionLines(this.p) : [];
  }

  usageValue(): string {
    const p = this.p;
    if (p === null) return '';
    return p.usage_tokens > 0 ? `${tokens(p.usage_tokens)} token` : '没有调用模型';
  }

  readmeText(): string {
    return this.p !== null ? this.p.readme : '';
  }

  descriptionText(): string {
    return this.p !== null ? this.p.description : '';
  }

  costText(): string {
    return this.p !== null ? this.p.cost : '';
  }

  hasCourse(cid: string): boolean {
    const p = this.p;
    return p !== null && p.course_ids.includes(cid);
  }

  update(patch: Json): void {
    void runAction(() => updatePlugin(this.pid(), patch), ['plugins']);
  }

  toggleEnabled(on: boolean): void {
    const patch: Json = { 'enabled': on };
    this.update(patch);
  }

  setScope(v: string): void {
    const patch: Json = { 'scope': v };
    this.update(patch);
  }

  toggleCourse(cid: string): void {
    const p = this.p;
    if (p === null) return;
    const next: string[] = [];
    let has = false;
    for (const id of p.course_ids) {
      if (id === cid) has = true;
      else next.push(id);
    }
    if (!has) next.push(cid);
    const patch: Json = { 'course_ids': next };
    this.update(patch);
  }

  scopeOptions(): SegOption[] {
    return [new SegOption('all', '全部课程'), new SegOption('courses', '指定课程')];
  }

  @Builder
  header() {
    Row() {
      Column() {
        PageHead({
          title: this.title(),
          sub: this.sub(),
          showBack: true,
          onBack: () => nav.go('/me/plugins'),
        })
      }
      .width('100%')
      .constraintSize({ maxWidth: 720 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: gutter(), right: gutter() })
  }

  @Builder
  actionRow() {
    if (this.p !== null) {
      Row() {
        if (this.isInstalled()) {
          Toggle({ type: ToggleType.Switch, isOn: this.isEnabled() })
            .selectedColor($r('app.color.accent'))
            .onChange((on: boolean) => {
              this.toggleEnabled(on);
            })
        } else {
          Btn({
            label: '安装',
            variant: 'primary',
            btnSize: 'sm',
            onTap: () => {
              this.installing = this.p as Plugin;
            },
          })
        }
      }
      .width('100%')
      .justifyContent(FlexAlign.End)
    }
  }

  @Builder
  infoCard() {
    Column({ space: 8 }) {
      Text(this.descriptionText())
        .fontSize(fsOf('body'))
        .lineHeight(lhOf('body'))
        .fontColor($r('app.color.text_primary'))
        .width('100%')
      if (this.readmeText() !== '') {
        Text(this.readmeText())
          .fontSize(fsOf('bodySm'))
          .lineHeight(lhOf('bodySm'))
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
      }
    }
    .width('100%')
    .padding(16)
    .borderRadius(20)
    .backgroundColor($r('app.color.bg_surface'))
    .border({ width: 1, color: $r('app.color.line') })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  scopeBlock() {
    if (this.isInstalled()) {
      Column({ space: 12 }) {
        SectionHead({ title: '在哪些课程启用' })
        Column({ space: 12 }) {
          Segmented({
            options: this.scopeOptions(),
            value: this.scope(),
            onChange: (v: string) => this.setScope(v),
          })
          if (this.scope() === 'courses') {
            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.courses, (c: Course) => {
                Row() {
                  Chip({
                    label: c.name,
                    selected: this.hasCourse(c.id),
                    onTap: () => this.toggleCourse(c.id),
                  })
                }
                .margin({ right: 8, bottom: 8 })
              }, (c: Course) => `pc-${c.id}-${this.hasCourse(c.id) ? '1' : '0'}`)
            }
            .width('100%')
          }
        }
        .width('100%')
        .padding(16)
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  commandsBlock() {
    if (this.commands().length > 0) {
      Column({ space: 12 }) {
        SectionHead({ title: '命令' })
        Column() {
          ForEach(this.commands(), (c: PluginCommand, i: number) => {
            ItemRow({
              title: c.name,
              subtitle: c.description,
              trailing: 'none',
              divider: i > 0,
              clickable: false,
            })
          }, (c: PluginCommand) => `cmd-${c.name}`)
        }
        .width('100%')
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
        .clip(true)
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  qtypeBlock() {
    if (this.qtypes().length > 0) {
      Column({ space: 12 }) {
        SectionHead({ title: '题型' })
        Column() {
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(this.qtypes(), (t: PluginQType) => {
              Row() {
                Tag({ text: t.name })
              }
              .margin({ right: 8, bottom: 8 })
            }, (t: PluginQType) => `qt-${t.id}`)
          }
          .width('100%')
        }
        .width('100%')
        .padding(16)
        .borderRadius(20)
        .backgroundColor($r('app.color.bg_surface'))
        .border({ width: 1, color: $r('app.color.line') })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  @Builder
  permBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: '权限' })
      Column() {
        ForEach(this.permLines(), (l: string, i: number) => {
          ItemRow({
            title: l,
            icon: 'shield',
            iconTone: 'neutral',
            trailing: 'none',
            divider: i > 0,
            clickable: false,
          })
        }, (l: string) => `perm-${l}`)
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  usageBlock() {
    Column({ space: 12 }) {
      SectionHead({ title: '用量' })
      Column() {
        ItemRow({
          title: '本月',
          subtitle: this.costText(),
          value: this.usageValue(),
          trailing: 'none',
          clickable: false,
        })
      }
      .width('100%')
      .borderRadius(20)
      .backgroundColor($r('app.color.bg_surface'))
      .border({ width: 1, color: $r('app.color.line') })
      .clip(true)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  body() {
    if (this.error !== '' && this.p === null) {
      ErrorView({
        message: this.error,
        onRetry: () => {
          void this.load(true);
        },
      })
    } else if (this.p === null) {
      Column() {
        Skeleton({ boxHeight: 200, radius: 20 })
      }
      .width('100%')
    } else {
      Column({ space: 20 }) {
        this.actionRow()
        this.infoCard()
        this.scopeBlock()
        this.commandsBlock()
        this.qtypeBlock()
        this.permBlock()
        this.usageBlock()
        if (!this.isInstalled() && this.commands().length === 0 && this.qtypes().length === 0) {
          EmptyState({ icon: 'plugin', title: '安装后可以在对话里使用' })
        }
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
  }

  build() {
    Stack() {
      Column() {
        this.header()
        Scroll() {
          Row() {
            Column() {
              this.body()
            }
            .width('100%')
            .constraintSize({ maxWidth: 720 })
            .padding({ top: 4, bottom: 40 })
            .alignItems(HorizontalAlign.Start)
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

      if (this.installing !== null) {
        InstallSheet({
          plugin: this.installing as Plugin,
          onClose: () => {
            this.installing = null;
          },
        })
      }
    }
    .width('100%')
    .height('100%')
  }
}
