import assert from "node:assert/strict";
import { describe, it } from "node:test";
import { getBuiltinModels } from "@earendil-works/pi-ai/providers/all";
import { claudeModels, startupModels } from "../src/models.ts";

describe("startup models (fork)", () => {
	it("offers every chat model of pi's built-in Anthropic catalog", () => {
		const builtin = getBuiltinModels("anthropic");
		const expected = builtin.filter((m) => !/-\d{8}$/.test(m.id)).map((m) => m.id);
		const ids = startupModels(builtin).map((m) => m.id);
		assert.ok(expected.length > 0);
		assert.deepEqual(ids, expected);
	});

	it("includes a model missing from the bundled snapshot", () => {
		const base = { reasoning: true, input: ["text"], cost: { input: 1, output: 1, cacheRead: 0, cacheWrite: 0 }, contextWindow: 1, maxTokens: 1 };
		const ids = startupModels([{ ...base, id: "claude-future-9", name: "Future", provider: "anthropic" }] as any).map((m) => m.id);
		assert.deepEqual(ids, ["claude-future-9"]);
	});

	it("falls back to the bundled snapshot", () => {
		const snapshot = claudeModels().map((m) => m.id);
		assert.deepEqual(startupModels(undefined).map((m) => m.id), snapshot);
		assert.deepEqual(startupModels([]).map((m) => m.id), snapshot);
	});
});
