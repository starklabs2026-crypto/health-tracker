import { RangeFlag, type ParameterReading } from '@medical-tracker/shared-types';

/**
 * Health score shown on the Today screen.
 *
 * The score is the share of this profile's latest marker results that sit
 * inside their reference range, with out-of-range results counting partially
 * (high/low) or barely (critical). Results older than a year are discounted a
 * little so a stale panel does not read the same as a recent one.
 *
 * It deliberately ignores how many documents were uploaded, how many panels
 * were covered, OCR confidence, and whether documents are still marked
 * "ready for review". Those describe the records, not the results, and in
 * production they saturate at the same values for almost every profile, which
 * made the old score land near 80 for everyone. Documents also never leave
 * "ready_for_review", so the old review penalty was effectively permanent.
 *
 * With no latest result that has a reference range, there is no score
 * (status "insufficient_data") instead of a made-up number.
 */

export type HealthScoreStatus = 'ready' | 'insufficient_data';

export interface HealthScoreResult {
  status: HealthScoreStatus;
  /** 0-100, or null when there is not enough data. */
  total: number | null;
  /** Latest result per marker (any range flag). */
  latestMarkers: number;
  /** Latest results that have a known reference-range flag. */
  rangedLatest: number;
  inRangeLatest: number;
  /** Latest ranged results flagged high, low, or critical. */
  flaggedLatest: number;
  criticalLatest: number;
  /** Score before the recency adjustment, 0-100. */
  markerScore: number | null;
  /** Multiplier applied for stale results (1 when recent). */
  recencyFactor: number;
  /** Newest recordedAt among the latest ranged results. */
  latestRecordedAt: string | null;
  recencyLabel: string;
}

export const HIGH_LOW_WEIGHT = 0.4;
export const CRITICAL_WEIGHT = 0.1;

const DAY_MS = 24 * 60 * 60 * 1000;

function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}

function normalizeFlag(flag: unknown): string {
  return typeof flag === 'string' ? flag.trim().toLowerCase() : '';
}

/** Weight for a ranged result, or null when the result has no usable range. */
export function rangeWeight(flag: unknown): number | null {
  const normalized = normalizeFlag(flag);
  if (normalized === RangeFlag.Normal) return 1;
  if (normalized === RangeFlag.High || normalized === RangeFlag.Low) return HIGH_LOW_WEIGHT;
  if (normalized === RangeFlag.Critical) return CRITICAL_WEIGHT;
  return null;
}

function timeOf(value: string | null | undefined): number {
  if (!value) return Number.NaN;
  return new Date(value).getTime();
}

/** Keep the newest reading per marker. Ties keep the first one seen. */
export function latestReadingsByParameter(readings: ParameterReading[]): ParameterReading[] {
  const latest = new Map<string, ParameterReading>();
  for (const reading of readings) {
    if ((reading.status as string) === 'dismissed') continue;
    const existing = latest.get(reading.parameterId);
    if (!existing) {
      latest.set(reading.parameterId, reading);
      continue;
    }
    const next = timeOf(reading.recordedAt);
    const current = timeOf(existing.recordedAt);
    if (Number.isNaN(current) || (!Number.isNaN(next) && next > current)) {
      latest.set(reading.parameterId, reading);
    }
  }
  return Array.from(latest.values());
}

export function recencyFactorFor(daysSinceLatest: number | null): number {
  if (daysSinceLatest === null || daysSinceLatest <= 365) return 1;
  if (daysSinceLatest <= 730) return 0.96;
  return 0.92;
}

export function computeHealthScore(
  readings: ParameterReading[],
  now: Date = new Date(),
): HealthScoreResult {
  const latest = latestReadingsByParameter(readings ?? []);
  const ranged = latest.filter((reading) => rangeWeight(reading.rangeFlag) !== null);
  const inRangeLatest = ranged.filter(
    (reading) => normalizeFlag(reading.rangeFlag) === RangeFlag.Normal,
  ).length;
  const criticalLatest = ranged.filter(
    (reading) => normalizeFlag(reading.rangeFlag) === RangeFlag.Critical,
  ).length;
  const flaggedLatest = ranged.length - inRangeLatest;

  if (ranged.length === 0) {
    return {
      status: 'insufficient_data',
      total: null,
      latestMarkers: latest.length,
      rangedLatest: 0,
      inRangeLatest: 0,
      flaggedLatest: 0,
      criticalLatest: 0,
      markerScore: null,
      recencyFactor: 1,
      latestRecordedAt: null,
      recencyLabel:
        latest.length > 0 ? 'No reference ranges for these results' : 'No marker results yet',
    };
  }

  const weightSum = ranged.reduce((sum, reading) => sum + (rangeWeight(reading.rangeFlag) ?? 0), 0);
  const markerAverage = weightSum / ranged.length;
  const markerScore = Math.round(markerAverage * 100);

  let newest: number | null = null;
  let newestIso: string | null = null;
  for (const reading of ranged) {
    const t = timeOf(reading.recordedAt);
    if (Number.isNaN(t)) continue;
    if (newest === null || t > newest) {
      newest = t;
      newestIso = reading.recordedAt;
    }
  }
  const daysSinceLatest = newest === null ? null : Math.floor((now.getTime() - newest) / DAY_MS);
  const recencyFactor = recencyFactorFor(daysSinceLatest);
  const total = clamp(Math.round(markerAverage * 100 * recencyFactor), 0, 100);

  let recencyLabel = 'Based on latest marker results';
  if (daysSinceLatest !== null && daysSinceLatest > 730) {
    recencyLabel = 'Latest results are over 2 years old';
  } else if (daysSinceLatest !== null && daysSinceLatest > 365) {
    recencyLabel = 'Latest results are over a year old';
  }

  return {
    status: 'ready',
    total,
    latestMarkers: latest.length,
    rangedLatest: ranged.length,
    inRangeLatest,
    flaggedLatest,
    criticalLatest,
    markerScore,
    recencyFactor,
    latestRecordedAt: newestIso,
    recencyLabel,
  };
}
