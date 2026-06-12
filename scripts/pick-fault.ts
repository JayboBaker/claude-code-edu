/**
 * Draws one fault id from the bank, uniformly at random. `make deploy` runs
 * this when no FAULT is given, so nobody picks (or knows) their own scenario.
 * The faults package stays the single source of truth for what's in the bank.
 */
import { FAULTS } from '@cc-edu/faults';

const ids = Object.keys(FAULTS);
console.log(ids[Math.floor(Math.random() * ids.length)]);
