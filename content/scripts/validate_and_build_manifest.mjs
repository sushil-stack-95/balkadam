import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const contentRoot = path.resolve(__dirname, '..');
const packsDir = path.join(contentRoot, 'packs');
const distDir = path.join(contentRoot, 'dist');

const VALID_CATEGORIES = new Set(['fruits', 'animals', 'vegetables', 'birds', 'mythology']);
const PACK_FILES = [
  { packId: 'mvp_mythology', file: path.join(packsDir, 'mythology', 'mvp_mythology.json') },
  { packId: 'mvp_nature', file: path.join(packsDir, 'nature', 'mvp_nature.json') },
];

function assert(cond, msg) {
  if (!cond) {
    throw new Error(msg);
  }
}

function validateBilingualText(obj, label) {
  assert(obj && typeof obj.hi === 'string' && obj.hi.trim().length > 0, `${label}.hi missing`);
  assert(obj && typeof obj.en === 'string' && obj.en.trim().length > 0, `${label}.en missing`);
}

function validateBilingualAudio(obj, label) {
  validateBilingualText(obj, label);
  assert(obj.hi.endsWith('.opus'), `${label}.hi must use .opus format (got ${obj.hi})`);
  assert(obj.en.endsWith('.opus'), `${label}.en must use .opus format (got ${obj.en})`);
}

function validateItem(item, seenIds) {
  assert(item.schema_version === 2, `Item ${item.id}: schema_version must be 2`);
  assert(/^[a-z0-9_]+$/.test(item.id), `Invalid id: ${item.id}`);
  assert(!seenIds.has(item.id), `Duplicate id: ${item.id}`);
  seenIds.add(item.id);
  assert(VALID_CATEGORIES.has(item.category), `Item ${item.id}: invalid category ${item.category}`);
  assert(typeof item.pack_id === 'string' && item.pack_id.length > 0, `Item ${item.id}: missing pack_id`);
  assert(typeof item.image === 'string' && item.image.endsWith('.webp'), `Item ${item.id}: image must be .webp`);
  validateBilingualText(item.name, `${item.id}.name`);

  const tiers = item.age_content;
  assert(tiers && tiers['1_2'] && tiers['3_4'] && tiers['5_6'], `Item ${item.id}: missing age tiers`);

  validateBilingualText(tiers['1_2'].tagline, `${item.id}.1_2.tagline`);
  validateBilingualAudio(tiers['1_2'].audio, `${item.id}.1_2.audio`);

  validateBilingualText(tiers['3_4'].summary, `${item.id}.3_4.summary`);
  validateBilingualAudio(tiers['3_4'].audio, `${item.id}.3_4.audio`);

  validateBilingualText(tiers['5_6'].benefits_or_story, `${item.id}.5_6.benefits_or_story`);
  validateBilingualText(tiers['5_6'].care_or_moral, `${item.id}.5_6.care_or_moral`);
  validateBilingualAudio(tiers['5_6'].audio, `${item.id}.5_6.audio`);

  if (tiers['5_6'].quiz) {
    assert(Array.isArray(tiers['5_6'].quiz), `${item.id}.5_6.quiz must be array`);
    for (const [qi, q] of tiers['5_6'].quiz.entries()) {
      validateBilingualText(q.q, `${item.id}.quiz[${qi}].q`);
      assert(Array.isArray(q.options) && q.options.length >= 2, `${item.id}.quiz[${qi}].options invalid`);
      q.options.forEach((opt, oi) => validateBilingualText(opt, `${item.id}.quiz[${qi}].options[${oi}]`));
      assert(
        Number.isInteger(q.answer_index) && q.answer_index >= 0 && q.answer_index < q.options.length,
        `${item.id}.quiz[${qi}].answer_index out of range`
      );
    }
  }
}

function main() {
  fs.mkdirSync(distDir, { recursive: true });
  const seenIds = new Set();
  const manifests = [];

  for (const { packId, file } of PACK_FILES) {
    const raw = fs.readFileSync(file, 'utf8');
    const items = JSON.parse(raw);
    assert(Array.isArray(items) && items.length > 0, `${packId}: must be non-empty array`);
    items.forEach((item) => validateItem(item, seenIds));

    const hash = crypto.createHash('sha256').update(raw).digest('hex');
    const sizeBytes = Buffer.byteLength(raw, 'utf8');
    const freeCount = items.filter((i) => i.is_free_sample === true).length;

    manifests.push({
      pack_id: packId,
      version: '1.0.0',
      schema_version: 2,
      item_count: items.length,
      free_sample_count: freeCount,
      content_hash: hash,
      json_size_bytes: sizeBytes,
      cdn_url: `https://cdn.balkadam.vibears.in/packs/${packId}/1.0.0/pack.json`,
      published_at: new Date().toISOString(),
    });
  }

  const habitsRaw = fs.readFileSync(path.join(packsDir, 'habits', 'default_habits.json'), 'utf8');
  const habits = JSON.parse(habitsRaw);
  assert(Array.isArray(habits) && habits.length >= 3, 'default_habits.json invalid');
  habits.forEach((h) => validateBilingualText(h.title, `habit.${h.id}.title`));

  const manifestOut = {
    schema_version: 2,
    generated_at: new Date().toISOString(),
    packs: manifests,
    default_habits_hash: crypto.createHash('sha256').update(habitsRaw).digest('hex'),
    default_habits_count: habits.length,
  };

  fs.writeFileSync(path.join(distDir, 'manifest.json'), JSON.stringify(manifestOut, null, 2));
  console.log(`OK: Validated ${seenIds.size} content items & ${habits.length} default habits.`);
  manifests.forEach((m) =>
    console.log(`  - ${m.pack_id}: ${m.item_count} items (${m.free_sample_count} free), sha256=${m.content_hash.slice(0, 12)}...`)
  );
}

main();
