/**
 * Bundles each service handler into a single CJS file for Lambda packaging.
 * esbuild follows the pnpm workspace symlinks for @cc-edu/* into their TS
 * source, so there is no separate per-package build step.
 */
import { build } from 'esbuild';

const services = ['edge-api', 'pricing-svc'];

for (const svc of services) {
  await build({
    entryPoints: [`services/${svc}/src/handler.ts`],
    bundle: true,
    platform: 'node',
    target: 'node20',
    format: 'cjs',
    outfile: `services/${svc}/dist/handler.js`,
    logLevel: 'info',
  });
  console.log(`built ${svc}`);
}
