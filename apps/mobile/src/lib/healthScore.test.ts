import { RangeFlag, ReadingStatus, type ParameterReading } from '@medical-tracker/shared-types';
import { describe, expect, it } from 'vitest';

import { computeHealthScore, latestReadingsByParameter } from './healthScore';

const NOW = new Date('2026-12-29T00:00:00.000Z');

let counter = 0;
function reading(
  parameterId: string,
  rangeFlag: RangeFlag,
  recordedAt = '2026-12-01T00:00:00.000Z',
  extra: Partial<ParameterReading> = {},
): ParameterReading {
  counter += 1;
  return {
    id: `r${counter}`,
    userId: 'profile',
    documentId: 'doc',
    parameterId,
    value: 1,
    unit: 'x',
    recordedAt,
    status: ReadingStatus.Confirmed,
    isUserVerified: false,
    confidenceScore: 0.95,
    rangeFlag,
    sourceRegion: null,
    createdByUserId: 'profile',
    lastEditedAt: null,
    ...extra,
  };
}

function panel(flags: RangeFlag[], recordedAt?: string): ParameterReading[] {
  return flags.map((flag, index) => reading(`p${index}`, flag, recordedAt));
}

describe('computeHealthScore', () => {
  it('returns no score when there are no readings', () => {
    const result = computeHealthScore([], NOW);
    expect(result.status).toBe('insufficient_data');
    expect(result.total).toBeNull();
  });

  it('returns no score when no latest result has a reference range', () => {
    const result = computeHealthScore(panel([RangeFlag.Unknown, RangeFlag.Unknown]), NOW);
    expect(result.status).toBe('insufficient_data');
    expect(result.total).toBeNull();
    expect(result.latestMarkers).toBe(2);
  });

  it('gives different scores to profiles with different marker results', () => {
    const allNormal = computeHealthScore(panel(Array(10).fill(RangeFlag.Normal)), NOW);
    const mostlyNormal = computeHealthScore(
      panel([...Array(8).fill(RangeFlag.Normal), RangeFlag.High, RangeFlag.Low]),
      NOW,
    );
    const mixed = computeHealthScore(
      panel([
        ...Array(6).fill(RangeFlag.Normal),
        RangeFlag.High,
        RangeFlag.High,
        RangeFlag.Low,
        RangeFlag.Critical,
      ]),
      NOW,
    );
    expect(allNormal.total).toBe(100);
    expect(mostlyNormal.total).toBe(88);
    expect(mixed.total).toBe(73);
    expect(new Set([allNormal.total, mostlyNormal.total, mixed.total]).size).toBe(3);
  });

  it('scores critical results lower than high or low results', () => {
    const high = computeHealthScore(panel([RangeFlag.Normal, RangeFlag.High]), NOW);
    const critical = computeHealthScore(panel([RangeFlag.Normal, RangeFlag.Critical]), NOW);
    expect(critical.total!).toBeLessThan(high.total!);
  });

  it('uses only the latest result for each marker', () => {
    const readings = [
      reading('glucose', RangeFlag.High, '2026-01-10T00:00:00.000Z'),
      reading('glucose', RangeFlag.Normal, '2026-12-10T00:00:00.000Z'),
      reading('glucose', RangeFlag.Low, '2025-06-10T00:00:00.000Z'),
    ];
    expect(latestReadingsByParameter(readings)).toHaveLength(1);
    const result = computeHealthScore(readings, NOW);
    expect(result.total).toBe(100);
    expect(result.rangedLatest).toBe(1);
  });

  it('ignores dismissed readings', () => {
    const readings = [
      reading('a', RangeFlag.Normal),
      reading('b', RangeFlag.Critical, '2026-12-02T00:00:00.000Z', {
        status: 'dismissed' as ReadingStatus,
      }),
    ];
    expect(computeHealthScore(readings, NOW).total).toBe(100);
  });

  it('does not depend on document counts, OCR confidence, or review state', () => {
    const base = panel([RangeFlag.Normal, RangeFlag.Normal, RangeFlag.High]);
    const other = base.map((r, i) => ({
      ...r,
      documentId: `other-doc-${i}`,
      confidenceScore: 0.4,
      isUserVerified: true,
    }));
    expect(computeHealthScore(other, NOW).total).toBe(computeHealthScore(base, NOW).total);
  });

  it('discounts results that are more than a year old', () => {
    const flags = [...Array(8).fill(RangeFlag.Normal), RangeFlag.High, RangeFlag.Low];
    const recent = computeHealthScore(panel(flags, '2026-11-01T00:00:00.000Z'), NOW);
    const old = computeHealthScore(panel(flags, '2025-06-01T00:00:00.000Z'), NOW);
    const veryOld = computeHealthScore(panel(flags, '2022-03-26T00:00:00.000Z'), NOW);
    expect(recent.recencyFactor).toBe(1);
    expect(old.total!).toBeLessThan(recent.total!);
    expect(veryOld.total!).toBeLessThan(old.total!);
    expect(veryOld.recencyLabel).toBe('Latest results are over 2 years old');
  });

  it('counts in-range and flagged latest results for the summary chips', () => {
    const result = computeHealthScore(
      panel([RangeFlag.Normal, RangeFlag.Normal, RangeFlag.Low, RangeFlag.Unknown]),
      NOW,
    );
    expect(result.rangedLatest).toBe(3);
    expect(result.inRangeLatest).toBe(2);
    expect(result.flaggedLatest).toBe(1);
    expect(result.latestMarkers).toBe(4);
  });
});
