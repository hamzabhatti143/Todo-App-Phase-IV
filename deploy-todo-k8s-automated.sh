#!/bin/bash

# ============================================================================
# AUTOMATED KUBERNETES DEPLOYMENT SCRIPT
# ============================================================================
# This script orchestrates the complete deployment of the Todo Chatbot
# application to a local Minikube cluster with automated secret management.
#
# Features:
#  - Automated secret extraction from backend/.env
#  - Docker image building in Minikube's daemon
#  - Helm chart installation with correct configuration
#  - Health verification and access URL output
#
# Usage: ./deploy-todo-k8s-automated.sh
# ============================================================================

set -euo pipefail

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Configuration
NAMESPACE="todo-chatbot"
HELM_RELEASE="todo-chatbot"
MINIKUBE_CPUS=2
MINIKUBE_MEMORY=2048
MINIKUBE_DRIVER="docker"

echo -e "${CYAN}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║  Todo Chatbot - Automated Kubernetes Deployment      ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════╝${NC}"
echo ""

# ============================================================================
# STEP 1: Prerequisites Check
# ============================================================================
echo -e "${BLUE}[STEP 1/9]${NC} Checking prerequisites..."

# Check required commands
REQUIRED_CMDS=("docker" "minikube" "helm")
for cmd in "${REQUIRED_CMDS[@]}"; do
  if ! command -v "$cmd" &> /dev/null; then
    echo -e "${RED}❌ ERROR: $cmd not found${NC}"
    echo -e "${RED}   Please install $cmd and try again${NC}"
    exit 1
  fi
done

# Check backend/.env
if [ ! -f "backend/.env" ]; then
  echo -e "${RED}❌ ERROR: backend/.env not found${NC}"
  echo -e "${RED}   Please create backend/.env with required secrets${NC}"
  exit 1
fi

echo -e "${GREEN}✅ Prerequisites verified${NC}"
echo ""

# ============================================================================
# STEP 2: Start/Verify Minikube Cluster
# ============================================================================
echo -e "${BLUE}[STEP 2/9]${NC} Starting Minikube cluster (low-memory config)..."

# Check if Minikube is already running
if minikube status 2>/dev/null | grep -q "Running"; then
  echo -e "${GREEN}✅ Minikube is already running${NC}"
else
  echo -e "${YELLOW}⚙  Starting Minikube with --cpus=$MINIKUBE_CPUS --memory=$MINIKUBE_MEMORY --force...${NC}"
  minikube start --cpus=$MINIKUBE_CPUS --memory=$MINIKUBE_MEMORY --driver=$MINIKUBE_DRIVER --force
  echo -e "${GREEN}✅ Minikube started successfully${NC}"
fi

# Enable ingress addon
echo -e "${YELLOW}⚙  Enabling ingress addon...${NC}"
minikube addons enable ingress 2>/dev/null || echo "Ingress already enabled"

echo ""

# ============================================================================
# STEP 3: Extract Secrets from backend/.env
# ============================================================================
echo -e "${BLUE}[STEP 3/9]${NC} Extracting secrets from backend/.env..."

if [ ! -f "scripts/extract-secrets.sh" ]; then
  echo -e "${RED}❌ ERROR: scripts/extract-secrets.sh not found${NC}"
  exit 1
fi

# Run secret extraction script
chmod +x scripts/extract-secrets.sh
./scripts/extract-secrets.sh --namespace "$NAMESPACE" > /tmp/secret-extraction.log 2>&1

if [ $? -ne 0 ]; then
  echo -e "${RED}❌ Secret extraction failed${NC}"
  cat /tmp/secret-extraction.log
  exit 1
fi

echo -e "${GREEN}✅ Secrets extracted successfully${NC}"
echo ""

# ============================================================================
# STEP 4: Build Docker Images in Minikube
# ============================================================================
echo -e "${BLUE}[STEP 4/9]${NC} Building Docker images in Minikube's daemon..."

# CRITICAL: Set Docker environment to Minikube's daemon
echo -e "${YELLOW}⚙  Configuring Docker to use Minikube's daemon...${NC}"
eval $(minikube -p minikube docker-env)

# Build backend image
echo -e "${YELLOW}⚙  Building todo-backend:1.0.0...${NC}"
docker build -t todo-backend:1.0.0 -f backend/Dockerfile backend/

# Build frontend image
echo -e "${YELLOW}⚙  Building todo-frontend:1.0.0...${NC}"
docker build -t todo-frontend:1.0.0 -f frontend/Dockerfile frontend/

# Verify images exist
if ! docker images todo-backend:1.0.0 --format "{{.Repository}}" | grep -q "todo-backend"; then
  echo -e "${RED}❌ ERROR: todo-backend:1.0.0 not found in Minikube${NC}"
  exit 1
fi

if ! docker images todo-frontend:1.0.0 --format "{{.Repository}}" | grep -q "todo-frontend"; then
  echo -e "${RED}❌ ERROR: todo-frontend:1.0.0 not found in Minikube${NC}"
  exit 1
fi

echo -e "${GREEN}✅ Images built successfully in Minikube${NC}"
docker images | grep "todo-"
echo ""

# ============================================================================
# STEP 5: Create Namespace
# ============================================================================
echo -e "${BLUE}[STEP 5/9]${NC} Creating Kubernetes namespace..."

# Use minikube kubectl if kubectl not available
if command -v kubectl &> /dev/null; then
  KUBECTL="kubectl"
else
  KUBECTL="minikube kubectl --"
fi

# Create namespace if it doesn't exist
$KUBECTL create namespace "$NAMESPACE" 2>/dev/null || echo "Namespace $NAMESPACE already exists"
echo -e "${GREEN}✅ Namespace ready: $NAMESPACE${NC}"
echo ""

# ============================================================================
# STEP 6: Apply Kubernetes Secrets
# ============================================================================
echo -e "${BLUE}[STEP 6/9]${NC} Applying Kubernetes secrets..."

# Apply generated secret manifests
for secret_file in /tmp/postgres-secret.yaml /tmp/ai-secret.yaml /tmp/auth-secret.yaml; do
  if [ -f "$secret_file" ]; then
    $KUBECTL apply -f "$secret_file" -n "$NAMESPACE"
  else
    echo -e "${RED}❌ ERROR: $secret_file not found${NC}"
    exit 1
  fi
done

echo -e "${GREEN}✅ Secrets applied to cluster${NC}"
$KUBECTL get secrets -n "$NAMESPACE"
echo ""

# ============================================================================
# STEP 7: Install/Upgrade Helm Chart
# ============================================================================
echo -e "${BLUE}[STEP 7/9]${NC} Installing Helm chart..."

# Check if helm/todo-chatbot exists
if [ ! -d "helm/todo-chatbot" ]; then
  echo -e "${RED}❌ ERROR: helm/todo-chatbot not found${NC}"
  echo -e "${RED}   Please run Helm chart generation first${NC}"
  exit 1
fi

# Check if release exists
if helm list -n "$NAMESPACE" | grep -q "$HELM_RELEASE"; then
  echo -e "${YELLOW}⚙  Upgrading existing release...${NC}"
  helm upgrade "$HELM_RELEASE" ./helm/todo-chatbot \
    --namespace "$NAMESPACE" \
    --set backend.image.repository=todo-backend \
    --set backend.image.tag=1.0.0 \
    --set backend.image.pullPolicy=Never \
    --set frontend.image.repository=todo-frontend \
    --set frontend.image.tag=1.0.0 \
    --set frontend.image.pullPolicy=Never \
    --set postgres.enabled=false \
    --set backend.replicaCount=1 \
    --set frontend.replicaCount=1 \
    --set frontend.service.type=LoadBalancer \
    --wait --timeout=10m
else
  echo -e "${YELLOW}⚙  Installing new release...${NC}"
  helm install "$HELM_RELEASE" ./helm/todo-chatbot \
    --namespace "$NAMESPACE" \
    --create-namespace \
    --set backend.image.repository=todo-backend \
    --set backend.image.tag=1.0.0 \
    --set backend.image.pullPolicy=Never \
    --set frontend.image.repository=todo-frontend \
    --set frontend.image.tag=1.0.0 \
    --set frontend.image.pullPolicy=Never \
    --set postgres.enabled=false \
    --set backend.replicaCount=1 \
    --set frontend.replicaCount=1 \
    --set frontend.service.type=LoadBalancer \
    --wait --timeout=10m
fi

echo -e "${GREEN}✅ Helm chart deployed${NC}"
echo ""

# ============================================================================
# STEP 8: Verify Deployment
# ============================================================================
echo -e "${BLUE}[STEP 8/9]${NC} Verifying deployment..."

# Wait for pods to be ready
echo -e "${YELLOW}⚙  Waiting for pods to reach Running status...${NC}"
$KUBECTL wait --for=condition=Ready pods --all -n "$NAMESPACE" --timeout=300s || true

# Show all resources
echo -e "${GREEN}All resources in namespace $NAMESPACE:${NC}"
$KUBECTL get all -n "$NAMESPACE"
echo ""

# Check pod status
BACKEND_POD=$($KUBECTL get pods -n "$NAMESPACE" -l app.kubernetes.io/name=backend -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
FRONTEND_POD=$($KUBECTL get pods -n "$NAMESPACE" -l app.kubernetes.io/name=frontend -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -n "$BACKEND_POD" ]; then
  echo -e "${GREEN}✅ Backend pod: $BACKEND_POD${NC}"
else
  echo -e "${YELLOW}⚠  Backend pod not found${NC}"
fi

if [ -n "$FRONTEND_POD" ]; then
  echo -e "${GREEN}✅ Frontend pod: $FRONTEND_POD${NC}"
else
  echo -e "${YELLOW}⚠  Frontend pod not found${NC}"
fi

echo ""

# ============================================================================
# STEP 9: Get Access URL
# ============================================================================
echo -e "${BLUE}[STEP 9/9]${NC} Getting application access URL..."

# Get service URL
echo -e "${YELLOW}⚙  Retrieving frontend service URL...${NC}"
minikube service frontend-service -n "$NAMESPACE" --url > /tmp/frontend-url.txt 2>/dev/null &
sleep 3
pkill -P $$ minikube 2>/dev/null || true

if [ -f /tmp/frontend-url.txt ]; then
  FRONTEND_URL=$(cat /tmp/frontend-url.txt | head -1)
  echo -e "${GREEN}✅ Frontend accessible at: ${CYAN}$FRONTEND_URL${NC}"
else
  echo -e "${YELLOW}⚠  Could not retrieve frontend URL automatically${NC}"
  echo -e "${YELLOW}   Run: minikube service frontend-service -n $NAMESPACE${NC}"
fi

echo ""

# ============================================================================
# Deployment Summary
# ============================================================================
echo -e "${CYAN}╔═══════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║  Deployment Complete! 🎉                              ║${NC}"
echo -e "${CYAN}╚═══════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${GREEN}✅ All steps completed successfully!${NC}"
echo ""
echo -e "${YELLOW}Quick Commands:${NC}"
echo -e "  View pods:      ${BLUE}kubectl get pods -n $NAMESPACE${NC}"
echo -e "  View services:  ${BLUE}kubectl get services -n $NAMESPACE${NC}"
echo -e "  View logs:      ${BLUE}kubectl logs -n $NAMESPACE -l app.kubernetes.io/name=backend${NC}"
echo -e "  Access app:     ${BLUE}minikube service frontend-service -n $NAMESPACE${NC}"
echo ""
echo -e "${YELLOW}Secrets Created:${NC}"
echo -e "  ${BLUE}• postgres-secret${NC} (6 keys from DATABASE_URL)"
echo -e "  ${BLUE}• ai-secret${NC} (2 keys from API KEY)"
echo -e "  ${BLUE}• auth-secret${NC} (2 keys from AUTH secrets)"
echo ""
echo -e "${YELLOW}Troubleshooting:${NC}"
echo -e "  Check pod status:  ${BLUE}kubectl describe pod <pod-name> -n $NAMESPACE${NC}"
echo -e "  View pod logs:     ${BLUE}kubectl logs <pod-name> -n $NAMESPACE${NC}"
echo -e "  Delete deployment: ${BLUE}helm uninstall $HELM_RELEASE -n $NAMESPACE${NC}"
echo ""
