# Domain model — organisation vs business vs client

Confusing "organisation" and "business" has caused real mistakes in this
codebase (a QA organisation was named after a role it does not play). These
definitions are normative; `AGENTS.md` carries the same glossary for agents
working in this workspace.

- **Organisation** — the tenant/provider that *uses the app* (sole trader or
  company). Owns `ndisRegistration` (the provider's own NDIS status, which
  drives the unregistered pricing policy), billing, employees and clients.
  Never name an organisation after a role it does not play.
- **Business** — an entity registered *under* an organisation via Admin
  Dashboard → Get Started → **Add Business** (`Business` model, collection
  `businesses`, scoped by `organizationId`). Typically the client's
  **plan management business**. It is not a tenant: no login, no
  registration status of its own. Clients link to it via
  `Client.businessName`.
- **Client** — a participant receiving supports.
- **SIL invoicing** — registered providers only, via the SIL module
  (roster-of-care invoice), never the standard invoice path.

## Seeding / QA rule

When creating test data, follow these roles: the org is the provider/tenant;
a plan-management entity is a Business added via Add Business and linked to
clients by name. If a prompt mixes the terms, ask which entity is meant
rather than guessing.

## Terminology convention (both directions)

- Say **organisation** when meaning the tenant/provider.
- Say **business** (or "PM business") when meaning a client's plan
  management entity.
- UI copy should keep the two distinct: organisation surfaces say
  "organisation"; business surfaces say "business".
