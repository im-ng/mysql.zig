# mysql.zig Documentation

> These Markdown files are the source of the VitePress site. `bun run docs:dev`
> serves them locally; `bun run docs:build` publishes them. This page is the
> canonical hub; `docs/index.md` is the site home and `docs/start.md` is the
> published copy of this hub.

**Start here. This page is the map of the documentation.** Read the mental model
once, then follow the path that matches what you're doing: using the module
([guide](./guide.md)), looking up a symbol ([api](./api.md)), copying a working
program ([examples](./examples.md)), reading the internals
([architecture](./architecture.md)), or running it in production
([operations](./operations.md)).

---

## Mental model

mysql.zig is a Zig 0.17.0 module: a native MySQL / MariaDB client that speaks
the text protocol over a socket. It has no native C driver in the query path. It
supports `mysql_native_password` and `caching_sha2_password`, including the RSA
full-auth path on a plain socket.

The one idea that explains the rest of the design:

> [!IMPORTANT]
> **A `MySQL` value is either a pool or a session. A session pins one connection
> until `deinit`, so a transaction never leaks into another request.**

```mermaid
flowchart LR
    app[Application] -->|createSession| session[MySQL session]
    app -->|create| pool[MySQL pool]
    session -->|acquireConn| pool
    pool -->|own| conn[Connection]
    conn -->|COM_QUERY| server[(MySQL server)]
```

The caller supplies the allocator and the `std.Io`. The module keeps no global
state and starts no background thread. A connection opens lazily, on the first
call that needs one.

---

## Glossary

| Term | Meaning |
| ---- | ------- |
| **Module** | The `mysql` library root (`src/root.zig`), imported once by callers. |
| **Pool** | A `MySQL` value with `conn == null` and `pool == null`. It owns free connections. |
| **Session** | A `MySQL` value created from the pool. It pins one connection for queries and transactions. |
| **Connection** | One TCP socket, optionally upgraded to TLS, speaking the COM_QUERY text protocol. |
| **Config** | Host, port, credentials, database, pool size, and TLS mode chosen at `create` time. |
| **Row** | A caller-defined struct. Columns are decoded into fields by position. |
| **Placeholder** | A `?` in a statement, replaced with an escaped literal from the args tuple. |
| **SslMode** | `disabled`, `preferred`, `required`, `verify_ca`, or `verify_identity`. |

> [!NOTE]
> The glossary lives here. Other docs link back to this page instead of
> repeating these definitions.

---

## End-to-end path

```mermaid
sequenceDiagram
    participant App as Application
    participant Pool as MySQL pool
    participant Sess as MySQL session
    participant Conn as Connection
    participant DB as MySQL server

    App->>Pool: create(allocator, io, config)
    App->>Sess: createSession(allocator, pool)
    App->>Sess: queryRows(Row, stmt, args)
    Sess->>Pool: acquireConn
    Pool->>Conn: connect + handshake (first use)
    Conn->>DB: COM_QUERY
    DB-->>Conn: result set
    Conn-->>Sess: decoded rows
    Sess->>Pool: releaseConn
    Sess-->>App: []Row
    App->>Sess: deinit()
    App->>Pool: deinit()
```

In prose:

1. **Construct.** Call `mysql.MySQL.create(allocator, io, cfg)`. Nothing connects
   yet.
2. **Make a session.** Call `mysql.MySQL.createSession(allocator, pool)` once per
   request or unit of work.
3. **Call.** Use `queryRow`, `queryRows`, `execWithContext`, or the transaction
   methods from [api](./api.md). Pass a struct type for rows.
4. **Handle the result.** A query returns a slice you must free with the same
   allocator. Errors are values the caller chooses how to report.
5. **Tear down.** `session.deinit()` then `pool.deinit()`.

> [!WARNING]
> `BEGIN` pins a connection to the session. Call `commit()` or `rollback()`
> before dropping the session, or the connection stays checked out until the
> pool's acquire timeout expires.

---

## Doc map

| Read this to… | Doc |
| ------------- | --- |
| Learn the public API and use it in a first program | [guide](./guide.md) |
| Look up every public symbol, signature and error | [api](./api.md) |
| Copy a complete, buildable mini-app | [examples](./examples.md) |
| Understand the module layout and data flow | [architecture](./architecture.md) |
| Build, configure, run, observe and troubleshoot | [operations](./operations.md) |
| How the docs are written and checked | [documentation-guide](./documentation-guide.md) |
| Change history | [changelog](./changelog.md) |
| What is planned next | [roadmap](./roadmap.md) |

> [!NOTE]
> `changelog.md` and `roadmap.md` are historical notes at the repository root.
> `scripts/sync-docs.sh` copies them into `docs/` before a site build. When they
> disagree with this directory, trust `docs/`. The published starting page is
> [`start.md`](./start.md), generated from this file.
