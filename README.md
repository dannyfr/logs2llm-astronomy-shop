# Astronomy Shop payment failure demo

Private customization workspace: https://github.com/dannyfr/logs2llm-astronomy-shop

Clone the workspace and run it from PowerShell:

```powershell
git clone https://github.com/dannyfr/logs2llm-astronomy-shop.git
cd logs2llm-astronomy-shop
.\start-minimal.ps1
```

The official OpenTelemetry demo is installed in `opentelemetry-demo`.
Docker Desktop must be running with Linux containers. The PowerShell wrapper
uses the same Compose layers as the repository's `make start-minimal` target,
including Jaeger, Prometheus, OpenSearch, and Grafana.

Local `compose.extras.yaml` raises checkout and product-catalog container limits
to 128 MB and their Go memory targets to 96 MiB. Their upstream 20 MB limits
prevented reliable startup on this computer.

Run these commands from this folder. If Windows blocks local scripts, use
`powershell -ExecutionPolicy Bypass -File .\start-minimal.ps1` (and the same
invocation pattern for the other scripts).

```powershell
.\start-minimal.ps1
.\set-payment-failure.ps1 -Rate off
.\test-checkout.ps1
.\set-payment-failure.ps1 -Rate '100%'
.\test-checkout.ps1
```

The first checkout should return HTTP 200. With the failure enabled, checkout
returns HTTP 422 with `PAYMENT_FAILED`. The flag causes the payment service to throw
`Payment request failed. Invalid token. demo.user_context.loyalty_level=gold`.
The shop uses simulated payments and the test script uses a dummy Visa number.
The failure setting persists until you change it; the load generator also
creates traffic automatically while the demo runs.
The workspace's initial flag configuration sets `paymentFailure=100%`.

- Shop: http://localhost:8080/
- Feature flags: http://localhost:8080/feature/
- Jaeger traces: http://localhost:8080/jaeger/ui/
- Grafana dashboards and logs: http://localhost:8080/grafana/
- Load generator: http://localhost:8080/loadgen/

In Jaeger, select the `payment` service, search recent traces, and open an error
trace. Look for the `charge` span and its exception. Follow the parent spans
through `checkout` and `frontend` to see how the failure reaches the shop.
In Grafana Explore, select OpenSearch to inspect the related logs.

Restore successful payments:

```powershell
.\set-payment-failure.ps1 -Rate off
.\test-checkout.ps1
```

Stop the demo and keep its named volumes:

```powershell
.\stop-demo.ps1
```

Upstream documentation: https://opentelemetry.io/docs/demo/docker-deployment/

Verified locally on 2026-12-04: successful checkout (200), injected payment
failure (422), an error `charge` span in Jaeger, and recovery to checkout 200.
The running demo was subsequently set to `paymentFailure=100%` for manual testing.

## Customization and collaboration

Edit application code and Compose configuration under `opentelemetry-demo/`.
Startup uses prebuilt images. To apply source changes, build and recreate the
affected service. For example, from the `opentelemetry-demo` folder:

```powershell
docker compose --env-file .env --env-file .env.override -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml build frontend
docker compose --env-file .env --env-file .env.override -f compose.yaml -f compose.observability.yaml -f compose.extras.yaml up -d --no-deps frontend
```

Use branches and pull requests for shared changes. Repository collaborators can
be invited later through GitHub Settings > Collaborators. Keep machine-specific
settings and credentials in `opentelemetry-demo/.env.override`, which is ignored
by Git and created automatically on first startup.

The vendored source comes from `open-telemetry/opentelemetry-demo` at commit
`4e299a8403d1f1e546ee90b1bbcd6f14b727c9ce`. Its Apache-2.0 license and notices
are retained in that directory. Upstream workflows remain under the vendored
directory; they are not enabled as this workspace's GitHub Actions workflows.
