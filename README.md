# Astronomy Shop customization workspace

Private workspace for customizing the OpenTelemetry Astronomy Shop and running
payment failure demos on Ubuntu and Windows.

Repository: https://github.com/dannyfr/logs2llm-astronomy-shop

## Prerequisites

- Git and access to this private repository. Accept your collaborator invitation
  before cloning, and authenticate with your own GitHub account or SSH key.
- Docker with Linux containers and the Docker Compose plugin (`docker compose`).
- Recommended training-machine capacity: 16 GB RAM, 8 GB available to Docker,
  and 25 GB free disk space. These are practical recommendations for this workspace.
- Ports 8080 and 9090 available locally.

The first start downloads several GB of images and can take a while. Later
starts reuse the images. No application language SDKs are needed to run the demo.

### Windows prerequisites

Install [Git for Windows](https://git-scm.com/downloads/win) and
[Docker Desktop](https://docs.docker.com/desktop/setup/install/windows-install/).
Use Docker Desktop's WSL 2 backend and Linux containers. Follow its prompts to
enable WSL/virtualization and restart Windows if requested. Start Docker Desktop,
then open a new PowerShell terminal.

### Ubuntu prerequisites

Install Git and optionally Make:

```bash
sudo apt update
sudo apt install -y git make
```

Install Docker Engine and the Compose plugin using the
[official Ubuntu instructions](https://docs.docker.com/engine/install/ubuntu/).
Configure Docker access for your user using the
[Linux post-installation instructions](https://docs.docker.com/engine/install/linux-postinstall/),
then log out and back in if you changed group membership. The commands below
assume `docker` works as your normal user.

### Verify Docker on either OS

```text
git --version
docker version
docker compose version
```

`docker version` must show client and server information. If it cannot connect,
start Docker Desktop on Windows or the Docker service on Ubuntu.

## Clone the workspace

On either OS:

```text
git clone https://github.com/dannyfr/logs2llm-astronomy-shop.git
cd logs2llm-astronomy-shop
```

For SSH authentication, use `git@github.com:dannyfr/logs2llm-astronomy-shop.git`
instead. A "repository not found" error usually means private repository access
or authentication is not yet configured.

## Start the minimal demo

Both startup methods include the shop, automatic traffic generation, Jaeger,
Prometheus, OpenSearch, and Grafana. Minimal mode excludes Kafka, accounting,
and fraud detection.

### Windows: PowerShell

From the workspace root:

```powershell
.\start-minimal.ps1
```

The script creates the ignored local `opentelemetry-demo/.env.override` file
if needed and waits for services to become healthy. If PowerShell blocks the
script, run it with a process-specific execution policy:

```powershell
powershell -ExecutionPolicy Bypass -File .\start-minimal.ps1
```

### Ubuntu: Bash

From the workspace root:

```bash
cd opentelemetry-demo
touch .env.override
docker compose --parallel 3 --env-file .env --env-file .env.override \
  -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml \
  up --detach --no-build --wait --wait-timeout 300
```

Alternatively, after creating `.env.override`, use the upstream Make target:

```bash
make start-minimal
```

The Make target starts the same services in the background; give their health
checks time to pass. Check status from `opentelemetry-demo`:

```bash
docker compose --env-file .env --env-file .env.override \
  -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml ps
```

## Open the demo

Open these URLs in a browser on the machine running Docker:

| Tool | URL |
| --- | --- |
| Astronomy Shop | http://localhost:8080/ |
| Feature flags | http://localhost:8080/feature/ |
| Jaeger traces | http://localhost:8080/jaeger/ui/ |
| Grafana dashboards and logs | http://localhost:8080/grafana/ |
| Load generator | http://localhost:8080/loadgen/ |

## Simulate payment failures on either OS

The committed starting configuration sets `paymentFailure=100%`. Feature flag
changes persist in `opentelemetry-demo/src/flagd/demo.flagd.json`. Payments are
simulated; the shop does not charge real cards.

1. Open the feature flag UI and set `paymentFailure` to `off`.
2. Open the shop, add an item to the cart, and complete checkout with the demo
   card details. This establishes a successful baseline.
3. Set `paymentFailure` to `100%` in the feature flag UI.
4. Try checkout again. Every payment should fail with a payment error.
5. In Jaeger, select service `payment`, search recent traces, and open an error
   trace. The `charge` span records
   `Payment request failed. Invalid token. demo.user_context.loyalty_level=gold`.
   Follow the parent spans through `checkout` and `frontend`.
6. In Grafana Explore, select OpenSearch to inspect the related logs.
7. Set `paymentFailure` back to `off` and retry checkout to demonstrate recovery.

The load generator produces background traffic throughout the demo. Wait a few
seconds after changing a flag before testing or searching telemetry.

Windows users can also run these helpers from the workspace root:

```powershell
.\set-payment-failure.ps1 -Rate off
.\test-checkout.ps1
.\set-payment-failure.ps1 -Rate '100%'
.\test-checkout.ps1
.\set-payment-failure.ps1 -Rate off
```

Expected checkout responses: HTTP 200 with the flag off; HTTP 422 with
`PAYMENT_FAILED` at 100%. The helper uses a dummy Visa number and future expiry.

## Stop the demo

Windows, from the workspace root:

```powershell
.\stop-demo.ps1
```

Ubuntu, from `opentelemetry-demo`:

```bash
docker compose --env-file .env --env-file .env.override \
  -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml down
```

These commands retain named volumes. The upstream `make stop` removes volumes,
so use the commands above when you want to retain them.

## Customize and collaborate

Edit application code and Compose configuration under `opentelemetry-demo/`.
Startup uses prebuilt images. Build and recreate the affected service to apply
source changes. For example, these commands work in PowerShell and Bash when
run from `opentelemetry-demo`:

```text
docker compose --env-file .env --env-file .env.override -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml build frontend
docker compose --env-file .env --env-file .env.override -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml up -d --no-deps frontend
```

Use branches and pull requests for shared changes. Invite collaborators through
GitHub Settings > Collaborators. Keep machine-specific settings and credentials
in the ignored `opentelemetry-demo/.env.override` file.

`compose.extras.yaml` raises checkout and product-catalog container limits to
128 MB and their Go memory targets to 96 MiB. This addresses startup problems
observed with their upstream 20 MB limits on the initial Windows installation;
both OS startup paths load this configuration.

## Source and validation

The source comes from `open-telemetry/opentelemetry-demo` at commit
`4e299a8403d1f1e546ee90b1bbcd6f14b727c9ce`. Its Apache-2.0 license and notices
are retained in that directory. Upstream workflows remain under the vendored
directory and are not enabled as this workspace's GitHub Actions workflows.

Verified on Windows with Docker Desktop on 2026-12-04: healthy minimal stack,
checkout 200, injected failure 422, a Jaeger error span, payment error logs in
OpenSearch, and recovery to checkout 200. The Ubuntu procedure uses the same
Compose configuration; a native Ubuntu run has not yet been verified.

[Upstream deployment documentation](https://opentelemetry.io/docs/demo/docker-deployment/)
