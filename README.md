# School Management System

A multi-school management platform for Kenyan schools: fees with M-Pesa, SMS, report cards and a parent portal.
The full plan is in [docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md).

| Folder | What |
|---|---|
| `backend/` | Phoenix 1.8 API: Absinthe GraphQL, Ecto/PostgreSQL, Oban |
| `frontend/` | Umi Max + Ant Design Pro, Apollo Client, GraphQL Codegen |
| `schema.graphql` | GraphQL SDL, dumped by the backend and read by frontend codegen |

## Requirements

- Erlang/OTP 26.2.2 and Elixir 1.18.4 (pinned in `.tool-versions`; `asdf install`)
- Node 22
- PostgreSQL on `localhost:5432` with user `postgres` / password `postgres`. Use a local install or `docker compose up -d postgres`.

## Run it

```bash
cd backend && mix setup && mix phx.server
```

`mix setup` loads demo data (Sunrise Academy). Use `mix ecto.reset` to start over.
Logins are at the top of `backend/priv/repo/seeds.exs`.

```bash
cd frontend && npm install && npm run codegen && npm run dev
```

- App: http://localhost:8000 (the dev server proxies `/api` to Phoenix on :4000)
- GraphQL Playground: http://localhost:4000/api/graphiql

## Testing

[docs/TESTING_GUIDE.md](docs/TESTING_GUIDE.md) walks through every Release 1 feature
by role (bursar, teacher, admin, parent), with expected results. Automated checks:

```bash
cd backend && mix test && mix credo --strict
```

```bash
cd frontend && npm run typecheck
```

## Configuration

| Env var | Effect |
|---|---|
| `AT_USERNAME`, `AT_API_KEY` | Send real SMS through Africa's Talking (`sandbox` username = sandbox). Without them, SMS go to the log. |
| `MPESA_SIMULATOR=true` | Allow the "Simulate a Paybill payment" tool (on by default in dev/test only). |
| `DATABASE_URL`, `SECRET_KEY_BASE`, `PHX_HOST` | Standard Phoenix production settings |

## Changing the GraphQL schema

1. Change types under `backend/lib/school_ms_web/schema/`.
2. Run `mix schema.dump` in `backend/`. This rewrites `../schema.graphql`.
3. Run `npm run codegen` in `frontend/`, or keep `npm run codegen:watch` running.

CI fails if `schema.graphql` is out of date.
