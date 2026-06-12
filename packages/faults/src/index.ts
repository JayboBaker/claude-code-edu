/**
 * The fault bank.
 *
 * Key idea: the sample code carries *latent* bugs that are benign until a
 * specific input reaches them. A fault does NOT swap in broken code — it tells
 * the traffic generator which triggering input to send. So the fix is a real
 * code change that makes the service robust to that input, and the symptom
 * disappears even with the fault flag still on.
 *
 * `make deploy` draws ONE fault at random and stashes it (encoded) in
 * .stack.env — reading this file tells you what *could* be wrong, but not
 * which scenario you drew. That answer lives in New Relic (docs/02).
 */
import type { QuoteRequest } from '@cc-edu/contracts';

export type FaultId = 'pricing-edge' | 'guest-checkout' | 'promo-unknown';

export interface Fault {
  id: FaultId;
  title: string;
  /** What the deployed symptom looks like in New Relic (the diagnosis target). */
  symptom: string;
  /** Requests the traffic generator mixes in to trigger this fault. */
  triggers: QuoteRequest[];
}

const order = (loyaltyId?: string, promoCode?: string): QuoteRequest => ({
  order: {
    items: [
      { sku: 'TICKET-STD', unitPriceMinor: 4500, quantity: 2 },
      { sku: 'BOOKING-FEE', unitPriceMinor: 350, quantity: 1 },
    ],
    customer: { id: 'cust-001', loyaltyId },
    promoCode,
  },
});

/** A guest quote: items only, nobody logged in. */
const guestOrder = (): QuoteRequest => ({
  order: {
    items: [{ sku: 'TICKET-STD', unitPriceMinor: 4500, quantity: 2 }],
  },
});

/** Baseline traffic every run sends. All of it should succeed. */
export const healthyTraffic: QuoteRequest[] = [
  order(),
  order('BRONZE'),
  order('SILVER'),
  order('GOLD'),
  order('SILVER', 'SUMMER10'),
];

export const FAULTS: Record<FaultId, Fault> = {
  'pricing-edge': {
    id: 'pricing-edge',
    title: 'Unknown loyalty tier 500s the quote',
    symptom:
      'edge-api returns 5xx on a fraction of /quote calls; the error span originates downstream in pricing-svc.',
    // 'PLATINUM' looks like a real tier but is absent from pricing-svc's table.
    triggers: [order('PLATINUM')],
  },
  'guest-checkout': {
    id: 'guest-checkout',
    title: 'Guest (anonymous) quote 500s at the edge',
    symptom:
      'edge-api itself fails on a fraction of /quote calls; pricing-svc is never reached, so the failing traces contain only one service.',
    // No customer at all — a guest asking for a quote before logging in.
    triggers: [guestOrder()],
  },
  'promo-unknown': {
    id: 'promo-unknown',
    title: 'Unknown promo code 500s the quote',
    symptom:
      'edge-api returns 5xx on a fraction of /quote calls; the error span originates downstream in pricing-svc — same span shape as a tier failure, the logs tell them apart.',
    // 'WELCOME20' looks like a real promo but is absent from pricing-svc's table.
    triggers: [order('GOLD', 'WELCOME20')],
  },
};

/** The request mix for a run: baseline traffic plus the chosen fault's triggers. */
export function trafficFor(fault: FaultId | 'none'): QuoteRequest[] {
  if (fault === 'none') return healthyTraffic;
  return [...healthyTraffic, ...FAULTS[fault].triggers];
}
