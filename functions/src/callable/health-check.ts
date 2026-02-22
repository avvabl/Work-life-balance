import { onCall, CallableRequest } from "firebase-functions/v2/https";
import { logger } from "firebase-functions";

export const healthCheck = onCall(
  async (_request: CallableRequest): Promise<{ status: string; timestamp: string }> => {
    logger.info("Health check invoked");
    return {
      status: "ok",
      timestamp: new Date().toISOString(),
    };
  },
);
