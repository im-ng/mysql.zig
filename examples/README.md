# Examples

Standalone Zig 0.17 mini-apps that exercise the `mysql` public API. Each one
is its own package with a `build.zig`, `build.zig.zon`, `configs/.env` and
`readme.md`; it imports the library source by relative path.

| Example                                  | What it shows                                                              | Run                                             |
| ---------------------------------------- | -------------------------------------------------------------------------- | ----------------------------------------------- |
| [`mysql-basic`](./mysql-basic/readme.md) | Pool, session, typed query, transactions, full CRUD, env-driven TLS config | `cd mysql-basic && zig build test && zig build` |

From this directory, build the example with:

```bash [shell]
cd mysql-basic
zig build test
zig build
./zig-out/bin/mysql-basic
```

The binary prints a readiness message and does not connect. Set
`MYSQL_RUN_QUERY=1` plus the connection keys from `configs/.env` to run a real
`SELECT 1 AS one`. Set `MYSQL_TODO=1` instead to run a full create/read/update/
delete cycle against a live MySQL server.
