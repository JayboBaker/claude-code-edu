import { describe, it, expect } from 'vitest';
import { priceOrder } from '../src/pricing';
import type { QuoteRequest } from '@cc-edu/contracts';

const order = (loyaltyId?: string, promoCode?: string): QuoteRequest => ({
  order: {
    items: [{ sku: 'TICKET-STD', unitPriceMinor: 4500, quantity: 2 }],
    customer: loyaltyId ? { id: 'c1', loyaltyId } : { id: 'c1' },
    promoCode,
  },
});

describe('priceOrder', () => {
  it('sums line items with no loyalty discount', () => {
    expect(priceOrder(order()).totalMinor).toBe(9000);
  });

  it('applies a known loyalty tier', () => {
    expect(priceOrder(order('SILVER')).discountMinor).toBe(450);
    expect(priceOrder(order('GOLD')).totalMinor).toBe(8100);
  });

  it('treats BRONZE as a zero discount', () => {
    expect(priceOrder(order('BRONZE')).discountMinor).toBe(0);
  });

  it('applies a known promo code', () => {
    expect(priceOrder(order(undefined, 'SUMMER10')).discountMinor).toBe(900);
    expect(priceOrder(order(undefined, 'STAFF15')).totalMinor).toBe(7650);
  });

  it('stacks a promo on top of a loyalty discount', () => {
    // SILVER 5% + SUMMER10 10% = 15% of 9000
    expect(priceOrder(order('SILVER', 'SUMMER10')).discountMinor).toBe(1350);
  });
});
