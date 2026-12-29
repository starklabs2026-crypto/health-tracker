function normalizeUnitToken(unit: string): string {
  return unit
    .trim()
    .toLowerCase()
    .replace(/μ/g, 'µ')
    .replace(/mcg/g, 'µg')
    .replace(/u\/l/g, 'µl')
    .replace(/ul\b/g, 'µl')
    .replace(/cumm/g, 'µl')
    .replace(/\s+/g, '');
}

function isCellCountUnit(unit: string): boolean {
  const value = normalizeUnitToken(unit);
  return /^(?:cells\/)?(?:\/)?µl$/.test(value) || value === 'cells/µl' || value === '/µl';
}

export function scaledCellCountFactor(unit: string | null | undefined): number | null {
  const value = normalizeUnitToken(unit ?? '');
  if (!value) return null;
  if (/lakh/.test(value)) return 100_000;
  if (/(?:x|×|\*)?10(?:\^|\*\*)?9\/l/.test(value) || /10⁹\/l/.test(value)) return 1_000;
  if (/(?:x|×|\*)?10(?:\^|\*\*)?3\/(?:µl|ul)/.test(value) || /10³\/(?:µl|ul)/.test(value)) return 1_000;
  if (/thousand\/(?:µl|ul)/.test(value)) return 1_000;
  return null;
}

export function normalizeReadingToCatalogUnit(
  value: number,
  unit: string | null | undefined,
  catalogUnit: string,
): { value: number; unit: string } {
  if (!Number.isFinite(value)) return { value, unit: unit || catalogUnit };
  if (!isCellCountUnit(catalogUnit)) return { value, unit: unit || catalogUnit };
  const factor = scaledCellCountFactor(unit);
  if (factor === null) return { value, unit: unit || catalogUnit };
  return { value: Math.round(value * factor), unit: catalogUnit };
}
