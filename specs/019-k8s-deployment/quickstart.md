# Quick Start: Deploy Todo Chatbot to Kubernetes

**Goal**: Get the Todo Chatbot running on Minikube in under 15 minutes.

**Prerequisites**:
- Minikube installed
- kubectl installed
- Docker installed
- 4 CPUs, 8GB RAM available

---

## Step 1: Start Minikube (2 minutes)

```bash
# Start Minikube with required resources
minikube start --cpus=4 --memory=8192 --disk-size=20g

# Enable required addons
minikube addons enable ingress
minikube addons enable metrics-server

# Verify cluster is ready
kubectl get nodes
# NAME       STATUS   ROLES           AGE   VERSION
# minikube   Ready    control-plane   1m    v1.28.3
```

---

## Step 2: Build and Load Container Images (5 minutes)

```bash
# Navigate to project root
cd /mnt/d/todo-fullstack-web

# Build backend image
docker build -t todo-backend:1.0.0 ./backend

# Build frontend image
docker build -t todo-frontend:1.0.0 ./frontend

# Load images into Minikube
minikube image load todo-backend:1.0.0
minikube image load todo-frontend:1.0.0

# Verify images
minikube image ls | grep todo
# docker.io/library/todo-backend:1.0.0
# docker.io/library/todo-frontend:1.0.0
```

---

## Step 3: Update Secrets (2 minutes)

**CRITICAL**: Edit secret files before deploying!

### PostgreSQL Secret

```bash
# Edit specs/019-k8s-deployment/contracts/postgresql/secret.yaml
# Change password: "CHANGE_ME_STRONG_PASSWORD" to a strong password
```

### Backend Secret

```bash
# Generate secrets
python3 -c "import secrets; print('JWT Secret:', secrets.token_urlsafe(32))"
python3 -c "import secrets; print('Auth Secret:', secrets.token_urlsafe(32))"

# Edit specs/019-k8s-deployment/contracts/backend/secret.yaml
# Update:
# - database_url: Use same password as PostgreSQL secret
# - jwt_secret_key: Use generated JWT secret
# - gemini_api_key: Your actual Gemini API key
# - better_auth_secret: Use generated Auth secret
```

**Example**:
```yaml
stringData:
  database_url: "postgresql://postgres:MyStr0ngP@ssw0rd@postgresql-service:5432/todo_db"
  jwt_secret_key: "9X7kL2mN4pQ5rS6tU8vW1xY3zA4bC5dE6fG7hJ9kL0m"
  gemini_api_key: "AIzaSyD_your_actual_gemini_api_key_here"
  better_auth_secret: "2nP3qR4sT5uV6wX7yZ8aB9cD0eF1gH2jK3lM4n"
```

---

## Step 4: Deploy to Kubernetes (3 minutes)

```bash
# Navigate to contracts directory
cd specs/019-k8s-deployment/contracts

# Deploy in order
kubectl apply -f namespace/
kubectl apply -f backend/configmap.yaml
kubectl apply -f frontend/configmap.yaml
kubectl apply -f postgresql/secret.yaml
kubectl apply -f backend/secret.yaml
kubectl apply -f postgresql/
kubectl apply -f backend/
kubectl apply -f frontend/
kubectl apply -f ingress/

# Watch pods start
kubectl get pods -n todo-chatbot -w
# Wait for all pods to reach Running and 1/1 Ready
# Press Ctrl+C to exit watch
```

**Expected Output**:
```
NAME                        READY   STATUS    RESTARTS   AGE
backend-abc123              1/1     Running   0          90s
backend-def456              1/1     Running   0          90s
frontend-ghi789             1/1     Running   0          80s
frontend-jkl012             1/1     Running   0          80s
postgresql-0                1/1     Running   0          120s
```

---

## Step 5: Configure External Access (2 minutes)

### Start Minikube Tunnel

```bash
# In a new terminal window, start tunnel (keep running)
minikube tunnel
# Password: [enter your sudo password]
# Status:
#         machine: minikube
#         pid: 12345
#         route: 10.96.0.0/12 -> 192.168.49.2
#         minikube: Running
#         services: [todo-chatbot-ingress]
```

### Update /etc/hosts

```bash
# Get Minikube IP
minikube ip
# 192.168.49.2

# Add to /etc/hosts (Linux/Mac)
echo "192.168.49.2 todo.local" | sudo tee -a /etc/hosts

# For Windows: Edit C:\Windows\System32\drivers\etc\hosts
# Add line: 192.168.49.2 todo.local
```

---

## Step 6: Verify Deployment (1 minute)

### Check All Pods Are Running

```bash
kubectl get pods -n todo-chatbot
# All pods should show 1/1 READY and Running STATUS
```

### Test Health Endpoints

```bash
# Frontend
curl http://todo.local
# Should return HTML

# Backend health
curl http://todo.local/api/health
# {"status":"healthy","service":"backend"}

# Backend readiness
curl http://todo.local/api/health/ready
# {"status":"ready","checks":{"database":"healthy","gemini_api":"healthy"}}
```

### Open in Browser

```bash
# Linux/Mac
open http://todo.local

# Windows
start http://todo.local
```

**Expected**: Login page should load. You can register a new user and start creating todos!

---

## Quick Troubleshooting

### Pods Not Starting

```bash
# Check pod status
kubectl get pods -n todo-chatbot

# Check pod logs
kubectl logs -n todo-chatbot <pod-name>

# Check pod events
kubectl describe pod -n todo-chatbot <pod-name>
```

### Backend Can't Connect to Database

```bash
# Verify PostgreSQL is running
kubectl get pod -n todo-chatbot -l app=postgresql

# Check PostgreSQL logs
kubectl logs -n todo-chatbot postgresql-0

# Test database connection
kubectl exec -it -n todo-chatbot postgresql-0 -- psql -U postgres -d todo_db -c "SELECT 1;"
```

### Ingress Not Working

```bash
# Verify Ingress controller is running
kubectl get pods -n ingress-nginx

# Check Ingress status
kubectl get ingress -n todo-chatbot

# Verify minikube tunnel is running
ps aux | grep "minikube tunnel"

# Check /etc/hosts entry
cat /etc/hosts | grep todo.local
```

### Health Probes Failing

```bash
# Port-forward to test directly
kubectl port-forward -n todo-chatbot svc/backend-service 8000:8000

# Test in another terminal
curl http://localhost:8000/health
curl http://localhost:8000/health/ready
```

---

## Common Commands

### View Application

```bash
# Get all resources
kubectl get all -n todo-chatbot

# Check resource usage
kubectl top pods -n todo-chatbot

# View logs
kubectl logs -n todo-chatbot -l app=backend --tail=50
kubectl logs -n todo-chatbot -l app=frontend --tail=50
kubectl logs -n todo-chatbot postgresql-0 --tail=50
```

### Scale Services

```bash
# Scale backend
kubectl scale deployment/backend --replicas=4 -n todo-chatbot

# Scale frontend
kubectl scale deployment/frontend --replicas=3 -n todo-chatbot

# Verify
kubectl get pods -n todo-chatbot
```

### Update Configuration

```bash
# Edit ConfigMap
kubectl edit configmap backend-config -n todo-chatbot

# Restart pods to pick up changes
kubectl rollout restart deployment/backend -n todo-chatbot

# Watch rollout
kubectl rollout status deployment/backend -n todo-chatbot
```

### Access Pods

```bash
# Backend shell
kubectl exec -it -n todo-chatbot deployment/backend -- /bin/sh

# PostgreSQL shell
kubectl exec -it -n todo-chatbot postgresql-0 -- psql -U postgres -d todo_db

# Frontend shell
kubectl exec -it -n todo-chatbot deployment/frontend -- /bin/sh
```

---

## Cleanup

### Delete Application (Keep Cluster)

```bash
# Delete all resources
kubectl delete namespace todo-chatbot

# Verify
kubectl get all -n todo-chatbot
# Error from server (NotFound): namespaces "todo-chatbot" not found
```

### Stop Minikube

```bash
# Stop cluster (data persists)
minikube stop

# Delete cluster (removes all data)
minikube delete

# Restart later
minikube start
```

---

## Next Steps

### Migrate Data from Neon

If you have existing data in Neon database:

```bash
# 1. Export from Neon
pg_dump $NEON_DATABASE_URL > todo_backup.sql

# 2. Port-forward PostgreSQL
kubectl port-forward -n todo-chatbot svc/postgresql-service 5432:5432

# 3. Import to Kubernetes (in another terminal)
psql postgresql://postgres:YOUR_PASSWORD@localhost:5432/todo_db < todo_backup.sql
```

### Run Database Migrations

If starting fresh:

```bash
# Get backend pod name
kubectl get pods -n todo-chatbot -l app=backend

# Run migrations
kubectl exec -it -n todo-chatbot deployment/backend -- alembic upgrade head
```

### Monitor with Dashboard

```bash
# Install Kubernetes Dashboard (optional)
minikube addons enable dashboard

# Open dashboard
minikube dashboard
```

---

## Performance Tips

### Resource Monitoring

```bash
# Watch resource usage
kubectl top pods -n todo-chatbot -w

# Check resource limits
kubectl describe pod -n todo-chatbot <pod-name> | grep -A 5 "Limits\|Requests"
```

### Optimize Images

```bash
# Check image sizes
docker images | grep todo

# If images are too large:
# 1. Review .dockerignore files
# 2. Use multi-stage builds
# 3. Use Alpine base images
```

### Database Performance

```bash
# Check connection count
kubectl exec -it -n todo-chatbot postgresql-0 -- \
  psql -U postgres -d todo_db -c "SELECT count(*) FROM pg_stat_activity;"

# Monitor slow queries
kubectl exec -it -n todo-chatbot postgresql-0 -- \
  psql -U postgres -d todo_db -c "SELECT query, calls, mean_exec_time FROM pg_stat_statements ORDER BY mean_exec_time DESC LIMIT 10;"
```

---

## Additional Resources

- **Full Documentation**: See `contracts/README.md`
- **Troubleshooting**: See `contracts/README.md` troubleshooting section
- **Kubernetes Basics**: https://kubernetes.io/docs/tutorials/kubernetes-basics/
- **Minikube Documentation**: https://minikube.sigs.k8s.io/docs/

---

## Success Checklist

- [ ] Minikube running with ingress and metrics-server enabled
- [ ] Container images built and loaded into Minikube
- [ ] Secrets updated with actual values (no placeholders)
- [ ] All pods running (1/1 READY)
- [ ] Minikube tunnel running
- [ ] /etc/hosts configured with `todo.local`
- [ ] Frontend accessible at http://todo.local
- [ ] Backend health checks passing
- [ ] Can register user and create todos

**Deployment Time**: ~15 minutes (excluding image build time)

**Status**: ✅ Production-ready local Kubernetes deployment complete!
