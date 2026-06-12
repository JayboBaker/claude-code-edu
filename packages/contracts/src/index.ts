/**
 * Shared domain contracts for the claude-code-edu sample stack.
 *
 * A deliberately small slice of an ATG-shaped pricing flow: an order of line
 * items, an optional loyalty customer, and the quote that comes back. Money is
 * in MINOR units (pence), matching the real platform.
 */

export interface LineItem {
  sku: string;
  unitPriceMinor: number;
  quantity: number;
}

export interface Customer {
  id: string;
  /** Loyalty programme tier id, when the customer is enrolled. */
  loyaltyId?: string;
}

export interface Order {
  items: LineItem[];
  customer?: Customer;
  promoCode?: string;
}

export interface QuoteRequest {
  order: Order;
}

export interface QuoteResponse {
  currency: 'GBP';
  subtotalMinor: number;
  discountMinor: number;
  totalMinor: number;
}
