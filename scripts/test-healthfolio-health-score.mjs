import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const temporary = mkdtempSync(join(tmpdir(), 'healthfolio-health-score-'));
try {
  const executable = join(temporary, 'health-score');
  const compile = spawnSync(
    'swiftc',
    [
      'apps/mobile/ios/HealthFolio/SwiftUIPrototype/HealthScore.swift',
      'scripts/test-healthfolio-health-score.swift',
      '-o',
      executable,
    ],
    { cwd: root, stdio: 'inherit' },
  );
  if (compile.error) throw compile.error;
  if (compile.status !== 0) process.exit(compile.status ?? 1);
  const run = spawnSync(executable, [], { cwd: temporary, stdio: 'inherit', timeout: 30_000 });
  if (run.error) throw run.error;
  process.exitCode = run.status ?? 1;
} finally {
  rmSync(temporary, { recursive: true, force: true });
}
