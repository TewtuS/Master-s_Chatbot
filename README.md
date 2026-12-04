# Next Chapter

A Flutter web app for exploring master's universities, with a source-reviewed program catalog and an administrator review desk.

## Run

```sh
flutter pub get
flutter run -d chrome
```

## Demo flow

Search universities or filter by field, select a school, then ask the study guide about study options, location, or an application checklist. Questions outside the sample knowledge trigger an alumni-question placeholder. No email is sent or persisted. On narrow screens the chat sits below the profile.

School overview copy and chat replies remain illustrative. Program cards now load source-reviewed records from the catalog API, with an explicitly labelled bundled snapshot if live storage is unavailable. The catalog has persistent local SQLite storage, a PostgreSQL production adapter, administrator-token protection, draft/publish review, and revision history. AI and alumni email are not connected yet.

See [the catalog setup and workflow](catalog_service/README.md) to run the complete app and editor locally or connect production storage.

## Next implementation step

Keep the Flutter UI independent of a backend. A backend should retrieve verified school information with sources, answer only from that evidence, and offer a reviewed alumni question when the answer is missing. Alumni should opt in; email credentials and AI keys must stay on the server. Alumni responses should be reviewed and permissioned before becoming searchable knowledge. A chat UI library can replace the message presentation later without owning these workflows.

## Validate

```sh
flutter analyze
flutter test
flutter build web
```

## Deploy on Vercel

Import this GitHub repository into Vercel and select **Other** as the framework preset. Keep the repository root as the root directory. The committed `vercel.json` runs `scripts/vercel-build.sh` and serves `build/web`. The script installs the tagged Flutter 3.29.3 stable release, verifies the reported SDK version, resolves dependencies, and builds the release app. Local validation originally used Flutter 3.27 development; the Linux cloud build is a separate check. The first cloud build downloads the SDK and requires outbound network access. No environment variables are needed for this demo.

The original Flutter demo was deployed successfully. The new catalog API, production database connection, and administrator workflow require separate deployment verification; local checks do not establish cloud persistence.
