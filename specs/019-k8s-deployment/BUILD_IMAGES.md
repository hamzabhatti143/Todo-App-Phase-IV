# Building Docker Images for Kubernetes Deployment

This guide covers building, testing, and scanning Docker images for the Todo Chatbot application.

## Prerequisites

- Docker Desktop with WSL 2 integration enabled
- Minimum 8GB RAM allocated to Docker
- Minimum 20GB disk space available

## Step 1: Enable Docker in WSL 2

1. Open Docker Desktop
2. Go to Settings → Resources → WSL Integration
3. Enable integration with your WSL 2 distribution
4. Click "Apply & Restart"

Verify Docker is working:
```bash
docker --version
docker ps
```

## Step 2: Build Backend Image

Build the backend Docker image with multi-stage build:

```bash
cd /mnt/d/todo-fullstack-web
docker build -t todo-backend:1.0.0 ./backend
```

Expected output:
- Build time: 2-5 minutes
- Final image size: < 250MB

Verify the image:
```bash
docker images todo-backend:1.0.0
```

Expected result:
```
REPOSITORY      TAG       IMAGE ID       CREATED         SIZE
todo-backend    1.0.0     <image-id>     <time>          <250MB
```

## Step 3: Build Frontend Image

Build the frontend Docker image with multi-stage build:

```bash
docker build -t todo-frontend:1.0.0 ./frontend
```

Expected output:
- Build time: 3-7 minutes (npm build takes longer)
- Final image size: < 200MB

Verify the image:
```bash
docker images todo-frontend:1.0.0
```

Expected result:
```
REPOSITORY       TAG       IMAGE ID       CREATED         SIZE
todo-frontend    1.0.0     <image-id>     <time>          <200MB
```

## Step 4: Test with Docker Compose

Update docker-compose.yml to use the newly built images, then test the full stack:

```bash
# Update docker-compose.yml services to use:
#   backend: image: todo-backend:1.0.0
#   frontend: image: todo-frontend:1.0.0

# Start all services
docker-compose up -d

# Check service health
docker-compose ps

# View logs
docker-compose logs -f backend
docker-compose logs -f frontend

# Test endpoints
curl http://localhost:8000/health
curl http://localhost:3000

# Run integration tests
# 1. Open browser to http://localhost:3000
# 2. Register a new user
# 3. Create, update, and delete tasks
# 4. Test chatbot functionality
# 5. Verify all features work correctly

# Stop services
docker-compose down
```

## Step 5: Security Scanning

Scan images for vulnerabilities using Docker Scout:

```bash
# Scan backend image
docker scout cves todo-backend:1.0.0

# Scan frontend image
docker scout cves todo-frontend:1.0.0
```

**Acceptance Criteria**:
- Zero critical vulnerabilities
- Zero high-severity vulnerabilities
- Document any medium/low vulnerabilities in SECURITY.md

## Step 6: Tag Images for Registry

Once images pass all tests and scans, tag them for your container registry:

```bash
# For Docker Hub
docker tag todo-backend:1.0.0 <your-username>/todo-backend:1.0.0
docker tag todo-frontend:1.0.0 <your-username>/todo-frontend:1.0.0

# For GitHub Container Registry
docker tag todo-backend:1.0.0 ghcr.io/<your-username>/todo-backend:1.0.0
docker tag todo-frontend:1.0.0 ghcr.io/<your-username>/todo-frontend:1.0.0
```

## Troubleshooting

### Build Fails with "Cannot connect to Docker daemon"

**Problem**: Docker Desktop not running or WSL integration not enabled

**Solution**:
1. Start Docker Desktop
2. Enable WSL 2 integration in Settings
3. Restart terminal

### Backend Image Build Fails

**Problem**: Missing dependencies or build errors

**Solution**:
1. Check requirements.txt is up to date
2. Verify all Python dependencies are available
3. Review build logs for specific errors

### Frontend Image Build Fails

**Problem**: npm install or build errors

**Solution**:
1. Check package.json and package-lock.json are in sync
2. Clear npm cache: `npm cache clean --force`
3. Verify Node.js version compatibility (20.x)

### Image Size Too Large

**Problem**: Backend > 250MB or Frontend > 200MB

**Solution**:
1. Verify .dockerignore files are excluding unnecessary files
2. Check multi-stage build is working correctly
3. Review installed dependencies for unnecessary packages

### Docker Compose Services Won't Start

**Problem**: Services crash or fail health checks

**Solution**:
1. Check logs: `docker-compose logs <service>`
2. Verify environment variables in .env files
3. Ensure database migrations have run
4. Check port conflicts (8000, 3000, 5432)

## Next Steps

After successfully building and testing images:

1. ✅ Phase 3 Complete: Container images ready
2. → Phase 4: Set up local Kubernetes cluster (Minikube)
3. → Phase 5: Deploy to Kubernetes with Helm
4. → Phase 6: Configure Ingress and verify deployment

## Related Documentation

- [Prerequisites Check](./PREREQUISITES_CHECK.md) - System requirements
- [Deployment Plan](./plan.md) - Full deployment strategy
- [Security Guidelines](./SECURITY.md) - Security scan results
- [Kubernetes Manifests](./contracts/) - K8s resource definitions
