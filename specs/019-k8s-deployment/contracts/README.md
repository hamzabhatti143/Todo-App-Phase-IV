# Kubernetes Manifests - Todo Chatbot

This directory contains Kubernetes resource manifests for deploying the Todo Chatbot application to Minikube.

## Directory Structure

```
contracts/
├── namespace/          # Namespace and ResourceQuota
├── backend/            # FastAPI backend resources
├── frontend/           # Next.js/Nginx frontend resources
├── postgresql/         # PostgreSQL StatefulSet resources
├── ingress/            # Ingress controller configuration
└── README.md          # This file
```

## Deployment Order

Follow this order to ensure proper dependencies:

### Phase 1: Foundation (No Dependencies)

```bash
# 1. Create namespace and quota
kubectl apply -f namespace/namespace.yaml
kubectl apply -f namespace/resourcequota.yaml

# 2. Create ConfigMaps
kubectl apply -f backend/configmap.yaml
kubectl apply -f frontend/configmap.yaml

# 3. Create Secrets (IMPORTANT: Update with actual values first!)
# Edit the secret files and replace placeholder values
kubectl apply -f postgresql/secret.yaml
kubectl apply -f backend/secret.yaml
```

### Phase 2: Stateful Services (Depends on Phase 1)

```bash
# 4. Deploy PostgreSQL
kubectl apply -f postgresql/service-headless.yaml
kubectl apply -f postgresql/statefulset.yaml
kubectl apply -f postgresql/service.yaml

# 5. Wait for PostgreSQL to be ready
kubectl wait --for=condition=ready pod -l app=postgresql -n todo-chatbot --timeout=120s
```

### Phase 3: Stateless Services (Depends on Phase 2)

```bash
# 6. Deploy Backend
kubectl apply -f backend/deployment.yaml
kubectl apply -f backend/service.yaml

# 7. Wait for Backend to be ready
kubectl wait --for=condition=ready pod -l app=backend -n todo-chatbot --timeout=120s

# 8. Deploy Frontend
kubectl apply -f frontend/deployment.yaml
kubectl apply -f frontend/service.yaml

# 9. Wait for Frontend to be ready
kubectl wait --for=condition=ready pod -l app=frontend -n todo-chatbot --timeout=60s
```

### Phase 4: External Access (Depends on Phase 3)

```bash
# 10. Create Ingress
kubectl apply -f ingress/ingress.yaml

# 11. Wait for Ingress IP assignment
kubectl get ingress -n todo-chatbot -w
```

## Quick Deploy (All at Once)

After updating secrets, you can deploy everything:

```bash
# Deploy in correct order
kubectl apply -f namespace/
kubectl apply -f backend/configmap.yaml
kubectl apply -f frontend/configmap.yaml
kubectl apply -f postgresql/secret.yaml
kubectl apply -f backend/secret.yaml
kubectl apply -f postgresql/
kubectl apply -f backend/
kubectl apply -f frontend/
kubectl apply -f ingress/

# Monitor deployment
kubectl get pods -n todo-chatbot -w
```

## Prerequisites

### 1. Minikube Setup

```bash
# Start Minikube with sufficient resources
minikube start --cpus=4 --memory=8192 --disk-size=20g

# Enable required addons
minikube addons enable ingress
minikube addons enable metrics-server

# Verify addons
minikube addons list | grep -E "ingress|metrics"
```

### 2. Container Images

Load Docker images into Minikube:

```bash
# Build images locally
docker build -t todo-backend:1.0.0 ../../backend/
docker build -t todo-frontend:1.0.0 ../../frontend/

# Load into Minikube
minikube image load todo-backend:1.0.0
minikube image load todo-frontend:1.0.0

# Verify images
minikube image ls | grep todo
```

### 3. Update Secrets

**CRITICAL**: Before deploying, update secret values in:

- `postgresql/secret.yaml`:
  - Change `password` to a strong database password

- `backend/secret.yaml`:
  - Change `database_url` password to match PostgreSQL password
  - Change `jwt_secret_key` to a random 32+ character string
  - Change `gemini_api_key` to your actual Gemini API key
  - Change `better_auth_secret` to a random 32+ character string

**Example secret generation**:
```bash
# Generate random 32-character secrets
openssl rand -base64 32

# Or use Python
python3 -c "import secrets; print(secrets.token_urlsafe(32))"
```

### 4. External Access Setup

```bash
# Start Minikube tunnel (runs in foreground)
minikube tunnel

# In another terminal, get Ingress IP
kubectl get ingress -n todo-chatbot
# NAME                    CLASS   HOSTS        ADDRESS        PORTS
# todo-chatbot-ingress    nginx   todo.local   192.168.49.2   80

# Add to /etc/hosts (Linux/Mac) or C:\Windows\System32\drivers\etc\hosts (Windows)
echo "192.168.49.2 todo.local" | sudo tee -a /etc/hosts
```

## Verification

### Check Deployment Status

```bash
# All pods running
kubectl get pods -n todo-chatbot

# Should see:
# NAME                        READY   STATUS    RESTARTS   AGE
# backend-xxx                 1/1     Running   0          2m
# backend-yyy                 1/1     Running   0          2m
# frontend-aaa                1/1     Running   0          2m
# frontend-bbb                1/1     Running   0          2m
# postgresql-0                1/1     Running   0          3m

# All services
kubectl get svc -n todo-chatbot

# Ingress status
kubectl get ingress -n todo-chatbot

# PVC status
kubectl get pvc -n todo-chatbot
```

### Health Checks

```bash
# Backend health
kubectl port-forward -n todo-chatbot svc/backend-service 8000:8000
curl http://localhost:8000/health
# {"status": "healthy", "service": "backend"}

curl http://localhost:8000/health/ready
# {"status": "ready", "checks": {"database": "healthy", "gemini_api": "healthy"}}

# Frontend (via Ingress)
curl http://todo.local
# Should return HTML

# Backend API (via Ingress)
curl http://todo.local/api/health
# {"status": "healthy", "service": "backend"}
```

### Resource Usage

```bash
# Pod resource consumption
kubectl top pods -n todo-chatbot

# Node resource consumption
kubectl top nodes

# Detailed pod info
kubectl describe pod -n todo-chatbot <pod-name>
```

## Cleanup

### Delete Application (Keep Namespace)

```bash
# Delete all resources except namespace
kubectl delete -f ingress/
kubectl delete -f frontend/
kubectl delete -f backend/
kubectl delete -f postgresql/
```

### Complete Cleanup (Including Data)

```bash
# Delete entire namespace (removes all resources and PVCs)
kubectl delete namespace todo-chatbot

# Verify deletion
kubectl get all -n todo-chatbot
# Error from server (NotFound): namespaces "todo-chatbot" not found
```

### Recreate After Cleanup

```bash
# Follow deployment order from the beginning
kubectl apply -f namespace/namespace.yaml
# ... (continue with other steps)
```

## Troubleshooting

### Pods Not Starting

```bash
# Check pod events
kubectl describe pod -n todo-chatbot <pod-name>

# Check pod logs
kubectl logs -n todo-chatbot <pod-name>

# Check previous container logs (if pod restarted)
kubectl logs -n todo-chatbot <pod-name> --previous
```

### Backend Can't Connect to Database

```bash
# Verify PostgreSQL is running
kubectl get pod -n todo-chatbot -l app=postgresql

# Test database connection
kubectl exec -it -n todo-chatbot postgresql-0 -- psql -U postgres -d todo_db -c "\dt"

# Check backend logs for connection errors
kubectl logs -n todo-chatbot -l app=backend --tail=50
```

### Ingress Not Working

```bash
# Verify Ingress controller is running
kubectl get pods -n ingress-nginx

# Check Ingress status
kubectl describe ingress -n todo-chatbot todo-chatbot-ingress

# Verify minikube tunnel is running
ps aux | grep "minikube tunnel"

# Check Ingress controller logs
kubectl logs -n ingress-nginx deployment/ingress-nginx-controller
```

### PVC Stuck in Pending

```bash
# Check PVC status
kubectl describe pvc -n todo-chatbot postgresql-data-postgresql-0

# Verify StorageClass exists
kubectl get storageclass

# Check storage provisioner logs
kubectl logs -n kube-system -l component=storage-provisioner
```

### Health Probes Failing

```bash
# Check probe configuration
kubectl get pod -n todo-chatbot <pod-name> -o yaml | grep -A 10 "livenessProbe\|readinessProbe"

# Test health endpoint manually
kubectl port-forward -n todo-chatbot <pod-name> 8000:8000
curl http://localhost:8000/health
curl http://localhost:8000/health/ready

# Check probe failure events
kubectl get events -n todo-chatbot --sort-by='.lastTimestamp' | grep -i probe
```

## Scaling Operations

### Horizontal Scaling

```bash
# Scale backend
kubectl scale deployment/backend --replicas=4 -n todo-chatbot

# Scale frontend
kubectl scale deployment/frontend --replicas=3 -n todo-chatbot

# Verify scaling
kubectl get pods -n todo-chatbot -l app=backend
kubectl get pods -n todo-chatbot -l app=frontend
```

### Vertical Scaling (Resource Limits)

Edit deployment files and increase resource limits, then:

```bash
kubectl apply -f backend/deployment.yaml
kubectl rollout status deployment/backend -n todo-chatbot
```

## Updates and Rollbacks

### Rolling Update

```bash
# Update image version
kubectl set image deployment/backend backend=todo-backend:1.1.0 -n todo-chatbot

# Watch rollout
kubectl rollout status deployment/backend -n todo-chatbot

# Rollout history
kubectl rollout history deployment/backend -n todo-chatbot
```

### Rollback

```bash
# Rollback to previous version
kubectl rollout undo deployment/backend -n todo-chatbot

# Rollback to specific revision
kubectl rollout undo deployment/backend --to-revision=2 -n todo-chatbot
```

## Resource Manifest Reference

### namespace/
- `namespace.yaml` - todo-chatbot namespace with labels
- `resourcequota.yaml` - Resource limits for namespace

### backend/
- `configmap.yaml` - Non-sensitive backend configuration
- `secret.yaml` - Sensitive credentials (database, JWT, Gemini API)
- `deployment.yaml` - Backend deployment (2 replicas, health probes)
- `service.yaml` - Backend ClusterIP service

### frontend/
- `configmap.yaml` - Non-sensitive frontend configuration
- `deployment.yaml` - Frontend deployment (2 replicas, health probes)
- `service.yaml` - Frontend ClusterIP service

### postgresql/
- `secret.yaml` - Database credentials
- `statefulset.yaml` - PostgreSQL StatefulSet with PVC template
- `service.yaml` - PostgreSQL ClusterIP service (for backend access)
- `service-headless.yaml` - Headless service (for StatefulSet pod discovery)

### ingress/
- `ingress.yaml` - Nginx Ingress for external access

## Best Practices

1. **Never commit secrets**: Always use placeholders and update before deploying
2. **Test locally first**: Validate manifests with `kubectl apply --dry-run=client -f <file>`
3. **Monitor resources**: Regularly check `kubectl top pods` to ensure limits are appropriate
4. **Use namespaces**: Keep different environments isolated
5. **Version images**: Always tag images with versions, avoid `:latest`
6. **Backup data**: Regularly backup PostgreSQL data before major changes
7. **Health probes**: Ensure all pods have appropriate startup/liveness/readiness probes
8. **Resource limits**: Always set both requests and limits to avoid resource contention

## Next Steps

After successful deployment:

1. **Migrate data** from Neon database to PostgreSQL (if needed)
2. **Set up monitoring** with Prometheus + Grafana
3. **Implement backups** with CronJob
4. **Add NetworkPolicies** for traffic isolation
5. **Configure autoscaling** with HPA
6. **Plan production migration** with cloud provider

## Additional Resources

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Nginx Ingress Controller](https://kubernetes.github.io/ingress-nginx/)
- [StatefulSet Documentation](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/)
- [ConfigMaps & Secrets](https://kubernetes.io/docs/concepts/configuration/)
