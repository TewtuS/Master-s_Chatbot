# Current production interface

This directory preserves the static NextChapter interface currently deployed at masterchatbot.vercel.app, recovered from the production deployment on 8 December 2026. It includes the existing 105-program catalog and navigation. The legacy Flutter prototype remains elsewhere in this repository.

The alumni fallback now opens a question form with a Send question action, followed by a full Email sent confirmation view. The view includes the original question, university/program context, reference, timestamp and navigation back to chat or saved alumni requests. Keeping a browser-local copy is optional. The send action remains a local prototype interaction: no external email provider is called. Only its presentation has changed to production-style copy.

Run locally with `python3 -m http.server 3000 --directory production_site/public`.

For a Vercel deployment, use `production_site` as the deployment root; its `vercel.json` serves `public`. This directory is independent of the repository-root Flutter build configuration. Verify the preview before promoting it to the established masterchatbot production project.
