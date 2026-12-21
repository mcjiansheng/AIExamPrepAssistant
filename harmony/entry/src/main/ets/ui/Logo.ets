// 品牌标记：2×2 圆角方块，右下角是「不稳」色（移植自 client/src/features/shell/AppShell.tsx 的 Logo）。
@ComponentV2
export struct Logo {
  @Param size: number = 28;

  cell(): number {
    return this.size / 2 - 2;
  }

  radius(): number {
    return (this.size / 2 - 2) * 0.25;
  }

  build() {
    Column({ space: 4 }) {
      Row({ space: 4 }) {
        Row()
          .width(this.cell())
          .height(this.cell())
          .borderRadius(this.radius())
          .backgroundColor($r('app.color.mastery_mastered'))
        Row()
          .width(this.cell())
          .height(this.cell())
          .borderRadius(this.radius())
          .backgroundColor($r('app.color.mastery_mastered'))
      }
      Row({ space: 4 }) {
        Row()
          .width(this.cell())
          .height(this.cell())
          .borderRadius(this.radius())
          .backgroundColor($r('app.color.mastery_mastered'))
        Row()
          .width(this.cell())
          .height(this.cell())
          .borderRadius(this.radius())
          .backgroundColor($r('app.color.mastery_shaky'))
      }
    }
    .width(this.size)
    .height(this.size)
  }
}
