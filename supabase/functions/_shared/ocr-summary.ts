const OCR_SUMMARY_PREFIX = 'OCR summary:';

export function mergeOcrSummary(
  existingNotes: string | null | undefined,
  summary: string | null | undefined,
  docType: string,
): string | null {
  const current = existingNotes?.trim() || null;
  if (docType === 'lab_report') return current;
  const cleaned = summary?.replace(/\s+/g, ' ').trim().slice(0, 800) ?? '';
  if (!cleaned) return current;
  const line = `${OCR_SUMMARY_PREFIX} ${cleaned}`;
  if (!current) return line;
  if (current.includes(OCR_SUMMARY_PREFIX)) {
    return current.replace(/OCR summary:[\s\S]*$/m, line).trim();
  }
  return `${current}\n\n${line}`;
}
