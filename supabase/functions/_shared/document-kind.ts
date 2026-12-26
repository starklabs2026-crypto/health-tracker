export const ALL_DOC_TYPES = [
  'lab_report',
  'prescription',
  'imaging_report',
  'discharge_summary',
  'vaccination_record',
  'other',
] as const;

export type DocumentKind = (typeof ALL_DOC_TYPES)[number];

const TYPE_ALIASES: Record<string, DocumentKind> = {
  lab_report: 'lab_report',
  lab: 'lab_report',
  labs: 'lab_report',
  blood: 'lab_report',
  blood_report: 'lab_report',
  blood_reports: 'lab_report',
  lab_reports: 'lab_report',
  pathology: 'lab_report',
  biochemistry: 'lab_report',
  prescription: 'prescription',
  prescriptions: 'prescription',
  rx: 'prescription',
  medicine: 'prescription',
  medication: 'prescription',
  medications: 'prescription',
  imaging_report: 'imaging_report',
  imaging: 'imaging_report',
  scan: 'imaging_report',
  scans: 'imaging_report',
  xray: 'imaging_report',
  x_ray: 'imaging_report',
  ct: 'imaging_report',
  ct_scan: 'imaging_report',
  mri: 'imaging_report',
  ultrasound: 'imaging_report',
  usg: 'imaging_report',
  radiology: 'imaging_report',
  discharge_summary: 'discharge_summary',
  discharge: 'discharge_summary',
  surgery: 'discharge_summary',
  vaccination_record: 'vaccination_record',
  vaccine: 'vaccination_record',
  vaccines: 'vaccination_record',
  vaccination: 'vaccination_record',
  other: 'other',
};

const PRESCRIPTION_PATTERN =
  /\b(rx|prescriptions?|medications?|medicines?|dosage|sig|tablets?|capsules?|syrups?)\b|\b(tab|cap)\.|\b(od|bd|tds|qid|hs|sos)\b/i;
const IMAGING_PATTERN =
  /\b(x-?rays?|mri|ultrasounds?|sonography|usg|radiology|mammograms?|dexa|ecg|ekg|echocardiograms?|echos?)\b|\bct(?:\s|-)?scans?\b|\bpet(?:\s|-)?scans?\b|\bct\b/i;
const LAB_PATTERN =
  /\b(blood reports?|lab reports?|cbc|lipid|hba1c|thyroid|tsh|lft|kft|pathology|biochemistry|urine|haemoglobin|hemoglobin|blood work)\b|\b(blood|lab|labs)\b/i;
const DISCHARGE_PATTERN = /\b(discharge(?:\s+summary)?|surgery|surgical|operative)\b/i;
const VACCINATION_PATTERN = /\b(vaccines?|vaccinations?|immuni[sz]ations?)\b/i;

export function normalizeDocumentKind(raw: string | null | undefined): DocumentKind {
  const value = (raw ?? '')
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '');
  if (!value) return 'other';
  if (TYPE_ALIASES[value]) return TYPE_ALIASES[value];
  if (value.includes('prescription') || value === 'rx') return 'prescription';
  if (
    value.includes('imaging') ||
    value.includes('xray') ||
    value.includes('x_ray') ||
    value.includes('mri') ||
    value.includes('ultrasound') ||
    value.includes('ct_scan')
  ) {
    return 'imaging_report';
  }
  if (value.includes('blood') || value.includes('lab_report') || value.includes('pathology')) {
    return 'lab_report';
  }
  if (value.includes('discharge') || value.includes('surgery')) return 'discharge_summary';
  if (value.includes('vaccin')) return 'vaccination_record';
  return 'other';
}

export function originalFileNameFromNotes(notes: string | null | undefined): string | null {
  const match = notes?.match(/^Original file:\s*(.+)$/im);
  return match?.[1]?.trim() || null;
}

export function inferDocumentKindFromText(text: string | null | undefined): DocumentKind {
  const value = (text ?? '').trim();
  if (!value) return 'other';
  if (VACCINATION_PATTERN.test(value)) return 'vaccination_record';
  if (DISCHARGE_PATTERN.test(value)) return 'discharge_summary';
  if (PRESCRIPTION_PATTERN.test(value)) return 'prescription';
  if (IMAGING_PATTERN.test(value)) return 'imaging_report';
  if (LAB_PATTERN.test(value)) return 'lab_report';
  return 'other';
}

export function resolveDocumentKind(input: {
  modelKind?: string | null;
  uploadKind?: string | null;
  fileName?: string | null;
  notes?: string | null;
  labName?: string | null;
  extraText?: string | null;
  readingCount?: number;
}): DocumentKind {
  const model = normalizeDocumentKind(input.modelKind);
  const upload = normalizeDocumentKind(input.uploadKind);
  const inferred = inferDocumentKindFromText(
    [
      input.fileName,
      originalFileNameFromNotes(input.notes),
      input.notes,
      input.labName,
      input.extraText,
    ]
      .filter((part): part is string => Boolean(part && part.trim()))
      .join(' '),
  );

  if (model !== 'other') {
    if (
      model === 'lab_report' &&
      (inferred === 'prescription' || inferred === 'imaging_report')
    ) {
      return inferred;
    }
    return model;
  }

  if (inferred !== 'other') return inferred;
  if (upload !== 'other') return upload;
  if ((input.readingCount ?? 0) > 0) return 'lab_report';
  return 'other';
}

export function resolveClientDocumentKind(input: {
  documentType?: string | null;
  title?: string | null;
  fileName?: string | null;
  notes?: string | null;
  labName?: string | null;
}): DocumentKind {
  const stored = normalizeDocumentKind(input.documentType);
  if (stored !== 'other') return stored;
  return inferDocumentKindFromText(
    [input.title, input.fileName, originalFileNameFromNotes(input.notes), input.notes, input.labName]
      .filter((part): part is string => Boolean(part && part.trim()))
      .join(' '),
  );
}
