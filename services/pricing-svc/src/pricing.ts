import type { QuoteRequest, QuoteResponse } from '@cc-edu/contracts';

interface LoyaltyTier {
  rate: number;
  label: string;
}

/** The loyalty tiers pricing-svc knows how to discount. */
const LOYALTY_TIERS: Record<string, LoyaltyTier> = {
  BRONZE: { rate: 0, label: 'Bronze' },
  SILVER: { rate: 0.05, label: 'Silver' },
  GOLD: { rate: 0.1, label: 'Gold' },
};

interface Promo {
  percentOff: number;
  label: string;
}

/** The promo campaigns pricing-svc currently honours. */
const PROMOS: Record<string, Promo> = {
  SUMMER10: { percentOff: 10, label: 'Summer saver' },
  STAFF15: { percentOff: 15, label: 'Staff discount' },
};

export function priceOrder(req: QuoteRequest): QuoteResponse {
  const { items, customer } = req.order;

  const subtotalMinor = items.reduce(
    (sum, item) => sum + item.unitPriceMinor * item.quantity,
    0,
  );

  let discountRate = 0;
  if (customer?.loyaltyId) {
    const tier = LOYALTY_TIERS[customer.loyaltyId];
    discountRate = tier.rate;
  }
  if (req.order.promoCode) {
    const promo = PROMOS[req.order.promoCode];
    discountRate += promo.percentOff / 100;
  }

  const discountMinor = Math.round(subtotalMinor * discountRate);
  return {
    currency: 'GBP',
    subtotalMinor,
    discountMinor,
    totalMinor: subtotalMinor - discountMinor,
  };
}
