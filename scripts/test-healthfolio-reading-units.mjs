import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));

const tsx = spawnSync(
  'npx',
  ['--yes', 'tsx', '--eval', `
    import { mergeOcrSummary } from './supabase/functions/_shared/ocr-summary.ts';
    import { normalizeReadingToCatalogUnit } from './supabase/functions/_shared/reading-units.ts';

    const wbc = normalizeReadingToCatalogUnit(6.4, '10^3/uL', 'cells/µL');
    if (wbc.value !== 6400 || wbc.unit !== 'cells/µL') {
      console.error('WBC 10^3/uL must scale to cells/µL', wbc);
      process.exit(1);
    }
    const platelets = normalizeReadingToCatalogUnit(245, 'x10^3/uL', 'cells/µL');
    if (platelets.value !== 245000) {
      console.error('Platelets x10^3/uL must scale to cells/µL', platelets);
      process.exit(1);
    }
    const si = normalizeReadingToCatalogUnit(6.4, '10^9/L', 'cells/µL');
    if (si.value !== 6400) {
      console.error('10^9/L must scale to cells/µL', si);
      process.exit(1);
    }
    const lakh = normalizeReadingToCatalogUnit(2.45, 'lakh/cumm', 'cells/µL');
    if (lakh.value !== 245000) {
      console.error('lakh/cumm must scale to cells/µL', lakh);
      process.exit(1);
    }
    const thousand = normalizeReadingToCatalogUnit(6.4, 'thousand/uL', 'cells/µL');
    if (thousand.value !== 6400) {
      console.error('thousand/uL must scale to cells/µL', thousand);
      process.exit(1);
    }
    const already = normalizeReadingToCatalogUnit(6400, 'cells/µL', 'cells/µL');
    if (already.value !== 6400) {
      console.error('catalog units must stay unchanged', already);
      process.exit(1);
    }
    const hemoglobin = normalizeReadingToCatalogUnit(13.2, 'g/dL', 'g/dL');
    if (hemoglobin.value !== 13.2) {
      console.error('non-count units must stay unchanged', hemoglobin);
      process.exit(1);
    }

    const appended = mergeOcrSummary('Original file: ct.pdf', 'CT chest. No acute finding.', 'imaging_report');
    if (!appended?.includes('Original file: ct.pdf') || !appended.includes('OCR summary: CT chest. No acute finding.')) {
      console.error('OCR summary must append without clobbering user notes', appended);
      process.exit(1);
    }
    const skipped = mergeOcrSummary('Keep me', 'CBC panel', 'lab_report');
    if (skipped !== 'Keep me') {
      console.error('lab reports must not rewrite notes with a summary', skipped);
      process.exit(1);
    }
    console.log('Reading unit and OCR summary checks passed.');
  `],
  { cwd: root, encoding: 'utf8' },
);

if (tsx.status !== 0) {
  process.stderr.write(tsx.stderr || tsx.stdout || 'Reading unit checks failed.\n');
  process.exit(tsx.status ?? 1);
}
process.stdout.write(tsx.stdout);
assert.ok(true);
