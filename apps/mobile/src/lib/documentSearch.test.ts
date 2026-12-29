import { DocType, OcrStatus } from '@medical-tracker/shared-types';
import { describe, expect, it } from 'vitest';

import { documentMatchesQuery, documentSearchText } from './documentSearch';

describe('document search', () => {
  it('finds prescriptions by category even when the title is a pharmacy name', () => {
    const text = documentSearchText(
      {
        docType: DocType.Prescription,
        labName: 'Apollo Pharmacy',
        notes: 'Take as directed.',
        sourceDate: '2026-09-10',
        ocrStatus: OcrStatus.ReadyForReview,
      },
      'Apollo Pharmacy',
      'Ready',
      'Prescription',
    );
    expect(documentMatchesQuery(text, 'prescription')).toBe(true);
    expect(documentMatchesQuery(text, 'rx')).toBe(true);
  });

  it('does not treat a blood report as a prescription', () => {
    const text = documentSearchText(
      {
        docType: DocType.LabReport,
        labName: 'City Lab',
        notes: 'Haemoglobin 13.2',
        sourceDate: '2026-09-10',
        ocrStatus: OcrStatus.ReadyForReview,
      },
      'City Lab',
      'Ready',
      'Lab reports',
    );
    expect(documentMatchesQuery(text, 'prescription')).toBe(false);
  });
});
