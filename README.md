# Demo iOS (`demo--ios`)

Portal plus one product app on **Demo**. The product app starts as a guest storefront. After a password, the menu follows the active application group.

## Layout

- `Demo/` — the product application. `Generated/` is replaced every generation. `Custom/` is kept.
- Analysis applications share that one product target. Set CombineProductApps to false to emit one folder per application.
- `Portal/` — portal target. `Generated/` is replaced every generation. `Custom/` is kept.
- `Shared/` — shell and components, compiled into every target.
- `Clients/` — Swift OpenAPI package (`openapi.json` per module; **no committed `GeneratedSources`**)
- `ci_scripts/ci_post_clone.sh` — enables SPM OpenAPIGenerator on Xcode Cloud

## Clients

Unix/Linux generate writes OpenAPI inputs only. Xcode Cloud (or local Xcode) runs the
`swift-openapi-generator` **build plugin** to produce client types at build time.

## Gateway

- Release / Cloud: `https://demo-gateway.quickcode.net`
- Debug: local compose gateway from generation

Do not put backend secrets (JWT, DB, blob) in this repo.