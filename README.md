# Azure Hub-and-Spoke Landing Zone + Web App (Terraform)

A secure Azure environment built entirely with **Terraform** and deployed through **GitHub Actions**, hosting a Next.js + PostgreSQL web app. One pipeline run builds the whole environment — network, firewall router, private database, secrets, HTTPS, monitoring — with **zero manual steps**, and one run destroys it to keep cost near $0.

> The web app is the example dashboard from Vercel's [Next.js Learn course](https://nextjs.org/learn). **My work is the cloud platform around it**: networking, security, automation, CI/CD, monitoring and disaster recovery.

---

## Architecture

```mermaid
flowchart LR
    user([User / Browser]) -->|HTTPS 443| pip[Public IP + DNS label]

    subgraph HUB["vnet-hub  10.0.0.0/16"]
        router["vm-router (Linux NVA)<br/>iptables firewall<br/>10.0.1.4"]
    end

    subgraph APP["vnet-app  10.1.0.0/16"]
        web["vm-web<br/>Nginx + Next.js<br/>Let's Encrypt TLS<br/>managed identity"]
        api["vm-api<br/>snet-api"]
    end

    subgraph DATA["vnet-data  10.2.0.0/16"]
        pg[("PostgreSQL Flexible Server<br/>private access only")]
    end

    pip --> web
    web -->|"UDR: 10.2.0.0/16 → 10.0.1.4"| router
    router -->|"TCP 5432 only"| pg
    web -.->|"secret at boot (IMDS token)"| kv[(Key Vault)]
    web -.-> mon["Log Analytics<br/>Azure Monitor + App Insights"]
    pg -.->|statement logs| mon

    HUB <-->|peering| APP
    HUB <-->|peering| DATA
```

Spokes cannot reach each other directly (peering is non-transitive), so all app ↔ data traffic is forced through the hub router by route tables, where it is filtered and logged.

---

## What's built

| Area | Details |
|---|---|
| **Network** | Hub-and-spoke: 3 VNets, 6 subnets, private subnets (no default outbound), hub peerings with forwarded traffic |
| **Firewall / routing** | Linux network virtual appliance with IP forwarding and iptables (stateful, default DROP, logged drops); user-defined routes force spoke-to-spoke traffic through it |
| **Security** | NSG per subnet (deny by default), only TCP 5432 from approved subnets to the database, defense in depth (NSG + firewall) |
| **Database** | Azure Database for PostgreSQL Flexible Server, delegated subnet, private DNS zone linked to both spokes, no public access |
| **Secrets** | Azure Key Vault (RBAC); the web VM's system-assigned managed identity reads the DB password at boot — no passwords in code or VM config |
| **App hosting** | Ubuntu VM configured by cloud-init: Node.js, Nginx reverse proxy, systemd service, DB seeding, automatic HTTPS with Let's Encrypt |
| **Governance** | Azure Policy (Canada-only regions, required tag), tagging via locals, optional delete lock |
| **Monitoring** | Log Analytics, Azure Monitor Agent + data collection rule, CPU metric alert, Application Insights availability test (3 locations) with a Sev 1 site-down alert, email action group |
| **Cost control** | Subscription budget with actual and forecast alerts (separate Terraform layer so it survives destroys), VM auto-shutdown, destroy when not in use |
| **Backup / DR** | 7-day point-in-time restore; PostgreSQL statement logging to Log Analytics to pinpoint restore times |

---

## CI/CD

GitHub Actions workflow ([.github/workflows/terraform.yml](.github/workflows/terraform.yml)):

- **Passwordless login to Azure with OIDC** (workload identity federation to a user-assigned managed identity) — no client secrets stored
- On pull requests: `fmt -check` → `init` → `validate` → **Checkov** security scan → `plan`
- Manual run: choose **plan / apply / destroy** and **dev / prod**
- Secrets in GitHub encrypted secrets, passed as `TF_VAR_*`
- Least-privilege roles for the pipeline identity

## Environments (dev / prod)

The network is a reusable **Terraform module**; the whole stack is parameterized:

| | dev | prod |
|---|---|---|
| Resource group | `rg-landing-zone-dev` | `rg-landing-zone-prod` |
| Address space | 10.0 / 10.1 / 10.2 .0.0/16 | 10.100 / 10.101 / 10.102 .0.0/16 |
| Delete lock | off | on |
| State file | `landing-zone.tfstate` | `landing-zone-prod.tfstate` |

Subnets are calculated with `cidrsubnet()`, and NSG rules, routes, the router IP and the router's iptables rules all come from module outputs — nothing is hard-coded per environment.

**Status:** dev is deployed and tested end to end; prod is validated with `terraform plan` (the student subscription quota can't run both at once).

---

## Tested, not just configured

| Test | Result |
|---|---|
| Router off / TTL checks | Proved traffic is inspected by the firewall (TTL 63), and app ↔ data fails when the router is down |
| CPU alert | Controlled stress test → alert fired at 98% CPU and auto-resolved |
| Outage drill | Stopped Nginx → Sev 1 site-down email within minutes → restored → auto-resolved |
| Disaster recovery | Simulated `DELETE` without `WHERE` → point-in-time restore to a new private server → verified 13 rows → copied back with `pg_dump` |
| Partial recovery | Restored only the 2 missing rows (compared IDs across servers, `psql \copy`) to avoid duplicates |
| Audit logging | Found that deletes weren't logged → enabled `log_statement = mod` + diagnostic setting → KQL query returns the exact command and timestamp |

---

## Repository layout

```
infra/                  Terraform for the environment
  modules/network/      Reusable hub-and-spoke network module
  env/dev.tfvars        Dev answers (names, IP ranges)
  env/prod.tfvars       Prod answers
  router-init.yaml      cloud-init template for the firewall router
  web-init.yaml         cloud-init template for the web server
bootstrap/              Long-lived resources (subscription budget), separate state
.github/workflows/      CI/CD pipeline
app/ ...                Next.js dashboard (from the Next.js Learn course)
```

## Deploy

From GitHub: **Actions → Terraform → Run workflow** → choose `apply` and `dev`.

Locally:

```bash
cd infra
terraform init
terraform plan  -var-file=env/dev.tfvars
terraform apply -var-file=env/dev.tfvars
```

Remote state lives in an Azure Storage account (blob versioning, state locking).

---

## Problems I solved along the way

- PostgreSQL B-series SKU unavailable → diagnosed with **Usage + quotas** (End of Life) → moved to General Purpose
- App Service quota of 0 → hosted the app on a VM behind Nginx instead
- cloud-init YAML parse error (`"FW-DROP: "`) silently skipped firewall rules → found with `cloud-init status --long`
- Seed race condition on a fresh database → made bootstrap idempotent
- One-way routing caused timeouts → added the return route (symmetric routing)
- `terraform destroy` blocked by a resource Azure created automatically (App Insights smart detection action group)
- A budget inside the main stack would be deleted on every destroy → moved it to a separate foundation layer

## What I'd add for a real company

- Separate subscriptions and pipeline identities per environment, with required approvals before prod apply
- Azure Firewall or a highly available NVA pair instead of a single router VM
- NAT gateway for controlled outbound access from private subnets
- Geo-redundant backups and immutable backups for prod
