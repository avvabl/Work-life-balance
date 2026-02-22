jest.mock("firebase-functions/v2/https", () => ({
  onCall: (handler: (req: unknown) => unknown) => handler,
}));

jest.mock("firebase-functions", () => ({
  logger: {
    info: jest.fn(),
    error: jest.fn(),
    warn: jest.fn(),
  },
}));

import { healthCheck } from "../../src/callable/health-check";

describe("healthCheck", () => {
  it("returns status ok with a valid ISO timestamp", async () => {
    const beforeCall = new Date().toISOString();

    const handler = healthCheck as unknown as (
      req: unknown,
    ) => Promise<{ status: string; timestamp: string }>;
    const result = await handler({});

    const afterCall = new Date().toISOString();

    expect(result.status).toBe("ok");
    expect(typeof result.timestamp).toBe("string");
    expect(result.timestamp >= beforeCall).toBe(true);
    expect(result.timestamp <= afterCall).toBe(true);
    expect(new Date(result.timestamp).toISOString()).toBe(result.timestamp);
  });
});
