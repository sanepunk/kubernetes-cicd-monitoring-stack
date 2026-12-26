# Full Stack Kubernetes Deployment

Complete Kubernetes setup for a three-tier web application with monitoring and logging.

## What's Inside

- **Frontend**: Angular application
- **Backend**: Node.js REST API
- **Database**: PostgreSQL with persistent storage
- **Monitoring**: Prometheus + Grafana with dashboards
- **Logging**: Elasticsearch + Kibana
- **GitOps**: ArgoCD for continuous deployment
- **Authentication**: Auth0 OIDC with Kubernetes RBAC

## Architecture

```
Frontend (Angular) → Backend (Node.js) → Database (PostgreSQL)
                           ↓
                    Prometheus/Grafana (Metrics)
                           ↓
                    Elasticsearch/Kibana (Logs)
```

## Quick Start

### Prerequisites

- Kubernetes cluster (Minikube, k3s, or cloud provider)
- `kubectl` installed
- `helm` installed

### Setup Helm Repo

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
```

### Deploy

1. **Update secrets** (Important!):
   - Edit `deployment/03.backend.prod.secrets.yaml`
   - Edit `deployment/05.database.prod.secrets.yaml`

2. **Run deployment script**:
   ```bash
   cd deployment
   chmod +x deploy.sh kube.prometheus.stack.sh
   ./deploy.sh
   ```

That's it! The script will deploy everything automatically.

## Access Services

### Frontend
```bash
kubectl port-forward -n web svc/frontend 8080:80
# Open: http://localhost:8080
```

### Backend API
```bash
kubectl port-forward -n web svc/backend 3000:3000
# Open: http://localhost:3000
```

### Grafana
```bash
# Get password
kubectl get secret -n monitoring prometheus-grafana -o jsonpath="{.data.admin-password}" | base64 -d

# Access Grafana
kubectl port-forward -n monitoring svc/prometheus-grafana 3001:80
# Open: http://localhost:3001
# Login: admin / <password from above>
```

### Kibana (Logs)
```bash
kubectl port-forward svc/kibana 5601:5601
# Open: http://localhost:5601
```

### ArgoCD
```bash
# Get password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# Access ArgoCD
kubectl port-forward svc/argocd-server -n argocd 8081:443
# Open: https://localhost:8081
# Login: admin / <password from above>
```

## Project Structure

```
deployment/          # Application Kubernetes manifests
db/                  # Database initialization files
grafana-dashboards/  # Pre-built Grafana dashboards
rbac-auth0/           # Auth0 OIDC and Kubernetes RBAC configuration
```

## Auth0 Kubernetes Access

The `rbac-auth0/` folder contains the configuration for connecting Auth0 users and groups to Kubernetes RBAC.

For prerequisites, OIDC setup, user access, permissions, testing, and troubleshooting, see the [Auth0 Kubernetes RBAC guide](rbac-auth0/README.md).

## Useful Commands

### Check Status
```bash
kubectl get pods --all-namespaces
```

### View Logs
```bash
kubectl logs -n web -l app=backend    # Backend logs
kubectl logs -n web -l app=frontend   # Frontend logs
```

### Scale Application
```bash
kubectl scale deployment backend -n web --replicas=3
kubectl scale deployment frontend -n web --replicas=2
```

### Database Backup
```bash
kubectl exec -n database database-0 -- pg_dump -U postgres postgres > backup.sql
```

## Troubleshooting

**Pods not starting?**
```bash
kubectl describe pod <pod-name> -n <namespace>
kubectl logs <pod-name> -n <namespace>
```

**Can't connect to services?**
```bash
kubectl get svc --all-namespaces
kubectl get endpoints -n <namespace>
```

**Need to restart a service?**
```bash
kubectl rollout restart deployment/<name> -n <namespace>
```

## What Gets Deployed

| Component | Namespace | Type |
|-----------|-----------|------|
| Frontend | web | Deployment |
| Backend | web | Deployment |
| PostgreSQL | database | StatefulSet |
| Prometheus | monitoring | Helm Chart |
| Grafana | monitoring | Helm Chart |
| Elasticsearch | default | StatefulSet |
| Kibana | default | Deployment |
| ArgoCD | argocd | Deployment |

## Security Notes

⚠️ **Before production**:
- Replace secrets with actual values
- Use Sealed Secrets or external secret management
- Never commit secrets to Git
- Implement network policies
- Enable RBAC

## Local Development

Test database locally:
```bash
cd db
docker-compose up -d
```

---

**Need help?** Check pod logs and events first. Most issues are related to secrets or resource limits.
