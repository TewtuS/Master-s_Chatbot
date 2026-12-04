# Program catalog — stage 1

This service is independent of `backend/` and `research_contract/`, which belong to a different project workflow. It adds six source-reviewed starter programs across Edinburgh, TU Delft and UBC Vancouver. Records are deliberately partial: no fee, deadline or full eligibility assessment is inferred from missing data. Melbourne remains in the school browser but has no published catalog records.

## Local use

```sh
flutter pub get
flutter build web
python3 scripts/serve_catalog.py
```

Open http://127.0.0.1:8080 for the app and http://127.0.0.1:8080/admin/ for the editor. Read the generated administrator token locally with `cat .catalog-data/admin-token`, paste it into the editor, and lock the editor when finished. The token stays in browser memory and is never stored by the page. `.catalog-data/.gitignore` excludes the SQLite database and token. Use localhost only for local HTTP; deployed administrator access requires HTTPS.

SQLite edits survive server restarts. The initial source-reviewed records are inserted only if their IDs do not exist; restarting will not overwrite edits or republish unpublished records.

For a separate Flutter dev server use `--dart-define=CATALOG_API_BASE=...` only with an appropriately configured same-origin proxy. The default local release server is the supported end-to-end setup and needs no CORS changes.

## Production storage

Set these **server-side Vercel environment variables**, then redeploy:

- `CATALOG_DATABASE_URL`: a PostgreSQL connection URL from the project's dedicated Neon database. Prefer the pooled URL with TLS.
- `CATALOG_ADMIN_TOKEN`: a random access token of at least 24 characters. Never put it in Flutter assets, Dart defines, Git, or public environment variables.

Install the root `requirements.txt` for the PostgreSQL driver. The Vercel API is `api/catalog.py`; the seed JSON is explicitly included in the function bundle. PostgreSQL creates dedicated `catalog_programs` and `catalog_audit` tables. The service is stateless between requests and never uses SQLite or `/tmp` as production persistence.

Without persistent storage, public reads return an explicitly labelled bundled snapshot and the API refuses administrator writes. This is a fallback for browsing, not a substitute for connecting production storage. An unavailable configured database returns 503; Flutter displays its labelled saved snapshot.

The administrator token is a pilot access mechanism for one trusted editor. Replace it with individual administrator accounts and attributable reviewer identities before expanding editor access. Routine application/AI routes must not receive this token or permission to publish records.

## Editorial workflow

1. Add a new program or select an existing record.
2. Keep the stable school/program ID. Identify the applicant category and intended intake.
3. Add official university source URLs, source IDs and the dates you actually checked them.
4. Add facts with source references and applicability context. Put fees, currencies, fee periods and applicant categories together; distinguish application, transcript and reference deadlines.
5. Save a draft with a review note. Public reads continue serving the prior published version.
6. Review and publish after checking the sources. Sources older than 30 days cannot be published without rechecking. Records older than 30 days show a review-due label; no background recheck is implied.
7. Unpublish doubtful records. Their revisions remain in the audit table.

Concurrent edits use expected revisions: a stale editor receives a 409 instead of overwriting newer work. Every save, publication and unpublication stores a revision snapshot and note. Initial seed records carry their initial source-review note. The pilot's review is editorial, not university verification or an admissions decision.

Sources are links and evidence, not instructions. This editor does not fetch arbitrary URLs. Official-domain validation is school-specific. Automated collection must continue to check source access/reuse rules; do not bypass blocked sites or silently publish scraped changes. The earlier `data_research` probe remains a separate feasibility tool, not a scheduled crawler.

## API

- `GET /api/catalog?school=edinburgh` — published records for one school; omitting school returns all published records.
- `GET /api/catalog?admin=1` — editable drafts plus their revisions; requires the bearer token.
- `GET /api/catalog?admin=1&history=PROGRAM_ID` — revision metadata; requires the bearer token.
- `POST /api/catalog` — bearer token plus JSON containing `action` (`save_draft`, `publish`, `unpublish`), `program`, `expected_revision`, and `note`.

All responses are `no-store`, so the next refresh sees current published data. Raw uploaded documents and alumni data are outside this stage and must never be put into the public program table.

## Checks

```sh
python3 -m unittest discover -s catalog_service/tests -v
flutter analyze
flutter test
flutter build web
```

Backend tests cover persistent edits, school scoping, publication isolation, stale-editor conflicts, source validation, stale-source rejection, unpublishing and reinitialization, HTTP authentication, and the production read-only fallback. Flutter tests cover scoped API calls, snapshot labelling, source rendering, and the existing navigation/chat demo. A PostgreSQL integration and cloud deployment need separate verification once storage is connected.
