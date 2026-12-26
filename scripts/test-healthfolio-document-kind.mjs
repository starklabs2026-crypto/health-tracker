import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));

const tsx = spawnSync(
  'npx',
  ['--yes', 'tsx', '--eval', `
    import {
      inferDocumentKindFromText,
      normalizeDocumentKind,
      resolveClientDocumentKind,
      resolveDocumentKind,
    } from './supabase/functions/_shared/document-kind.ts';

    const cases = [
      [normalizeDocumentKind('Prescription'), 'prescription'],
      [normalizeDocumentKind('CT Scan'), 'imaging_report'],
      [normalizeDocumentKind('X-Ray'), 'imaging_report'],
      [normalizeDocumentKind('MRI'), 'imaging_report'],
      [normalizeDocumentKind('ultrasound'), 'imaging_report'],
      [normalizeDocumentKind('Blood Report'), 'lab_report'],
      [inferDocumentKindFromText('Rx: Tab metformin 500 mg BD'), 'prescription'],
      [inferDocumentKindFromText('chest x-ray report'), 'imaging_report'],
      [inferDocumentKindFromText('MRI brain with contrast'), 'imaging_report'],
      [inferDocumentKindFromText('USG abdomen'), 'imaging_report'],
      [inferDocumentKindFromText('CBC lipid profile HbA1c'), 'lab_report'],
      [resolveDocumentKind({ modelKind: 'other', uploadKind: 'other', fileName: 'rx-follow-up.jpg' }), 'prescription'],
      [resolveDocumentKind({ modelKind: 'other', uploadKind: 'other', notes: 'Original file: ct-scan-chest.pdf' }), 'imaging_report'],
      [resolveDocumentKind({ modelKind: 'other', uploadKind: 'other', labName: 'CBC blood report' }), 'lab_report'],
      [resolveDocumentKind({ modelKind: 'lab_report', uploadKind: 'other', fileName: 'prescription.jpg' }), 'prescription'],
      [resolveDocumentKind({ modelKind: 'other', uploadKind: 'imaging_report' }), 'imaging_report'],
      [resolveDocumentKind({ modelKind: 'other', uploadKind: 'other', readingCount: 8 }), 'lab_report'],
      [resolveClientDocumentKind({ documentType: 'other', fileName: 'mri-brain.pdf' }), 'imaging_report'],
      [resolveClientDocumentKind({ documentType: 'prescription', fileName: 'cbc.pdf' }), 'prescription'],
    ];

    for (const [actual, expected] of cases) {
      if (actual !== expected) {
        console.error('Expected', expected, 'but got', actual);
        process.exit(1);
      }
    }
    console.log('Document kind classification checks passed.');
  `],
  { cwd: root, encoding: 'utf8' },
);

if (tsx.status !== 0) {
  process.stderr.write(tsx.stderr || tsx.stdout || 'Document kind checks failed.\n');
  process.exit(tsx.status ?? 1);
}
process.stdout.write(tsx.stdout);

const temporary = mkdtempSync(join(tmpdir(), 'healthfolio-kind-tests-'));
try {
  const executable = join(temporary, 'record-kind');
  const compile = spawnSync(
    'swiftc',
    [
      'apps/mobile/ios/HealthFolio/SwiftUIPrototype/HealthRecordKind.swift',
      'apps/mobile/ios/HealthFolio/SwiftUIPrototype/HealthFolioRecordSearch.swift',
      'scripts/test-healthfolio-record-search.swift',
      '-o',
      executable,
    ],
    { cwd: root, stdio: 'inherit' },
  );
  if (compile.error) throw compile.error;
  if (compile.status !== 0) process.exit(compile.status ?? 1);
  const run = spawnSync(executable, [], { cwd: temporary, stdio: 'inherit', timeout: 30_000 });
  if (run.error) throw run.error;
  if (run.status !== 0) process.exit(run.status ?? 1);
} finally {
  rmSync(temporary, { recursive: true, force: true });
}
