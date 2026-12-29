import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../', import.meta.url));
const temporary = mkdtempSync(join(tmpdir(), 'healthfolio-assistant-queue-'));
try {
  const executable = join(temporary, 'assistant-queue');
  const compile = spawnSync(
    'swiftc',
    [
      'apps/mobile/ios/HealthFolio/SwiftUIPrototype/AssistantMessage.swift',
      'apps/mobile/ios/HealthFolio/SwiftUIPrototype/AssistantSendQueue.swift',
      'scripts/test-healthfolio-assistant-queue.swift',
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
