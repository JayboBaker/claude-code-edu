/**
 * Traffic generator. Sends a burst of /quote requests at the deployed (or
 * local) edge-api so the active fault produces a visible signal in New Relic.
 *
 * Driven by `make traffic`, which reads the stack URL and the (encoded) drawn
 * scenario from .stack.env. The output deliberately does NOT name the
 * scenario — finding out what's broken is the exercise (docs/02).
 *
 * Used twice in the flow: once to light up the bug for diagnosis (step 1), and
 * again after the fix to confirm nothing fails *unhandled* (step 8): `failed`
 * (5xx/network) must drop to zero, while `rejected` (4xx) picks up any inputs
 * the fixed code now deliberately refuses — both end states are a pass.
 */
import { FAULTS, trafficFor, type FaultId } from '@cc-edu/faults';

const BASE_URL = process.env.STACK_URL ?? 'http://localhost:3000';
const FAULT = process.env.FAULT ?? 'none';
const ROUNDS = Number(process.env.ROUNDS ?? 25);

if (FAULT !== 'none' && !(FAULT in FAULTS)) {
  console.error(`Unknown FAULT '${FAULT}'. Use an id from packages/faults, or 'none'.`);
  process.exit(1);
}

async function main(): Promise<void> {
  const requests = trafficFor(FAULT as FaultId | 'none');
  let ok = 0;
  let rejected = 0;
  let failed = 0;

  for (let round = 0; round < ROUNDS; round++) {
    for (const req of requests) {
      try {
        const res = await fetch(`${BASE_URL}/quote`, {
          method: 'POST',
          headers: { 'content-type': 'application/json' },
          body: JSON.stringify(req),
        });
        if (res.ok) ok++;
        else if (res.status < 500) rejected++;
        else failed++;
      } catch {
        failed++;
      }
    }
  }

  const total = ok + rejected + failed;
  console.log(`Sent ${total} requests to ${BASE_URL}`);
  console.log(`  ok:       ${ok}`);
  console.log(`  rejected: ${rejected}  (4xx — input deliberately refused; not a fault)`);
  console.log(
    `  failed:   ${failed}  (${total ? ((failed / total) * 100).toFixed(1) : '0.0'}% — 5xx or network: unhandled)`,
  );
  console.log('\nNow query New Relic — see docs/02-diagnose.md.');
}

void main();
