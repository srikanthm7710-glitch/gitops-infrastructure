# gitops-infrastructure

Everything needed to run the **GitOps Store** on AWS: the cluster (Terraform), the cluster
add-ons (Ansible), the app's Kubernetes package (Helm) and the GitOps wiring (Argo CD).
The app's code and CI pipeline live in
[microservices-app-source](https://github.com/srikanthm7710-glitch/microservices-app-source).

```
 push code ─► GitHub Actions: test → build → Trivy scan → push images to ghcr.io
                                 └─► writes the new image tag into helm/gitops-store/values-eks.yaml
                                                       │
 Argo CD (in the cluster) sees the commit ─────────────┘─► helm upgrade, rolling, no downtime
                                                       │
 EKS: Traefik ─► frontend (React/nginx) ─► backend (Express) ─► MongoDB · Redis · Kafka
      Prometheus + Grafana watch all of it; autoscaling adds pods under load
```

## What is where

| Path | What it is |
|---|---|
| `*.tf` | Terraform: VPC, EKS 1.36, 2 × m7i-flex.large, EBS disk driver |
| `ansible/` | Playbooks run from WSL: tools, add-ons, secrets, Argo CD app, teardown |
| `helm/gitops-store/` | The app chart: 2 deployments, services, ConfigMap, Secret/SealedSecret, quota, autoscaling, MongoDB, Redis, Kafka, monitoring |
| `helm/gitops-store/values-eks.yaml` | Cluster settings and **image tags (updated by CI)** |
| `helm/gitops-store/values-sealed.yaml` | Encrypted passwords (made by Ansible, safe to commit) |
| `argocd/store-app.yaml` | The Argo CD Application |

Private files that are **never** committed live on your PC in WSL at `~/.gitops-store/`:
the real passwords, the Grafana and Argo CD admin passwords, and the Sealed Secrets key backup.

## One-time setup (already done on this PC)

- Windows: AWS CLI (`aws configure` as `dev-final`), Terraform, Helm, kubectl, GitHub CLI, Docker Desktop.
- WSL Ubuntu: Ansible. The first playbook installs kubectl, helm, kubeseal and the AWS CLI into `~/.local/bin`.
- GitHub: repo secret `INFRA_REPO_TOKEN` in `microservices-app-source` (see below).

## Each demo session

Cost while running is about **$0.33/hour**. Always finish with the teardown.

**1. Create the cluster** (PowerShell, about 15 minutes):
```powershell
cd "C:\Users\Taushik Reddy G\OneDrive\Desktop\Dev-OPS\gitops-infrastructure"
terraform apply
```

**2. Install everything on it** (WSL Ubuntu, about 10 minutes):
```bash
cd "/mnt/c/Users/Taushik Reddy G/OneDrive/Desktop/Dev-OPS/gitops-infrastructure/ansible"
bash run.sh
```
At the end it prints the addresses:

| URL | Login |
|---|---|
| `http://<load-balancer>/` | the store |
| `http://<load-balancer>/grafana` | `admin` / `cat ~/.gitops-store/grafana-admin-password` |
| `http://<load-balancer>/argocd` | `admin` / `cat ~/.gitops-store/argocd-admin-password` |

On the very first session only, the secrets playbook writes `helm/gitops-store/values-sealed.yaml`:
commit and push it (it holds no readable passwords).

**3. Show the pipeline**: change something in the app (for example the title in
`frontend/src/App.jsx`), commit and push. Watch GitHub Actions → then Argo CD → the page
shows the new version in its footer within a few minutes.

**4. Show autoscaling**: generate load and watch the "Pods per app" panel in Grafana:
```bash
kubectl -n store run loadgen --image=busybox:1.36 --restart=Never -- \
  sh -c 'for i in $(seq 1 12); do (while true; do wget -q -O /dev/null http://store-backend:5000/api/products; done) & done; wait'
kubectl -n store get hpa -w          # Ctrl+C to stop watching
kubectl -n store delete pod loadgen  # stop the load; pods scale back down after ~2 minutes
```

**5. Tear down** (do not skip, or AWS keeps charging):
```bash
bash run.sh teardown.yml        # WSL: removes the load balancer and disks Kubernetes created
```
```powershell
terraform destroy               # PowerShell: removes the cluster and network
```

## GitHub token for the pipeline

The pipeline commits new image tags to this repo, so it needs a token:

1. GitHub (signed in as srikanthm7710-glitch) → Settings → Developer settings →
   Fine-grained tokens → **Generate new token**.
2. Repository access: **Only select repositories** → `gitops-infrastructure`.
3. Permissions → Repository → **Contents: Read and write**. Expiry: 90 days.
4. Save it as a secret on the app repo (paste when asked):
   ```powershell
   gh secret set INFRA_REPO_TOKEN -R srikanthm7710-glitch/microservices-app-source
   ```

## Testing locally without AWS (free)

```powershell
kind create cluster --name store-test --config kind.yaml
```
```bash
bash run.sh 01-cluster-addons.yml -e target=kind
kubectl --context kind-store-test -n traefik port-forward svc/traefik 8080:80   # then http://localhost:8080
```
On kind, Prometheus shows `TargetDown` for the control-plane parts (etcd, scheduler, controller
manager, kube-proxy). That is expected: kind hides them. EKS skips those checks.

After editing any file in `ansible/templates/`, check it against the charts without a cluster:
```bash
bash run.sh check-values.yml
```

## Troubleshooting

| Symptom | Check |
|---|---|
| Pods `ImagePullBackOff` | CI has not pushed images yet, or the ghcr.io packages are private: GitHub → Packages → each `gitops-store-*` → Package settings → Change visibility → Public |
| Pods `Pending` | `kubectl -n store describe pod <name>`; usually the quota or not enough node memory |
| Argo CD "OutOfSync" | `kubectl -n argocd get application gitops-store -o yaml` → `status.conditions` |
| `/argocd` or `/grafana` shows the store page | that Ingress has a host name set: `kubectl get ingress -A` must show no host for all three |
| `terraform destroy` stuck on the VPC | the teardown playbook was skipped: a load balancer still exists. Run it, then destroy again |
