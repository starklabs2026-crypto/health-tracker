import { DocType } from '@medical-tracker/shared-types';
import { describe, expect, it } from 'vitest';

import { inferDocTypeFromText, normalizeDocType, resolveClientDocType } from './documentKind';

describe('document category mapping', () => {
  it('maps legacy prescription, scan, and blood report type strings', () => {
    expect(normalizeDocType('Prescription')).toBe(DocType.Prescription);
    expect(normalizeDocType('rx')).toBe(DocType.Prescription);
    expect(normalizeDocType('CT Scan')).toBe(DocType.ImagingReport);
    expect(normalizeDocType('MRI')).toBe(DocType.ImagingReport);
    expect(normalizeDocType('X-Ray')).toBe(DocType.ImagingReport);
    expect(normalizeDocType('ultrasound')).toBe(DocType.ImagingReport);
    expect(normalizeDocType('Blood Report')).toBe(DocType.LabReport);
    expect(normalizeDocType('lab')).toBe(DocType.LabReport);
  });

  it('infers prescriptions, scans, and blood reports from titles and filenames', () => {
    expect(inferDocTypeFromText('Dr Mehta prescription tab 1 OD')).toBe(DocType.Prescription);
    expect(inferDocTypeFromText('chest-xray-report.pdf')).toBe(DocType.ImagingReport);
    expect(inferDocTypeFromText('MRI brain.pdf')).toBe(DocType.ImagingReport);
    expect(inferDocTypeFromText('CT scan abdomen')).toBe(DocType.ImagingReport);
    expect(inferDocTypeFromText('CBC blood report')).toBe(DocType.LabReport);
  });

  it('keeps a stored category and only infers when the stored type is other', () => {
    expect(
      resolveClientDocType({
        documentType: 'prescription',
        title: 'City Lab',
        fileName: 'report.pdf',
      }),
    ).toBe(DocType.Prescription);
    expect(
      resolveClientDocType({
        documentType: 'other',
        title: 'Apollo Pharmacy',
        fileName: 'rx-follow-up.jpg',
        notes: 'Original file: rx-follow-up.jpg',
      }),
    ).toBe(DocType.Prescription);
    expect(
      resolveClientDocType({
        documentType: 'other',
        fileName: 'report.pdf',
        notes: 'Original file: ultrasound-pelvis.pdf',
      }),
    ).toBe(DocType.ImagingReport);
  });
});
