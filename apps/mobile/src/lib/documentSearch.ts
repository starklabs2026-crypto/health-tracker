import { DocType, type DocumentSummary } from '@medical-tracker/shared-types';

const DOC_TYPE_ALIASES: Record<string, string[]> = {
  [DocType.LabReport]: ['blood', 'lab', 'lab report', 'lab reports', 'blood report', 'reports', 'cbc'],
  [DocType.Prescription]: ['prescription', 'prescriptions', 'rx', 'medicine', 'medication'],
  [DocType.ImagingReport]: ['imaging', 'xray', 'x-ray', 'ct', 'mri', 'scan', 'scans', 'ultrasound'],
  [DocType.DischargeSummary]: ['surgery', 'discharge', 'hospital'],
  [DocType.VaccinationRecord]: ['vaccine', 'vaccination'],
  [DocType.Other]: ['report', 'document'],
};

export function documentSearchText(
  item: Pick<DocumentSummary, 'docType' | 'labName' | 'notes' | 'sourceDate' | 'ocrStatus'>,
  title: string,
  statusLabel: string,
  typeLabel: string,
): string {
  return [
    title,
    typeLabel,
    item.docType,
    ...(DOC_TYPE_ALIASES[item.docType] ?? []),
    item.labName ?? '',
    item.notes ?? '',
    item.sourceDate,
    statusLabel,
  ]
    .join(' ')
    .toLowerCase();
}

export function documentMatchesQuery(searchText: string, query: string): boolean {
  const normalized = query.trim().toLowerCase();
  if (!normalized) return true;
  return searchText.includes(normalized);
}
