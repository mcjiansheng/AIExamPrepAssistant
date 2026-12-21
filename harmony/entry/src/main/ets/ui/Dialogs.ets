// 原生确认弹窗（AlertDialog）的薄封装：替代 Web 端的自定义确认对话框。
import { UIContext } from '@kit.ArkUI';

/** 两个按钮的确认框：取消（左）/ 确认（右，高亮）。 */
export function confirmDialog(ctx: UIContext, title: string, message: string, confirmLabel: string, onConfirm: () => void,
  cancelLabel: string = '取消', onCancel: () => void = () => {}): void {
  ctx.showAlertDialog({
    title: title,
    message: message,
    autoCancel: true,
    primaryButton: {
      value: cancelLabel,
      action: () => onCancel(),
    },
    secondaryButton: {
      value: confirmLabel,
      style: DialogButtonStyle.HIGHLIGHT,
      action: () => onConfirm(),
    },
  });
}

/** 单个确认按钮的提示框。 */
export function alertDialog(ctx: UIContext, title: string, message: string, buttonLabel: string = '知道了', onOk: () => void = () => {}): void {
  ctx.showAlertDialog({
    title: title,
    message: message,
    autoCancel: true,
    confirm: {
      value: buttonLabel,
      style: DialogButtonStyle.HIGHLIGHT,
      action: () => onOk(),
    },
  });
}
