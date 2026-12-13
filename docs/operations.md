# Operations

## What / Why

Local checks mirror CI: the same format check, Debug and ReleaseSafe tests,
example test and build, and docs build. Running them locally first keeps the
pipeline boring.

```mermaid
flowchart LR
    fmt[zig fmt --check] --> test[zig build test]
    test --> safe[zig build test -Doptimize=ReleaseSafe]
    safe --> ex[example: test + build]
    ex --> docs[bun run docs:build]
```

| Task | Command | Status |
| ---- | ------- | ------ |
| Format check | `zig fmt --check build.zig build.zig.zon src examples` | ✅ |
| Tests (Debug) | `zig build test` | ✅ |
| Tests (ReleaseSafe) | `zig build test -Doptimize=ReleaseSafe` | ✅ |
| Example tests and build | `cd examples/mysql-basic && zig build test && zig build` | ✅ |
| Docs | `bun install --frozen-lockfile && bun run docs:build` | ✅ |
| Deploy | Pages artifact upload and deploy on `push` to `main` only | ✅ |

Configuration lives in `configs/.env` with `MYSQL_`-prefixed keys. Every key is
commented out; copy the ones you need into your environment.

| Key | Meaning |
| --- | ------- |
| `MYSQL_LOG_LEVEL` | Application log level (not read by the driver). |
| `MYSQL_CONFIG_PATH` | Application config file path (not read by the driver). |
| `MYSQL_HOST`, `MYSQL_PORT` | Server address. |
| `MYSQL_USER`, `MYSQL_PASSWORD` | Credentials. |
| `MYSQL_NAME` | Database to select. |
| `MYSQL_SSL_MODE` | `disabled`, `preferred`, `required`, `verify_ca`, `verify_identity`. |
| `MYSQL_SSL_CA` | Path to the CA bundle used for verification. |
| `MYSQL_POOL_SIZE` | Maximum pooled connections (`Config.max`). |
| `MYSQL_RUN_QUERY` | Example gate for the `SELECT 1 AS one` smoke query. |
| `MYSQL_TODO` | Example gate for the live CRUD cycle. |
| `MYSQL_ENV_FILE` | Example-only path to a different `.env` file. |

> [!NOTE]
> The driver reads no environment variables itself. The example and consuming
> applications translate env keys into `Config`.

## Example first

```bash [shell]
zig fmt --check build.zig build.zig.zon src examples
zig build test
zig build test -Doptimize=ReleaseSafe
cd examples/mysql-basic && zig build test && zig build
bun install --frozen-lockfile && bun run docs:build
```

## Observing and troubleshooting

The driver writes one diagnostic line to stderr when it meets an unsupported
auth plugin. Everything else comes back as an error. Common failures:

| Symptom | Likely cause |
| ------- | ------------ |
| `MySqlAccessDenied` | Wrong user, password, or host grant. |
| `MySqlError` | Check the server's error text; malformed SQL is common. |
| `MySqlPoolExhausted` | A session held a connection for 30 seconds without `deinit`. |
| `error.NonNullColumnIsNull` | A nullable column was mapped to a non-optional field. |
| TLS handshake error | `ssl_ca` is missing, wrong, or the server has no TLS enabled. |
| `AlreadyInTransaction` | `begin()` was called twice on the same session. |

> [!WARNING]
> `connect_timeout_ms` is reserved and not enforced by this backend. A dead
> host is bounded by the OS connect timeout, not by that field. Add an external
> deadline if you need a hard limit.

## Trade-offs and limits

There is no coverage, benchmark, or cross-target job by default. Add one only
with a reason, and mirror it in CI in the same pass. The default `test` step is
offline; live-server tests are out of scope for this migration.

## See also

- [Architecture](./architecture.md)
- [API reference](./api.md)
- [Documentation hub](./README.md)
