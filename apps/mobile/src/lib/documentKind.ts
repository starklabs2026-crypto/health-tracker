import { DocType } from '@medical-tracker/shared-types';

const TYPE_ALIASES: Record<string, DocType> = {
  lab_report: DocType.LabReport,
  lab: DocType.LabReport,
  labs: DocType.LabReport,
  blood: DocType.LabReport,
  blood_report: DocType.LabReport,
  blood_reports: DocType.LabReport,
  lab_reports: DocType.LabReport,
  pathology: DocType.LabReport,
  biochemistry: DocType.LabReport,
  prescription: DocType.Prescription,
  prescriptions: DocType.Prescription,
  rx: DocType.Prescription,
  medicine: DocType.Prescription,
  medication: DocType.Prescription,
  medications: DocType.Prescription,
  imaging_report: DocType.ImagingReport,
  imaging: DocType.ImagingReport,
  scan: DocType.ImagingReport,
  scans: DocType.ImagingReport,
  xray: DocType.ImagingReport,
  x_ray: DocType.ImagingReport,
  ct: DocType.ImagingReport,
  ct_scan: DocType.ImagingReport,
  mri: DocType.ImagingReport,
  ultrasound: DocType.ImagingReport,
  usg: DocType.ImagingReport,
  radiology: DocType.ImagingReport,
  discharge_summary: DocType.DischargeSummary,
  discharge: DocType.DischargeSummary,
  surgery: DocType.DischargeSummary,
  vaccination_record: DocType.VaccinationRecord,
  vaccine: DocType.VaccinationRecord,
  vaccines: DocType.VaccinationRecord,
  vaccination: DocType.VaccinationRecord,
  other: DocType.Other,
};

const PRESCRIPTION_PATTERN =
  /\b(rx|prescriptions?|medications?|medicines?|dosage|sig|tablets?|capsules?|syrups?)\b|\b(tab|cap)\.|\b(od|bd|tds|qid|hs|sos)\b/i;
const IMAGING_PATTERN =
  /\b(x-?rays?|mri|ultrasounds?|sonography|usg|radiology|mammograms?|dexa|ecg|ekg|echocardiograms?|echos?)\b|\bct(?:\s|-)?scans?\b|\bpet(?:\s|-)?scans?\b|\bct\b/i;
const LAB_PATTERN =
  /\b(blood reports?|lab reports?|cbc|lipid|hba1c|thyroid|tsh|lft|kft|pathology|biochemistry|urine|haemoglobin|hemoglobin|blood work)\b|\b(blood|lab|labs)\b/i;
const DISCHARGE_PATTERN = /\b(discharge(?:\s+summary)?|surgery|surgical|operative)\b/i;
const VACCINATION_PATTERN = /\b(vaccines?|vaccinations?|immuni[sz]ations?)\b/i;

export const DOC_TYPE_LABELS: Record<DocType, string> = {
  [DocType.LabReport]: 'Lab reports',
  [DocType.Prescription]: 'Prescriptions',
  [DocType.ImagingReport]: 'Scans and imaging',
  [DocType.DischargeSummary]: 'Surgery',
  [DocType.VaccinationRecord]: 'Vaccination',
  [DocType.Other]: 'Other reports',
};

function normalizeToken(raw: string | null | undefined): string {
  return (raw ?? '')
    .trim()
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '');
}

export function normalizeDocType(raw: string | null | undefined): DocType {
  const value = normalizeToken(raw);
  if (!value) return DocType.Other;
  if (TYPE_ALIASES[value]) return TYPE_ALIASES[value];
  if (value.includes('prescription')) return DocType.Prescription;
  if (
    value.includes('imaging') ||
    value.includes('xray') ||
    value.includes('x_ray') ||
    value.includes('mri') ||
    value.includes('ultrasound') ||
    value.includes('ct_scan')
  ) {
    return DocType.ImagingReport;
  }
  if (value.includes('blood') || value.includes('lab_report') || value.includes('pathology')) {
    return DocType.LabReport;
  }
  if (value.includes('discharge') || value.includes('surgery')) return DocType.DischargeSummary;
  if (value.includes('vaccin')) return DocType.VaccinationRecord;
  return DocType.Other;
}

export function inferDocTypeFromText(text: string | null | undefined): DocType {
  const value = (text ?? '').trim();
  if (!value) return DocType.Other;
  if (VACCINATION_PATTERN.test(value)) return DocType.VaccinationRecord;
  if (DISCHARGE_PATTERN.test(value)) return DocType.DischargeSummary;
  if (PRESCRIPTION_PATTERN.test(value)) return DocType.Prescription;
  if (IMAGING_PATTERN.test(value)) return DocType.ImagingReport;
  if (LAB_PATTERN.test(value)) return DocType.LabReport;
  return DocType.Other;
}

export function resolveClientDocType(input: {
  documentType?: string | null;
  title?: string | null;
  fileName?: string | null;
  notes?: string | null;
  labName?: string | null;
}): DocType {
  const stored = normalizeDocType(input.documentType);
  if (stored !== DocType.Other) return stored;
  return inferDocTypeFromText(
    [input.title, input.fileName, input.notes, input.labName].filter(Boolean).join(' '),
  );
}
