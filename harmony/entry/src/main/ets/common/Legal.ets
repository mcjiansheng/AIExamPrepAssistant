// 协议与资料处理说明（移植自 client/src/pages/me/SettingsPages.tsx 的 LEGAL）：关于页全文展示，登录页点协议名弹出摘要。
export class LegalSection {
  id: string;
  title: string;
  body: string[];

  constructor(id: string, title: string, body: string[]) {
    this.id = id;
    this.title = title;
    this.body = body;
  }
}

export const LEGAL: LegalSection[] = [
  new LegalSection('terms', '用户协议', [
    '满格是大学生鸿蒙开发课程的作品，当前为测试版本，不对外收费。',
    '你上传的资料应当是你有权使用的学习资料；生成的讲解和题目仅供个人复习，可能有错误，以课件和老师的说法为准。',
    '正式上线前，本协议会由团队按相关法规补充完整后重新征得你的同意。',
  ]),
  new LegalSection('privacy', '隐私政策', [
    '我们收集：手机号（登录）、你创建的课程和上传的资料、作答和学习记录、与助手的对话、你填写的模型密钥（加密保存，不会返回给任何客户端）。',
    '这些信息只用于为你本人提供复习计划、出题、讲解和多设备同步，不出售、不用于训练模型。',
    '你可以随时导出全部数据，或注销账号；注销 7 天后数据会被删除，包括模型密钥。',
  ]),
  new LegalSection('data', '资料处理说明', [
    '整理资料、出题、核对和对话时，课件、照片和对话内容会发送给你自己选择并连接的模型服务商处理，按该服务商的规则收费和保存。',
    '文字识别在满格的服务端完成，图片不发给第三方；示例课程不调用任何模型。',
  ]),
];

export function legalById(id: string): LegalSection | null {
  for (const s of LEGAL) {
    if (s.id === id) return s;
  }
  return null;
}

export function legalText(id: string): string {
  const s = legalById(id);
  if (s === null) return '';
  return s.body.join('\n\n');
}
