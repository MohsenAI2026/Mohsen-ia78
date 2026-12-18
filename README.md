# MOHSEN AI Android Assistant

A simple, professional Persian-first Flutter Android assistant with a provider selector for OpenAI, Google Gemini, and Anthropic Claude.

## App
- Persian right-to-left chat interface
- Provider selector: OpenAI / Gemini / Claude
- Sends chat requests to a configurable backend
- API keys are intended to stay on the backend, never in the APK

## Backend
A Cloudflare Worker implementation is in `backend/worker.js`.

Configure these Worker secrets:
- `APP_ACCESS_TOKEN`
- `OPENAI_API_KEY`
- `GEMINI_API_KEY`
- `ANTHROPIC_API_KEY`

Optional Worker variables let you select supported model IDs:
- `OPENAI_MODEL`
- `GEMINI_MODEL`
- `CLAUDE_MODEL`

The Worker rejects requests until `APP_ACCESS_TOKEN` is configured. Before production, add user authentication and rate limiting; do not put provider API keys or a permanent shared access token in the Android app.

## Deploy backend
1. Create a Cloudflare Worker.
2. Deploy the contents of `backend/worker.js`.
3. Add the secrets above in Worker Settings > Variables and Secrets.
4. Configure an authentication approach for app users before enabling public use.

## Build APK
The GitHub Actions workflow builds the APK on pushes to `main` or manually from Actions. Set the GitHub Actions repository variable `MOHSEN_AI_API_URL` to the deployed backend base URL before building.

## Important
The app now has the three-provider selection and backend request integration. Live AI responses require a deployed backend, valid provider API keys, and secure app authentication.
