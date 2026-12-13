# Changelog

> [!NOTE]
> This is the timeline: what shipped, and how it was verified. Current behavior
> lives in [`docs/`](./start.md) (published as mysql.zig Docs). When this
> file and `docs/` disagree, trust `docs/`.

## 2026 — Initial scaffold

- Created the Zig 0.17.0 package: `build.zig`, `build.zig.zon`, `src/root.zig`, `src/main.zig`.
- Added the minimal Makefile targets, commented config template, and docs sync script.
- Added the CI pipeline: fmt check, Debug and ReleaseSafe tests, example builds, frozen-lockfile docs build, and gated Pages deploy.
- Verified with `zig fmt --check`, brace and catch audits, `zig build test` in Debug and ReleaseSafe, example builds, and `bun run docs:build`.

## 0.1.0 — MySQL driver port

- Extracted the MySQL driver into `src/mysql.zig` and its RSA helper into
  `src/rsa.zig`. The public API keeps its names and method signatures:
  `Config`, `Connection`, `MySQL`, and `SslMode`.
- Replaced the unused context parameter with `anytype`, so callers can pass any
  context value without an external import.
- Added the bundled TLS layer: `src/tls/openssl.zig`, `openssl.h`, and
  `build/common.zig` generate the OpenSSL bindings with `translate_c`. All five
  `SslMode` values are available, including `verify_ca` and `verify_identity`.
- Re-exported the driver from `src/root.zig` and turned `src/main.zig` into a
  pool demo that runs without a server.
- Rewrote the docs and `examples/mysql-basic` against the real API. The example
  is a standalone package with its own `translate_c` wiring and an opt-in
  `MYSQL_RUN_QUERY` gate for a live round-trip.
- Fixed the example commands in CI, the Makefile, and `AGENTS.md` to use
  `examples/mysql-basic`, where the example's `build.zig` actually lives. The
  example now has its own `test` step.
- Verified with `zig fmt --check`, brace and catch audits, `zig build test` in
  Debug and ReleaseSafe, `cd examples/mysql-basic && zig build test && zig build`,
  `zig build run`, `bun install --frozen-lockfile`, `bun run docs:build`, and the
  bootstrap audit.
