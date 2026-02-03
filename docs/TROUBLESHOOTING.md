# Kubernetes Deployment Troubleshooting Guide

**Last Updated**: 2026-02-03
**Applies To**: Todo Chatbot Minikube Deployment

## Table of Contents

1. [Common Pod Errors](#common-pod-errors)
2. [Secret Extraction Issues](#secret-extraction-issues)
3. [Image Build Problems](#image-build-problems)
4. [Database Connectivity](#database-connectivity)
5. [Service Access Issues](#service-access-issues)
6. [Resource Constraints](#resource-constraints)
7. [Helm Deployment Errors](#helm-deployment-errors)
8. [Emergency Recovery](#emergency-recovery)

---

## Common Pod Errors

### ImagePullBackOff

**Symptom**: Pod status shows `ImagePullBackOff` or `ErrImagePull`

**Cause**: Kubernetes trying to pull image from registry, but images are only in Minikube's Docker daemon

**Solution**:

```bash
# 1. Verify Docker environment is set to Minikube
eval $(minikube -p minikube docker-env)

# 2. Verify images exist in Minikube
docker images | grep todo-

# 3. Rebuild images if missing
docker build -t todo-backend:1.0.0 -f backend/Dockerfile backend/
docker build -t todo-frontend:1.0.0 -f frontend/Dockerfile frontend/

# 4. Verify Helm values use imagePullPolicy: Never
helm get values todo-chatbot -n todo-chatbot

# 5. Upgrade Helm release with correct policy
helm upgrade todo-chatbot ./helm/todo-chatbot \
  --namespace todo-chatbot \
  --set backend.image.pullPolicy=Never \
  --set frontend.image.pullPolicy=Never \
  --reuse-values
```

**Prevention**: Always run `eval $(minikube docker-env)` before building images

---

### CrashLoopBackOff

**Symptom**: Pod status shows `CrashLoopBackOff`, container restarts repeatedly

**Diagnosis**:

```bash
# Check pod logs
kubectl logs -n todo-chatbot <pod-name>

# Check previous container logs (if restarted)
kubectl logs -n todo-chatbot <pod-name> --previous

# Describe pod for detailed events
kubectl describe pod -n todo-chatbot <pod-name>
```

**Common Causes**:

#### 1. Missing Secrets

```bash
# Verify secrets exist
kubectl get secrets -n todo-chatbot

# If missing, re-run secret extraction
./scripts/extract-secrets.sh --namespace todo-chatbot

# Apply secrets
kubectl apply -f /tmp/postgres-secret.yaml -n todo-chatbot
kubectl apply -f /tmp/ai-secret.yaml -n todo-chatbot
kubectl apply -f /tmp/auth-secret.yaml -n todo-chatbot
```

#### 2. Database Connection Error

```bash
# Test external database connectivity from backend pod
kubectl exec -n todo-chatbot -it <backend-pod> -- sh

# Inside pod, test connection
apk add postgresql-client
psql "$DATABASE_URL" -c "SELECT 1;"
```

#### 3. Missing Environment Variables

```bash
# Check if env vars are set correctly
kubectl exec -n todo-chatbot -it <backend-pod> -- env | grep DATABASE_URL

# If missing, verify Helm values reference correct secrets
helm get values todo-chatbot -n todo-chatbot
```

---

### OOMKilled (Out of Memory)

**Symptom**: Pod status shows `OOMKilled`, container terminated due to memory limit

**Solution**:

```bash
# 1. Check current resource limits
kubectl describe pod -n todo-chatbot <pod-name> | grep -A 5 "Limits"

# 2. Increase memory limits in Helm values
helm upgrade todo-chatbot ./helm/todo-chatbot \
  --namespace todo-chatbot \
  --set backend.resources.limits.memory=1Gi \
  --set frontend.resources.limits.memory=512Mi \
  --reuse-values

# 3. Or reduce Minikube memory and lower limits
minikube stop
minikube start --cpus=2 --memory=3072 --force
```

**Prevention**: Monitor resource usage:
```bash
kubectl top pods -n todo-chatbot
```

---

### Pending (Insufficient Resources)

**Symptom**: Pod status stuck at `Pending`

**Diagnosis**:

```bash
# Check why pod is pending
kubectl describe pod -n todo-chatbot <pod-name> | grep -A 10 "Events"
```

**Common Causes**:

1. **Insufficient CPU/Memory**:
   ```bash
   # Check cluster resources
   kubectl describe nodes

   # Reduce resource requests
   helm upgrade todo-chatbot ./helm/todo-chatbot \
     --namespace todo-chatbot \
     --set backend.resources.requests.memory=128Mi \
     --set backend.resources.requests.cpu=100m \
     --reuse-values
   ```

2. **PVC Not Bound** (if using persistent volumes):
   ```bash
   # Check PVC status
   kubectl get pvc -n todo-chatbot

   # Delete and recreate if stuck
   kubectl delete pvc <pvc-name> -n todo-chatbot
   ```

---

## Secret Extraction Issues

### DATABASE_URL Parse Error

**Symptom**: `extract-secrets.sh` fails with "Failed to parse DATABASE_URL"

**Solution**:

```bash
# 1. Check DATABASE_URL format in backend/.env
cat backend/.env | grep DATABASE_URL

# 2. Expected format:
#    postgresql://user:password@host:port/database?params

# 3. Common issues:
#    - Missing protocol (postgresql://)
#    - Missing @ symbol
#    - Spaces in URL
#    - Special characters not URL-encoded

# 4. Fix format in backend/.env and re-run
./scripts/extract-secrets.sh --namespace todo-chatbot
```

**Example Valid URLs**:
```
DATABASE_URL=postgresql://user:pass@host:5432/db
DATABASE_URL=postgresql://user:pass@host.aws.neon.tech/db?sslmode=require
```

---

### Missing API Key

**Symptom**: `extract-secrets.sh` fails with "No AI API key found"

**Solution**:

```bash
# 1. Verify API key exists in backend/.env
grep -E "OPENAI_API_KEY|GEMINI_API_KEY" backend/.env

# 2. If missing, add to backend/.env:
echo "GEMINI_API_KEY=your-key-here" >> backend/.env

# OR
echo "OPENAI_API_KEY=sk-proj-..." >> backend/.env

# 3. Re-run extraction
./scripts/extract-secrets.sh --namespace todo-chatbot
```

---

### Missing Auth Secrets

**Symptom**: `extract-secrets.sh` fails with "BETTER_AUTH_SECRET not found"

**Solution**:

```bash
# 1. Generate secrets if missing
BETTER_AUTH_SECRET=$(openssl rand -hex 32)
JWT_SECRET_KEY=$(openssl rand -hex 32)

# 2. Add to backend/.env
echo "BETTER_AUTH_SECRET=$BETTER_AUTH_SECRET" >> backend/.env
echo "JWT_SECRET_KEY=$JWT_SECRET_KEY" >> backend/.env

# 3. Re-run extraction
./scripts/extract-secrets.sh --namespace todo-chatbot
```

---

## Image Build Problems

### Docker Not Using Minikube Daemon

**Symptom**: Images built successfully but not found in Minikube

**Solution**:

```bash
# 1. CRITICAL: Set Docker environment BEFORE building
eval $(minikube -p minikube docker-env)

# 2. Verify Docker is pointing to Minikube
docker info | grep -i minikube

# 3. Rebuild images
docker build -t todo-backend:1.0.0 -f backend/Dockerfile backend/
docker build -t todo-frontend:1.0.0 -f frontend/Dockerfile frontend/

# 4. Verify images in Minikube
docker images | grep todo-
```

**Note**: Run `eval $(minikube docker-env)` in every new terminal session

---

### Build Fails - Missing Dependencies

**Backend Build Error**:

```bash
# Error: gcc not found, psycopg2 compilation fails

# Solution: Multi-stage Dockerfile already includes build dependencies
# Verify Dockerfile has this in builder stage:
RUN apk add --no-cache gcc musl-dev postgresql-dev libffi-dev
```

**Frontend Build Error**:

```bash
# Error: npm install fails

# Solution 1: Clear npm cache
rm -rf frontend/node_modules frontend/package-lock.json
cd frontend && npm install

# Solution 2: Increase Docker memory
docker system info | grep Memory
# If low, increase Docker Desktop memory to 4GB+
```

---

### Wrong Image Tags

**Symptom**: Images tagged as `v1.0.0` instead of `1.0.0`

**Solution**:

```bash
# 1. Re-tag images correctly
docker tag todo-backend:v1.0.0 todo-backend:1.0.0
docker tag todo-frontend:v1.0.0 todo-frontend:1.0.0

# 2. Remove old tags
docker rmi todo-backend:v1.0.0
docker rmi todo-frontend:v1.0.0

# 3. Verify correct tags
docker images | grep todo-
```

---

## Database Connectivity

### External Neon Database Unreachable

**Symptom**: Backend logs show "connection refused" or "timeout"

**Diagnosis**:

```bash
# 1. Test connectivity from backend pod
kubectl exec -n todo-chatbot -it <backend-pod> -- sh

# 2. Install PostgreSQL client
apk add postgresql-client

# 3. Test connection
psql "$DATABASE_URL" -c "SELECT version();"
```

**Common Causes**:

1. **Firewall/Network Issue**:
   ```bash
   # Test from your machine
   psql "postgresql://user:pass@host:5432/db" -c "SELECT 1;"

   # If fails, check:
   # - Neon database is running
   # - Firewall allows outbound connections on port 5432
   # - DNS resolution works
   ```

2. **Invalid Credentials**:
   ```bash
   # Verify secrets match backend/.env
   kubectl get secret postgres-secret -n todo-chatbot -o jsonpath='{.data.postgres-user}' | base64 -d

   # Re-extract secrets if mismatch
   ./scripts/extract-secrets.sh --namespace todo-chatbot
   kubectl delete secret postgres-secret -n todo-chatbot
   kubectl apply -f /tmp/postgres-secret.yaml -n todo-chatbot

   # Restart backend pod
   kubectl rollout restart deployment backend -n todo-chatbot
   ```

3. **SSL/TLS Error**:
   ```bash
   # Neon requires SSL - verify DATABASE_URL includes sslmode
   grep DATABASE_URL backend/.env
   # Should include: ?sslmode=require

   # If missing, add to backend/.env:
   DATABASE_URL='postgresql://user:pass@host:5432/db?sslmode=require'
   ```

---

### Database Migration Errors

**Symptom**: Backend logs show "table does not exist"

**Solution**:

```bash
# 1. Run migrations manually from backend pod
kubectl exec -n todo-chatbot -it <backend-pod> -- sh

# 2. Inside pod, run Alembic migrations
cd /app
alembic upgrade head

# 3. Or run migrations locally
cd backend
source venv/bin/activate  # or use your venv
alembic upgrade head
```

---

## Service Access Issues

### Cannot Access Frontend

**Symptom**: `minikube service frontend-service -n todo-chatbot` fails

**Solution**:

```bash
# 1. Verify service exists
kubectl get services -n todo-chatbot

# 2. Verify service type is NodePort or LoadBalancer
kubectl describe service frontend-service -n todo-chatbot

# 3. Get Minikube IP manually
minikube ip
# Access at: http://<minikube-ip>:30080

# 4. If service missing, verify Helm install
helm list -n todo-chatbot

# 5. Re-install Helm chart if needed
helm uninstall todo-chatbot -n todo-chatbot
helm install todo-chatbot ./helm/todo-chatbot \
  -f helm/todo-chatbot/values-minikube.yaml \
  --namespace todo-chatbot
```

---

### 502 Bad Gateway

**Symptom**: Frontend loads but shows 502 error

**Cause**: Frontend cannot reach backend service

**Solution**:

```bash
# 1. Verify backend pod is running
kubectl get pods -n todo-chatbot -l app.kubernetes.io/name=backend

# 2. Verify backend service exists
kubectl get service backend-service -n todo-chatbot

# 3. Test backend health from frontend pod
kubectl exec -n todo-chatbot -it <frontend-pod> -- sh
wget -O- http://backend-service:8000/health

# 4. Check NEXT_PUBLIC_API_URL in frontend
kubectl exec -n todo-chatbot -it <frontend-pod> -- env | grep API_URL
# Should be: http://backend-service:8000

# 5. Verify backend logs
kubectl logs -n todo-chatbot -l app.kubernetes.io/name=backend
```

---

## Resource Constraints

### Minikube Out of Memory

**Symptom**: Pods evicted, OOMKilled, or cluster unstable

**Solution**:

```bash
# 1. Stop Minikube
minikube stop

# 2. Increase memory allocation
minikube start --cpus=2 --memory=4096 --force

# 3. Or reduce resource requests/limits
helm upgrade todo-chatbot ./helm/todo-chatbot \
  --namespace todo-chatbot \
  --set backend.resources.requests.memory=128Mi \
  --set backend.resources.limits.memory=256Mi \
  --set frontend.resources.requests.memory=64Mi \
  --set frontend.resources.limits.memory=128Mi \
  --reuse-values
```

---

### Disk Space Full

**Symptom**: Image build fails with "no space left on device"

**Solution**:

```bash
# 1. Clean up Docker images
docker system prune -a

# 2. Remove unused Minikube data
minikube delete --purge

# 3. Restart Minikube
minikube start --cpus=2 --memory=2048 --force

# 4. Rebuild images
eval $(minikube docker-env)
./scripts/build-images.sh
```

---

## Helm Deployment Errors

### Helm Install Timeout

**Symptom**: `helm install` waits forever and times out

**Solution**:

```bash
# 1. Cancel stuck install
pkill -9 helm

# 2. Delete pending Helm secrets
kubectl delete secret -n todo-chatbot -l owner=helm,status=pending-install

# 3. Delete pending upgrade secrets
kubectl delete secret -n todo-chatbot -l owner=helm,status=pending-upgrade

# 4. Retry install
helm install todo-chatbot ./helm/todo-chatbot \
  -f helm/todo-chatbot/values-minikube.yaml \
  --namespace todo-chatbot \
  --create-namespace \
  --wait --timeout=10m
```

---

### Helm Upgrade Conflict

**Symptom**: `helm upgrade` fails with "another operation in progress"

**Solution**:

```bash
# 1. List Helm releases
helm list -n todo-chatbot --all

# 2. Check for pending operations
kubectl get secrets -n todo-chatbot -l owner=helm

# 3. Delete pending operation secrets
kubectl delete secret -n todo-chatbot -l owner=helm,status=pending-upgrade

# 4. Retry upgrade or rollback
helm rollback todo-chatbot -n todo-chatbot
```

---

## Emergency Recovery

### Complete Reset

**When nothing works, start fresh**:

```bash
# 1. Delete everything
helm uninstall todo-chatbot -n todo-chatbot || true
kubectl delete namespace todo-chatbot || true
minikube delete

# 2. Restart Minikube
minikube start --cpus=2 --memory=2048 --driver=docker --force
minikube addons enable ingress

# 3. Re-run automated deployment
./deploy-todo-k8s-automated.sh
```

---

### Emergency Pod Shell Access

**Get shell access to troubleshoot inside pods**:

```bash
# Backend pod
kubectl exec -n todo-chatbot -it <backend-pod> -- sh

# Frontend pod
kubectl exec -n todo-chatbot -it <frontend-pod> -- sh

# Useful commands inside pods:
env                    # Check environment variables
ps aux                 # Check running processes
netstat -tuln          # Check listening ports
wget -O- localhost:8000/health  # Test backend health
cat /etc/resolv.conf   # Check DNS configuration
```

---

### Debug Mode Deployment

**Deploy with debug logging enabled**:

```bash
helm install todo-chatbot ./helm/todo-chatbot \
  -f helm/todo-chatbot/values-minikube.yaml \
  --namespace todo-chatbot \
  --create-namespace \
  --set backend.env[0].name=LOG_LEVEL \
  --set backend.env[0].value=DEBUG \
  --debug
```

---

## Getting Help

### Collect Diagnostic Information

```bash
# Create diagnostic bundle
mkdir -p /tmp/k8s-diagnostics

# Collect pod info
kubectl get pods -n todo-chatbot -o yaml > /tmp/k8s-diagnostics/pods.yaml

# Collect logs
kubectl logs -n todo-chatbot -l app.kubernetes.io/name=backend > /tmp/k8s-diagnostics/backend.log
kubectl logs -n todo-chatbot -l app.kubernetes.io/name=frontend > /tmp/k8s-diagnostics/frontend.log

# Collect events
kubectl get events -n todo-chatbot > /tmp/k8s-diagnostics/events.txt

# Collect Helm values
helm get values todo-chatbot -n todo-chatbot > /tmp/k8s-diagnostics/helm-values.yaml

# Create tarball
tar -czf k8s-diagnostics.tar.gz -C /tmp k8s-diagnostics/
```

---

**Need more help?** Check:
- [DEPLOYMENT_SUMMARY.md](./DEPLOYMENT_SUMMARY.md)
- Kubernetes logs: `kubectl logs -n todo-chatbot <pod-name>`
- Helm status: `helm status todo-chatbot -n todo-chatbot`
