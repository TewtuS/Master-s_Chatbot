# Next Chapter

A Flutter web app for exploring master's universities, with a source-reviewed program catalog and an administrator review desk.

## Run

```sh
flutter pub get
flutter run -d chrome
```

## Demo flow

Search universities or filter by field, select a school and a program, then ask the study guide a question. The guide uses a conservative, deterministic lookup of the selected program’s published catalog facts (or a clearly labelled saved snapshot). A missing answer automatically creates an in-session simulated alumni email with a dummy recipient, subject, original question and “Simulated sent” status. Open “View simulated email” to inspect the message. No email is sent or persisted. On narrow screens the chat sits below the profile.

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


## Alumni email simulation

To demonstrate both paths, open UBC and select Computer Science:

- Ask **Is the GRE required?** The catalog has a sourced answer; no email is created.
- Ask **What is student life like?** or **How is campus housing?** The missing-information path creates a **Simulated sent** card. Open its preview to inspect the message.

The email addresses end in `.invalid` and are fictional. There is no email provider, SMTP connection, `mailto` action or persistent outbox. Simulations stay only in the current chat session and reset when leaving the school or reloading. Loading errors are distinct from missing information: if neither the live catalog nor its saved snapshot can load, the guide asks you to retry and does not simulate an email. Program mismatches and multi-topic questions request clarification. This is a deterministic demonstration, not a connected AI model or alumni directory.
