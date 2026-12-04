# Wayfarer optional first-party service

Location features work without this server. The published app has an empty service base URL and ingestion token, so it does not send telemetry, country counts or support reports. The UI explains these unavailable services. Its separate public release feed and bug/feature links are configured for `lovie97/wayfarer` on GitHub; those features do not require this backend.

Requires Python 3.11+ and uses the standard library. Run `python3 -m unittest -v test_server.py` in this folder. To start locally, set a random `WAYFARER_SERVICE_TOKEN` of at least 24 characters and run `python3 server.py`. It binds `127.0.0.1:8765` and creates SQLite storage in the current directory.

Deployment is not performed here. Before exposing it, use HTTPS, disable proxy access logging for `/v1/install`, and set retention to match the app. The supplied server disables all request logs. The app's embedded ingestion token is public client configuration, not an administrator secret. There is no public diagnostics-reading endpoint; operators inspect reports locally by support code.

App build settings: `WAYFARER_SERVICE_BASE_URL`, `WAYFARER_SERVICE_TOKEN`, `WAYFARER_RELEASES_URL`, `WAYFARER_ISSUES_URL`, `WAYFARER_SUPPORT_RETENTION_DAYS`. Corresponding Info.plist keys begin with `Wayfarer`. HTTPS is required except localhost for development. Never include an administrator credential or signing key in app configuration.

- `POST /v1/events`: opt-in activity signals, fixed allowlist, 90-day retention.
- `POST /v1/install`: authenticated empty body, aggregate country totals. No raw IP is stored. Without GeoIP, country is `ZZ` (unknown). For actual country classification, install `geoip2`, obtain a licensed country database and set `WAYFARER_GEOIP_DATABASE`.
- `POST /v1/diagnostics`: explicit reviewed report, fixed fields, short support code, 14-day default retention via `--support-days`.
- `GET /v1/releases`: array from `--releases path.json`, empty when unset. Uses GitHub release fields `tag_name`, `html_url`, `body`, `draft`, `prerelease`. The app may use its own GitHub API feed directly.

Daily cleanup removes expired events/reports. Backups and proxy logs require a separate operator retention policy. Country-count deduplication uses the client's once-per-install success flag; it cannot prevent malicious repeats. Rate limits use an expiring salted in-memory IP digest. The server does not trust forwarded-IP headers: behind a proxy, country can resolve to the proxy unless an audited trusted-proxy strategy is added.
