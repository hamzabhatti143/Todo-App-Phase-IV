# Todo Chatbot Helm Chart

This Helm chart deploys the Todo Chatbot application to Kubernetes, including:
- **Backend**: FastAPI application with health checks
- **Frontend**: Next.js application (standalone mode)
- **PostgreSQL**: Persistent database with StatefulSet
- **Ingress**: Nginx Ingress for HTTP routing

## Prerequisites

- Kubernetes 1.28+
- Helm 3.x
- PV provisioner support in the underlying infrastructure (for PostgreSQL persistence)
- Ingress controller (nginx-ingress recommended)

## Installation

### Quick Start (Development)

```bash
# Install with development values
helm install todo-chatbot ./helm/todo-chatbot -f ./helm/todo-chatbot/values-dev.yaml

# Check deployment status
kubectl get pods -n todo-chatbot
kubectl get services -n todo-chatbot
kubectl get ingress -n todo-chatbot
```

### Production Installation

```bash
# Create production values file
cat > values-prod.yaml <<EOF
global:
  namespace: todo-chatbot
  environment: production

backend:
  replicaCount: 3
  secrets:
    BETTER_AUTH_SECRET: <strong-32-char-secret>
    JWT_SECRET_KEY: <strong-32-char-secret>
    GEMINI_API_KEY: <your-gemini-api-key>

postgresql:
  persistence:
    size: 10Gi
  secrets:
    POSTGRES_PASSWORD: <strong-database-password>
EOF

# Install with production values
helm install todo-chatbot ./helm/todo-chatbot -f values-prod.yaml

# Verify installation
helm status todo-chatbot
kubectl get all -n todo-chatbot
```

## Configuration

### Global Values

| Parameter | Description | Default |
|-----------|-------------|---------|
| `global.namespace` | Kubernetes namespace | `todo-chatbot` |
| `global.nameOverride` | Override chart name | `""` |
| `global.fullnameOverride` | Override full name | `""` |

### Backend Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `backend.replicaCount` | Number of backend replicas | `2` |
| `backend.image.repository` | Backend image repository | `todo-backend` |
| `backend.image.tag` | Backend image tag | `1.0.0` |
| `backend.service.port` | Backend service port | `8000` |
| `backend.resources.requests.memory` | Memory request | `256Mi` |
| `backend.resources.limits.memory` | Memory limit | `512Mi` |

**Backend Environment Variables** (via `backend.env`):
- `DATABASE_URL`: PostgreSQL connection string
- `JWT_SECRET_KEY`: JWT signing key (from secrets)
- `GEMINI_API_KEY`: Google Gemini API key (from secrets)
- `CORS_ORIGINS`: Allowed CORS origins
- See `values.yaml` for complete list

**Backend Secrets** (via `backend.secrets`):
- `BETTER_AUTH_SECRET`: Better Auth secret (min 32 chars)
- `JWT_SECRET_KEY`: JWT secret (min 32 chars)
- `GEMINI_API_KEY`: Gemini AI API key

### Frontend Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `frontend.replicaCount` | Number of frontend replicas | `2` |
| `frontend.image.repository` | Frontend image repository | `todo-frontend` |
| `frontend.image.tag` | Frontend image tag | `1.0.0` |
| `frontend.service.port` | Frontend service port | `3000` |
| `frontend.resources.requests.memory` | Memory request | `128Mi` |
| `frontend.resources.limits.memory` | Memory limit | `256Mi` |

**Frontend Environment Variables** (via `frontend.env`):
- `NEXT_PUBLIC_API_URL`: Backend API URL
- `BETTER_AUTH_URL`: Authentication URL
- See `values.yaml` for complete list

### PostgreSQL Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `postgresql.enabled` | Enable PostgreSQL deployment | `true` |
| `postgresql.image.repository` | PostgreSQL image | `postgres` |
| `postgresql.image.tag` | PostgreSQL version | `16-alpine` |
| `postgresql.persistence.enabled` | Enable data persistence | `true` |
| `postgresql.persistence.size` | PVC size | `2Gi` |
| `postgresql.persistence.storageClass` | Storage class | `standard` |
| `postgresql.secrets.POSTGRES_PASSWORD` | Database password | `postgres` (⚠️ change in production) |

### Ingress Configuration

| Parameter | Description | Default |
|-----------|-------------|---------|
| `ingress.enabled` | Enable Ingress | `true` |
| `ingress.className` | Ingress class | `nginx` |
| `ingress.hosts[0].host` | Hostname | `todo-app.local` |

## Upgrading

```bash
# Upgrade with new values
helm upgrade todo-chatbot ./helm/todo-chatbot -f values-prod.yaml

# Rollback if needed
helm rollback todo-chatbot <revision>
```

## Uninstallation

```bash
# Uninstall the release
helm uninstall todo-chatbot

# Verify cleanup
kubectl get all -n todo-chatbot
```

**Note**: PersistentVolumeClaims are not automatically deleted. To remove them:

```bash
kubectl delete pvc -n todo-chatbot --all
```

## Health Checks

The chart implements Kubernetes health probes:

### Backend
- **Startup Probe**: `/health/startup` (max 150s for initialization)
- **Liveness Probe**: `/health` (simple process check)
- **Readiness Probe**: `/health/ready` (database + Gemini API validation)

### Frontend
- **Startup Probe**: `/` (max 20s)
- **Liveness Probe**: `/` (Next.js server check)
- **Readiness Probe**: `/` (static files accessible)

### PostgreSQL
- **Startup Probe**: `pg_isready` (max 60s for DB initialization)
- **Liveness Probe**: `pg_isready -U postgres`
- **Readiness Probe**: `pg_isready -U postgres -d todo_db`

## Accessing the Application

### Local Development (Minikube)

```bash
# Get Minikube IP
minikube ip

# Add to /etc/hosts
echo "$(minikube ip) todo-app.local" | sudo tee -a /etc/hosts

# Access application
open http://todo-app.local
```

### Port Forwarding (Alternative)

```bash
# Forward frontend port
kubectl port-forward -n todo-chatbot svc/frontend-service 3000:3000

# Forward backend port
kubectl port-forward -n todo-chatbot svc/backend-service 8000:8000

# Access application
open http://localhost:3000
```

## Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl get pods -n todo-chatbot

# View pod logs
kubectl logs -n todo-chatbot <pod-name>

# Describe pod for events
kubectl describe pod -n todo-chatbot <pod-name>
```

### Database Connection Issues

```bash
# Check PostgreSQL pod
kubectl logs -n todo-chatbot <postgresql-pod-name>

# Test database connectivity from backend
kubectl exec -it -n todo-chatbot <backend-pod-name> -- \
  python -c "import psycopg2; conn = psycopg2.connect(os.getenv('DATABASE_URL')); print('Connected!')"
```

### Ingress Not Working

```bash
# Check ingress status
kubectl get ingress -n todo-chatbot
kubectl describe ingress -n todo-chatbot todo-chatbot-ingress

# Check ingress controller
kubectl get pods -n ingress-nginx

# Test backend directly
kubectl port-forward -n todo-chatbot svc/backend-service 8000:8000
curl http://localhost:8000/health
```

### Persistent Volume Issues

```bash
# Check PVC status
kubectl get pvc -n todo-chatbot

# Check PV
kubectl get pv

# Describe PVC for binding issues
kubectl describe pvc -n todo-chatbot postgresql-data-<pod-name>
```

## Security Considerations

### Production Checklist

- [ ] Change default PostgreSQL password
- [ ] Generate strong JWT_SECRET_KEY (min 32 chars)
- [ ] Generate strong BETTER_AUTH_SECRET (min 32 chars)
- [ ] Set valid GEMINI_API_KEY
- [ ] Review CORS origins configuration
- [ ] Enable HTTPS with TLS certificates
- [ ] Implement network policies
- [ ] Set appropriate resource limits
- [ ] Enable pod security policies
- [ ] Use secret management (e.g., Sealed Secrets, External Secrets)

### Secret Management

For production, use Kubernetes secrets or external secret management:

```bash
# Create secrets from command line
kubectl create secret generic todo-chatbot-backend-secrets \
  --from-literal=BETTER_AUTH_SECRET=<secret> \
  --from-literal=JWT_SECRET_KEY=<secret> \
  --from-literal=GEMINI_API_KEY=<key> \
  -n todo-chatbot

# Then disable secret creation in values:
# Set backend.secrets to {} in values.yaml
```

## Monitoring

### Resource Usage

```bash
# Check resource usage
kubectl top pods -n todo-chatbot
kubectl top nodes
```

### Logs

```bash
# Stream backend logs
kubectl logs -f -n todo-chatbot -l app.kubernetes.io/component=backend

# Stream frontend logs
kubectl logs -f -n todo-chatbot -l app.kubernetes.io/component=frontend

# Stream PostgreSQL logs
kubectl logs -f -n todo-chatbot -l app.kubernetes.io/component=database
```

## Development

### Local Testing

```bash
# Validate chart syntax
helm lint ./helm/todo-chatbot

# Dry run installation
helm install todo-chatbot ./helm/todo-chatbot --dry-run --debug

# Template rendering
helm template todo-chatbot ./helm/todo-chatbot -f values-dev.yaml > output.yaml
```

### Values Customization

Create custom values files for different environments:

```yaml
# values-staging.yaml
backend:
  replicaCount: 2
  env:
    LOG_LEVEL: "DEBUG"

postgresql:
  persistence:
    size: 5Gi
```

```bash
helm install todo-chatbot ./helm/todo-chatbot -f values-staging.yaml
```

## Support

- [GitHub Repository](https://github.com/yourusername/todo-fullstack-web)
- [Issue Tracker](https://github.com/yourusername/todo-fullstack-web/issues)
- [Documentation](../../../specs/019-k8s-deployment/)

## License

MIT License - see LICENSE file for details
