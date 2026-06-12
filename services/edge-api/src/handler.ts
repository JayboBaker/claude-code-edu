import type {
  APIGatewayProxyEventV2,
  APIGatewayProxyResultV2,
  Context,
} from 'aws-lambda';

const PRICING_SVC_URL = process.env.PRICING_SVC_URL ?? 'http://localhost:3001';

/**
 * edge-api Lambda. The public /quote entrypoint. It logs one request-metering
 * line (per-customer rate-limiting groundwork), forwards the order to
 * pricing-svc and relays the quote.
 *
 * When pricing-svc fails, edge-api returns 502 — but the *root cause* lives
 * downstream. In New Relic the distributed trace shows the error span in
 * pricing-svc, not here. That "symptom here, cause there" hop is the whole
 * point of the two-service topology.
 *
 * Like pricing-svc, the catch does NOT swallow failures — it re-throws, so an
 * edge-local crash still surfaces as a 500. It exists only to emit one
 * structured error log naming the relevant input field, which the NR extension
 * forwards to New Relic Logs correlated to the trace: failure paths
 * self-describe.
 */
export const handler = async (
  event: APIGatewayProxyEventV2,
  context: Context,
): Promise<APIGatewayProxyResultV2> => {
  const req = JSON.parse(event.body ?? '{}');
  try {
    // Request metering: one line per quote, keyed by customer.
    console.log(
      '%s',
      JSON.stringify({
        level: 'info',
        msg: 'quote requested',
        customerId: req.order.customer.id,
      }),
    );

    const res = await fetch(`${PRICING_SVC_URL}/price`, {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: event.body ?? '{}',
    });

    if (!res.ok) {
      // A 4xx from pricing-svc is a deliberate rejection of the input, not an
      // upstream failure — relay it untouched so the caller sees the real
      // classification. Only an upstream 5xx becomes our 502.
      if (res.status < 500) {
        return {
          statusCode: res.status,
          headers: { 'content-type': 'application/json' },
          body: await res.text(),
        };
      }
      return {
        statusCode: 502,
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ error: 'pricing upstream failed', upstream: res.status }),
      };
    }

    return {
      statusCode: 200,
      headers: { 'content-type': 'application/json' },
      body: await res.text(),
    };
  } catch (err) {
    console.error(
      '%s',
      JSON.stringify({
        level: 'error',
        msg: 'edge handler failed',
        error: err instanceof Error ? err.message : String(err),
        customerId: req?.order?.customer?.id ?? null,
        awsRequestId: context.awsRequestId,
      }),
    );
    throw err;
  }
};
