-- Speed up ParameterReading queries filtered by userId and ordered by recordedAt DESC (listReadings without parameterId)
CREATE INDEX IF NOT EXISTS "ParameterReading_userId_recordedAt_idx"
  ON public."ParameterReading" ("userId", "recordedAt" DESC);
