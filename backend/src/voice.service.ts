import fs from 'node:fs';
import path from 'node:path';
import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';

export interface VoiceSlotDefinition {
  slotId: string;
  filename: string;
  group: 'mythology' | 'nature_free' | 'nature_extra' | 'bonus';
  itemId: string;
  itemName: string;
  ageTier: '1_2' | '3_4' | '5_6' | 'all';
  lang: 'hi' | 'en';
  script: string;
}

export interface StoredVoiceMeta {
  slotId: string;
  storedFile: string;
  originalName: string;
  mimeType: string;
  sizeBytes: number;
  updatedAt: string;
  uploadedBy: string;
}

const MAX_UPLOAD_BYTES = 8 * 1024 * 1024; // 8 MB per clip
const ALLOWED_EXT = new Set(['.opus', '.mp3', '.wav', '.m4a', '.ogg', '.webm']);
const MIME_BY_EXT: Record<string, string> = {
  '.opus': 'audio/ogg; codecs=opus',
  '.ogg': 'audio/ogg',
  '.mp3': 'audio/mpeg',
  '.wav': 'audio/wav',
  '.m4a': 'audio/mp4',
  '.webm': 'audio/webm',
};

@Injectable()
export class VoiceService {
  readonly uploadDir: string;
  private readonly indexPath: string;
  readonly slots: VoiceSlotDefinition[];
  private readonly slotMap = new Map<string, VoiceSlotDefinition>();
  private index: Record<string, StoredVoiceMeta> = {};

  constructor() {
    this.uploadDir = path.resolve(__dirname, '../../uploads/voice');
    this.indexPath = path.join(this.uploadDir, 'index.json');
    this.slots = this.loadSlotDefinitions();
    for (const s of this.slots) this.slotMap.set(s.slotId, s);
    this.ensureStorageLoaded();
  }

  private ensureStorageLoaded(): void {
    fs.mkdirSync(this.uploadDir, { recursive: true });
    if (fs.existsSync(this.indexPath)) {
      try {
        this.index = JSON.parse(fs.readFileSync(this.indexPath, 'utf8')) as Record<
          string,
          StoredVoiceMeta
        >;
      } catch {
        this.index = {};
      }
    }
  }

  private saveIndex(): void {
    fs.mkdirSync(this.uploadDir, { recursive: true });
    fs.writeFileSync(this.indexPath, JSON.stringify(this.index, null, 2), 'utf8');
  }

  private loadSlotDefinitions(): VoiceSlotDefinition[] {
    const out: VoiceSlotDefinition[] = [];
    const contentRoot = path.resolve(__dirname, '../../content/packs');

    const loadPack = (relPath: string, isMyth: boolean) => {
      const full = path.join(contentRoot, relPath);
      if (!fs.existsSync(full)) return;
      const items = JSON.parse(fs.readFileSync(full, 'utf8')) as Array<Record<string, any>>;
      for (const item of items) {
        const group: VoiceSlotDefinition['group'] = isMyth
          ? 'mythology'
          : item.is_free_sample
            ? 'nature_free'
            : 'nature_extra';
        const itemName = `${item.name.en} / ${item.name.hi}`;
        const tiers: Array<{ key: '1_2' | '3_4' | '5_6'; textHi: string; textEn: string }> = [
          {
            key: '1_2',
            textHi: item.age_content['1_2'].tagline.hi,
            textEn: item.age_content['1_2'].tagline.en,
          },
          {
            key: '3_4',
            textHi: item.age_content['3_4'].summary.hi,
            textEn: item.age_content['3_4'].summary.en,
          },
          {
            key: '5_6',
            textHi: `${item.age_content['5_6'].benefits_or_story.hi} ${item.age_content['5_6'].care_or_moral.hi}`,
            textEn: `${item.age_content['5_6'].benefits_or_story.en} ${item.age_content['5_6'].care_or_moral.en}`,
          },
        ];

        for (const t of tiers) {
          for (const lang of ['hi', 'en'] as const) {
            const audioPath = String(item.age_content[t.key].audio[lang]);
            const filename = audioPath.split('/').pop() ?? `${item.id}_${t.key}_${lang}.opus`;
            out.push({
              slotId: `${item.id}__${t.key}__${lang}`,
              filename,
              group,
              itemId: item.id,
              itemName,
              ageTier: t.key,
              lang,
              script: lang === 'hi' ? t.textHi : t.textEn,
            });
          }
        }
      }
    };

    loadPack('mythology/mvp_mythology.json', true);
    loadPack('nature/mvp_nature.json', false);

    // Bonus celebration & bedtime voice slots
    const bonus: Array<{ id: string; label: string; hi: string; en: string }> = [
      {
        id: 'bonus_shabash',
        label: 'Shabash Praise',
        hi: 'शाबाश! बहुत अच्छा किया!',
        en: 'Shabash! Amazing job!',
      },
      {
        id: 'bonus_star',
        label: 'Golden Star Earned',
        hi: 'वाह! आपको एक गोल्डन स्टार मिला!',
        en: 'Yay! You earned a Golden Star!',
      },
      {
        id: 'bonus_bedtime',
        label: 'Bedtime Good Night',
        hi: 'धीरे-धीरे सांस लें… छोटू को नींद आ गई! शुभ रात्रि!',
        en: 'Breathe gently… Time to sleep! Good Night!',
      },
    ];
    for (const b of bonus) {
      out.push({
        slotId: `${b.id}__all__hi`,
        filename: `${b.id}_hi.opus`,
        group: 'bonus',
        itemId: b.id,
        itemName: b.label,
        ageTier: 'all',
        lang: 'hi',
        script: b.hi,
      });
      out.push({
        slotId: `${b.id}__all__en`,
        filename: `${b.id}_en.opus`,
        group: 'bonus',
        itemId: b.id,
        itemName: b.label,
        ageTier: 'all',
        lang: 'en',
        script: b.en,
      });
    }
    return out;
  }

  listSlotsWithStatus() {
    const items = this.slots.map((s) => {
      const meta = this.index[s.slotId];
      return {
        ...s,
        uploaded: Boolean(meta),
        url: meta ? `/api/v1/voice/files/${encodeURIComponent(meta.storedFile)}` : null,
        mimeType: meta?.mimeType ?? null,
        sizeBytes: meta?.sizeBytes ?? 0,
        originalName: meta?.originalName ?? null,
        updatedAt: meta?.updatedAt ?? null,
      };
    });
    const uploadedCount = items.filter((i) => i.uploaded).length;
    const priorityItems = items.filter((i) => i.group !== 'nature_extra');
    return {
      totalSlots: items.length,
      uploadedCount,
      priorityTotal: priorityItems.length,
      priorityUploaded: priorityItems.filter((i) => i.uploaded).length,
      slots: items,
    };
  }

  getPublicManifest() {
    const clips: Record<string, { url: string; mimeType: string; sizeBytes: number; updatedAt: string }> = {};
    for (const [slotId, meta] of Object.entries(this.index)) {
      clips[slotId] = {
        url: `/api/v1/voice/files/${encodeURIComponent(meta.storedFile)}`,
        mimeType: meta.mimeType,
        sizeBytes: meta.sizeBytes,
        updatedAt: meta.updatedAt,
      };
    }
    return { totalUploaded: Object.keys(clips).length, clips };
  }

  saveClip(
    slotId: string,
    input: { originalName?: string; mimeType?: string; dataBase64: string },
    uploadedBy: string,
  ) {
    if (!this.slotMap.has(slotId)) {
      throw new NotFoundException(`Unknown voice slot: ${slotId}`);
    }
    if (!input.dataBase64 || typeof input.dataBase64 !== 'string') {
      throw new BadRequestException('Audio dataBase64 is required.');
    }

    // Strip optional data URL prefix: data:audio/webm;base64,...
    const cleaned = input.dataBase64.includes(',')
      ? input.dataBase64.split(',').pop()!.trim()
      : input.dataBase64.trim();
    const buf = Buffer.from(cleaned, 'base64');
    if (buf.length === 0) {
      throw new BadRequestException('Empty audio file.');
    }
    if (buf.length > MAX_UPLOAD_BYTES) {
      throw new BadRequestException('Audio file exceeds 8 MB limit.');
    }

    const rawName = (input.originalName ?? `${slotId}.opus`).trim();
    const rawExt = path.extname(rawName).toLowerCase();
    let ext = ALLOWED_EXT.has(rawExt) ? rawExt : '';
    if (!ext && input.mimeType) {
      if (input.mimeType.includes('opus')) ext = '.opus';
      else if (input.mimeType.includes('ogg')) ext = '.ogg';
      else if (input.mimeType.includes('mpeg') || input.mimeType.includes('mp3')) ext = '.mp3';
      else if (input.mimeType.includes('wav')) ext = '.wav';
      else if (input.mimeType.includes('mp4') || input.mimeType.includes('m4a')) ext = '.m4a';
      else if (input.mimeType.includes('webm')) ext = '.webm';
    }
    if (!ext) {
      throw new BadRequestException(
        'Unsupported audio format. Use .opus, .mp3, .wav, .m4a, .ogg, or .webm.',
      );
    }

    // Remove previous file for this slot if extension changed
    const prev = this.index[slotId];
    if (prev) {
      const prevPath = path.join(this.uploadDir, path.basename(prev.storedFile));
      if (fs.existsSync(prevPath)) fs.unlinkSync(prevPath);
    }

    const storedFile = `${slotId}${ext}`;
    const fullPath = path.join(this.uploadDir, storedFile);
    fs.writeFileSync(fullPath, buf);

    const meta: StoredVoiceMeta = {
      slotId,
      storedFile,
      originalName: path.basename(rawName),
      mimeType: MIME_BY_EXT[ext] ?? input.mimeType ?? 'application/octet-stream',
      sizeBytes: buf.length,
      updatedAt: new Date().toISOString(),
      uploadedBy,
    };
    this.index[slotId] = meta;
    this.saveIndex();

    return {
      saved: true,
      slotId,
      url: `/api/v1/voice/files/${encodeURIComponent(storedFile)}`,
      sizeBytes: meta.sizeBytes,
      mimeType: meta.mimeType,
      updatedAt: meta.updatedAt,
    };
  }

  deleteClip(slotId: string) {
    if (!this.slotMap.has(slotId)) {
      throw new NotFoundException(`Unknown voice slot: ${slotId}`);
    }
    const prev = this.index[slotId];
    if (prev) {
      const fullPath = path.join(this.uploadDir, path.basename(prev.storedFile));
      if (fs.existsSync(fullPath)) fs.unlinkSync(fullPath);
      delete this.index[slotId];
      this.saveIndex();
    }
    return { deleted: true, slotId };
  }

  resolveAudioFilePath(storedFile: string): { filePath: string; mimeType: string } {
    const safeName = path.basename(storedFile);
    if (safeName !== storedFile || safeName.includes('..')) {
      throw new BadRequestException('Invalid file name.');
    }
    const ext = path.extname(safeName).toLowerCase();
    if (!ALLOWED_EXT.has(ext)) {
      throw new BadRequestException('Invalid audio extension.');
    }
    const filePath = path.join(this.uploadDir, safeName);
    if (!fs.existsSync(filePath)) {
      throw new NotFoundException('Voice clip not found.');
    }
    return { filePath, mimeType: MIME_BY_EXT[ext] ?? 'application/octet-stream' };
  }
}
