// 文件 / 照片选择（替代 Web 端的 <input type="file"> 与拖放）。用系统 DocumentViewPicker 与 PhotoViewPicker（见官方文档 js-apis-file-picker.md、photopicker.md）。
import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { PickedFile } from '../../api/Api';

function baseName(uri: string): string {
  const clean = uri.split('?')[0];
  const idx = clean.lastIndexOf('/');
  const raw = idx >= 0 ? clean.slice(idx + 1) : clean;
  try {
    return decodeURIComponent(raw);
  } catch (e) {
    return raw;
  }
}

function mimeOf(name: string): string {
  const lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.pptx')) return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
  if (lower.endsWith('.ppt')) return 'application/vnd.ms-powerpoint';
  if (lower.endsWith('.docx')) return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  if (lower.endsWith('.doc')) return 'application/msword';
  if (lower.endsWith('.txt')) return 'text/plain';
  if (lower.endsWith('.md')) return 'text/markdown';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.heic')) return 'image/heic';
  return 'application/octet-stream';
}

function hasExt(name: string): boolean {
  const dot = name.lastIndexOf('.');
  return dot > 0 && dot < name.length - 1;
}

const SUFFIX_FILTERS: string[] = ['文档|.pdf,.ppt,.pptx,.doc,.docx,.txt,.md', '图片|.png,.jpg,.jpeg,.webp'];

/** 选文档（课件、作业、笔记等）；用户取消或失败时返回空数组 */
export async function pickDocuments(ctx: common.UIAbilityContext): Promise<PickedFile[]> {
  try {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 10;
    options.fileSuffixFilters = SUFFIX_FILTERS;
    const p = new picker.DocumentViewPicker(ctx);
    const uris: string[] = await p.select(options);
    const out: PickedFile[] = [];
    for (const uri of uris) {
      const name = baseName(uri);
      out.push({ name: name === '' ? `file_${out.length + 1}` : name, uri: uri, mime: mimeOf(name) });
    }
    return out;
  } catch (e) {
    return [];
  }
}

/** 从图库选照片；返回的 uri 是只读临时授权，可直接按 uri 打开复制 */
export async function pickPhotos(): Promise<PickedFile[]> {
  try {
    const options = new photoAccessHelper.PhotoSelectOptions();
    options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
    options.maxSelectNumber = 10;
    const p = new photoAccessHelper.PhotoViewPicker();
    const res = await p.select(options);
    const out: PickedFile[] = [];
    for (const uri of res.photoUris) {
      const raw = baseName(uri);
      const name = hasExt(raw) ? raw : `photo_${out.length + 1}.jpg`;
      out.push({ name: name, uri: uri, mime: mimeOf(name) });
    }
    return out;
  } catch (e) {
    return [];
  }
}
