# Architecture

## What / Why

The standalone module has no external project dependency. What remains is a
small set of files any Zig 0.17 application can import. The only C code is
OpenSSL, used for the optional TLS upgrade.

```mermaid
flowchart LR
    app[Application / example] -->|import mysql| root[src/root.zig<br/>public API]
    root --> driver[src/mysql.zig<br/>protocol + pool]
    driver --> rsa[src/rsa.zig<br/>RSA-OAEP auth]
    driver --> tls[src/tls/openssl.zig<br/>TLS upgrade]
    tls --> bindings[build/common.zig<br/>translate-c bindings]
    app --> demo[src/main.zig<br/>run demo]
    demo --> root
```

| Layer             | Lives in                           | Owns                                                                 |
| ----------------- | ---------------------------------- | -------------------------------------------------------------------- |
| Public API        | `src/root.zig`                     | Re-exports of `MySQL`, `Config`, `Connection`, `SslMode`.            |
| Protocol and pool | `src/mysql.zig`                    | Handshake, auth, packet codec, row decode, pool and sessions.        |
| RSA auth          | `src/rsa.zig`                      | PEM decode, SPKI parse, OAEP encryption for `caching_sha2_password`. |
| TLS               | `src/tls/openssl.zig`, `openssl.h` | `TlsStream` and the OpenSSL reader/writer adapters.                  |
| Build glue        | `build/common.zig`                 | `translate_c` binding generation and library wiring.                 |
| Demo              | `src/main.zig`                     | A pool that does not connect; built by `zig build run`.              |
| Example           | `examples/mysql-basic/`            | Standalone package that compiles the public API.                     |

The test module is separate from the demo module. It imports the same root so
inline tests exercise the public code path.

> [!IMPORTANT]
> **`create` and `createSession` allocate their structs. Each must be matched by
> exactly one `deinit`. Row slices and string fields are owned by the caller.**

## Example first

```bash [shell]
zig build test
zig build test -Doptimize=ReleaseSafe
cd examples/mysql-basic && zig build test && zig build
```

Both root test modes and the example build must pass before a change is done.

## Data flow

`MySQL.queryRows` checks out a connection from the pool, asks `Connection` to
send a `COM_QUERY`, reads the result set, and decodes each row into the caller's
struct by field order. 

The connection goes back to the pool even when decoding fails. `Connection` holds 
the active read and write interfaces; after a TLS upgrade they point at `TlsStream` 
instead of the raw socket.

A session pins one connection when it first queries and keeps it until
`deinit`, so `begin` / `commit` / `rollback` stay on the same socket.

## Trade-offs and limits

The design favors explicit lifetime over convenience. There is no process-wide
registry and no automatic teardown. Errors propagate with `try`; the driver
never logs and continues on a failed path. 

The pool caps acquisitions at 30 seconds and retries a fresh connection up to 
three times with a short backoff.

## See also

- [API reference](./api.md)
- [Guide](./guide.md)
- [Documentation hub](./README.md)
