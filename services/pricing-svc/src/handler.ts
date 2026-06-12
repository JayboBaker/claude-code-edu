import type {
  APIGatewayProxyEventV2,
  APIGatewayProxyResultV2,
  Context,
} from 'aws-lambda';
import { priceOrder } from './pricing';

/**
 * pricing-svc Lambda. Prices an order and returns a quote.
 *
 * priceOrder is called unguarded on purpose: when it throws on the edge input,
 * the failure surfaces as a 500 and an error span in New Relic — which is the
 * thing the learner traces back from edge-api.
 *
 * The try/catch does NOT swallow the fault — it re-throws, so the 5xx and the
 * error span are unchanged. It exists only to attach the *triggering input* to
 * telemetry. A span carries "HTTP 500" but not which input caused it, and
 * New Relic doesn't record request bodies — so without this the offending
 * loyaltyId/promoCode is invisible in NR. We emit one structured error log
 * naming just those fields (the NR extension forwards function logs to New
 * Relic Logs, correlated to the trace), so step 02 reads the trigger straight
 * from NR — no CloudWatch hop. Capturing the few relevant attributes, not the
 * whole body, is the point: instrument the failure path so it self-describes.
 */
export const handler = async (
  event: APIGatewayProxyEventV2,
  context: Context,
): Promise<APIGatewayProxyResultV2> => {
  const req = JSON.parse(event.body ?? '{}');
  try {
    const quote = priceOrder(req);
    return {
      statusCode: 200,
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(quote),
    };
  } catch (err) {
    console.error(
      '%s',
      JSON.stringify({
        level: 'error',
        msg: 'priceOrder failed',
        error: err instanceof Error ? err.message : String(err),
        loyaltyId: req?.order?.customer?.loyaltyId ?? null,
        promoCode: req?.order?.promoCode ?? null,
        awsRequestId: context.awsRequestId,
      }),
    );
    throw err;
  }
};
