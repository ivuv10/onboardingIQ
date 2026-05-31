# OnboardIQ

Internal vendor onboarding tool for LiveU. Browser-based application with per-user vendor visibility powered by **Authentik SSO** through Coolify's Traefik proxy.

## What it does

Routes new vendor requests through an intake wizard, generates the right legal documents by service type (SaaS / Professional Services / Hardware / Freelancer), and tracks status across Legal, Security, Finance, and Procurement queues.

## How auth works (production)

OnboardIQ does **not** manage passwords or users internally. Identity comes from the proxy:

```
User → Traefik → Authentik (login + SSO to LiveU AD) → OnboardIQ container
                     ↓
            Injects HTTP headers:
              X-Authentik-Email
              X-Authentik-Name
              X-Authentik-Groups
```

Nginx reads these headers, substitutes them into `<meta>` tags in `index.html`, and the app reads them on load. There is no login form in the app.

### Admin vs Requester

A user is treated as **admin** if their Authentik groups contain any of:
- `admin`
- `onboardiq-admin`
- `procurement`
- `procurement-admin`

Otherwise they are a **requester** and only see vendors they themselves created.

To change which groups grant admin, edit `currentUser()` in `index.html` (search for `adminGroups`).

## Local development (no auth)

When running locally without a proxy, the meta tags remain as literal `$auth_email` strings. The app detects this and falls back to a **dev user** with admin role. The UI shows a yellow "⚠ DEV MODE" badge on the user chip so you don't forget you're not authenticated.

To test locally:

```bash
docker compose up --build
open http://localhost:8080
```

Or open `index.html` directly in a browser — no Docker needed for frontend work.

## Files

```
onboardiq/
├── index.html           # The application
├── Dockerfile           # Container build (Nginx Alpine)
├── nginx.conf           # Web server config + Authentik header injection
├── docker-compose.yml   # Local testing
├── .dockerignore
├── .gitignore
└── README.md            # This file
```

## Deployment to Coolify

### 1. Push to GitLab
```bash
git add .
git commit -m "OnboardIQ — initial deployment"
git push origin main
```

### 2. Create the app in Coolify
- **New Resource → Application** → connect this GitLab repo
- **Build Pack:** Dockerfile (auto-detected)
- **Port:** 80
- **Domain:** assigned by IT (e.g. `onboardiq.internal.liveu.tv`)
- Deploy

### 3. Protect with Authentik (one-time setup by IT/DevOps)

This is what gives the app real auth.

In Authentik:
- Create a **Proxy Provider** for `onboardiq.internal.liveu.tv` in forward-auth mode
- Create an **Application** linked to the provider
- Bind the application to the **LiveU users group** (and any other group that should have access)
- Optionally create an `onboardiq-admin` group and put admins in it

In Coolify / Traefik:
- Apply the Authentik forward-auth middleware to the OnboardIQ service. See [Coolify docs on Authentik forward auth](https://coolify.io/docs/knowledge-base/proxy/traefik/protect-services-with-authentik).

Once configured, visiting the URL prompts Authentik login. After successful auth, headers are injected and the app loads with the correct identity.

## Data storage

Currently **localStorage in the browser**. Each user sees their own data on their own device. There is no shared backend yet.

**Roadmap — Phase 2:** add a backend (Node.js or Python TBD with team) + Postgres for shared, multi-user persistent data. The identity layer (Authentik headers) stays exactly the same — the backend reads the same headers to authorize API calls.

## Owner
Niv Gal — Global Procurement Director, LiveU
