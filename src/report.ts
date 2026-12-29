/** `process.report.excludeNetwork` (Node 20.13 and 22), absent from older Node typings. */
type Report = { excludeNetwork?: boolean };

/**
 * On Linux the Agent SDK learns whether the system runs musl from `process.report.getReport()`,
 * each time it starts a Claude Code process. By default that report also resolves the host name of
 * every open socket, with blocking DNS lookups on the main thread: with MCP servers connecting, pi
 * froze for 78 seconds on WSL, their requests timed out and pi closed them. Leaving the network
 * out of the report keeps the libc fields the SDK reads and makes the call take milliseconds.
 */
export function excludeNetworkFromReport(report: Report | null = (process.report as Report | undefined) ?? null): void {
	if (report) report.excludeNetwork = true;
}
