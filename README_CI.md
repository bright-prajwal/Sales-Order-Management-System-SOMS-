# CI/CD GitHub Actions for SOMS (Salesforce Order Management)

This repository includes a GitHub Actions workflow to deploy the `force-app` metadata to a Salesforce org and run Apex tests automatically when you push to `main` or trigger manually.

## What the workflow does
- Checks out the repo
- Installs the Salesforce CLI (`sfdx`)
- Authenticates to a Salesforce org (supports two methods: **SFDX_AUTH_URL** or **JWT**)
- Deploys metadata in `force-app`
- Runs Apex tests

## Secrets to configure in your GitHub repository
Go to your repository → Settings → Secrets and variables → Actions → New repository secret, and add one of the following authentication options:

### Option A — `SFDX_AUTH_URL` (recommended, simplest)
1. In your local machine: run `sfdx auth:web:login --setdefaultusername --setalias ci` and then `sfdx force:data:soql:query -q "SELECT Id FROM Organization LIMIT 1" -u ci` (to confirm)
2. Create an auth URL with `sfdx org:display --verbose -u ci` and copy the `sfdxAuthUrl:` value.
3. Add a secret named `SFDX_AUTH_URL` with that value.

### Option B — JWT-based auth (server-to-server)
Required secrets:
- `SF_CLIENT_ID` — the Consumer Key from your connected app
- `SF_JWT_KEY` — the contents of the certificate (private key) used for JWT (PEM format). Put the whole key (including BEGIN/END lines) as the secret.
- `SF_USERNAME` — the username of the target Salesforce user (must be authorized for the connected app)
- `SF_INSTANCE_URL` — optional, defaults to `https://login.salesforce.com` (use `https://test.salesforce.com` for sandboxes)

## Triggering the workflow
- Push to `main` branch to run automatically.
- Or run manually from GitHub UI: Actions → CI/CD — Deploy to Salesforce → Run workflow → Select branch → Run.

## Notes & tips
- The workflow installs `sfdx` via `npm install -g sfdx-cli`. For larger deployments you may want to use cached artifacts or official `setup-sfdx` actions.
- Make sure your connected app for JWT has the correct OAuth scopes and that the remote site/trusted IPs are configured if your org requires it.
- For long deployments, increase the `-w` wait timeout values in the deploy step.

