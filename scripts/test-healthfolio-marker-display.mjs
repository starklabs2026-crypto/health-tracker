import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const temporary = mkdtempSync(join(tmpdir(), 'healthfolio-marker-display-'));
try {
  const executable = join(temporary, 'marker-display');
  const compile = spawnSync(
    'swiftc',
    [
      'apps/mobile/ios/HealthFolio/SwiftUIPrototype/MarkerDisplay.swift',
      'apps/mobile/ios/HealthFolio/SwiftUIPrototype/FindingsSearch.swift',
      'scripts/test-healthfolio-marker-display.swift',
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
