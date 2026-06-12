import { describe, it, expect, vi, beforeEach } from 'vitest';
import type { APIGatewayProxyEventV2, Context } from 'aws-lambda';
import { handler } from '../src/handler';

const event = (body: unknown) =>
  ({ body: JSON.stringify(body) }) as APIGatewayProxyEventV2;

const ctx = { awsRequestId: 'test-req-id' } as Context;

// A typical logged-in quote, the shape the vast majority of traffic has.
const order = {
  order: {
    items: [{ sku: 'TICKET-STD', unitPriceMinor: 4500, quantity: 2 }],
    customer: { id: 'cust-001', loyaltyId: 'GOLD' },
  },
};

describe('edge-api handler', () => {
  beforeEach(() => vi.restoreAllMocks());

  it('relays the quote and returns 200 when pricing-svc succeeds', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(
        async () =>
          new Response(JSON.stringify({ totalMinor: 9000 }), { status: 200 }),
      ),
    );
    const res = await handler(event(order), ctx);
    expect(res).toMatchObject({ statusCode: 200 });
  });

  it('returns 502 when pricing-svc fails with a 5xx', async () => {
    vi.stubGlobal('fetch', vi.fn(async () => new Response('boom', { status: 500 })));
    const res = await handler(event(order), ctx);
    expect(res).toMatchObject({ statusCode: 502 });
  });

  it('relays a 4xx rejection from pricing-svc untouched', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn(
        async () =>
          new Response(JSON.stringify({ error: 'unknown promo code' }), { status: 422 }),
      ),
    );
    const res = await handler(event(order), ctx);
    expect(res).toMatchObject({
      statusCode: 422,
      body: JSON.stringify({ error: 'unknown promo code' }),
    });
  });

  it('forwards the request body to pricing-svc unchanged', async () => {
    const fetchMock = vi.fn(
      async () => new Response(JSON.stringify({ totalMinor: 9000 }), { status: 200 }),
    );
    vi.stubGlobal('fetch', fetchMock);
    await handler(event(order), ctx);
    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining('/price'),
      expect.objectContaining({ body: JSON.stringify(order) }),
    );
  });
});
