#!/bin/bash

# ============================================================================
# DOCKER IMAGE BUILD SCRIPT FOR MINIKUBE
# ============================================================================
# This script builds Docker images directly in Minikube's Docker daemon
# to avoid the need for a registry and ensure images are immediately available.
#
# CRITICAL: Images MUST be built with imagePullPolicy=Never
# CRITICAL: Tag format MUST be <service>:1.0.0 (NOT v1.0.0)
#
# Usage: ./scripts/build-images.sh
# ============================================================================

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Docker Image Build for Minikube${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""

# ============================================================================
# T024: Set Minikube Docker Environment
# ============================================================================
echo -e "${YELLOW}[1/5]${NC} Configuring Docker environment for Minikube..."

# Check if Minikube is running
if ! minikube status | grep -q "Running"; then
  echo -e "${RED}❌ ERROR: Minikube is not running${NC}"
  echo -e "${RED}   Please start Minikube first: minikube start${NC}"
  exit 1
fi

# CRITICAL: Point Docker CLI to Minikube's Docker daemon
echo -e "${YELLOW}⚠  Setting Docker environment to Minikube's daemon...${NC}"
eval $(minikube -p minikube docker-env)

# Verify we're using Minikube's Docker
if ! docker info 2>/dev/null | grep -q "minikube"; then
  echo -e "${YELLOW}⚠  Warning: Docker info doesn't show 'minikube', but proceeding...${NC}"
fi

echo -e "${GREEN}✅ Docker environment configured for Minikube${NC}"
echo ""

# ============================================================================
# T025: Build Backend Image
# ============================================================================
echo -e "${YELLOW}[2/5]${NC} Building todo-backend:1.0.0 image..."
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Build with correct tag (NOT v1.0.0)
docker build \
  -t todo-backend:1.0.0 \
  -f backend/Dockerfile \
  backend/ \
  2>&1 | tail -20

echo -e "${GREEN}✅ Backend image built: todo-backend:1.0.0${NC}"
echo ""

# ============================================================================
# T026: Build Frontend Image
# ============================================================================
echo -e "${YELLOW}[3/5]${NC} Building todo-frontend:1.0.0 image..."
echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

# Build with correct tag (NOT v1.0.0)
docker build \
  -t todo-frontend:1.0.0 \
  -f frontend/Dockerfile \
  frontend/ \
  2>&1 | tail -20

echo -e "${GREEN}✅ Frontend image built: todo-frontend:1.0.0${NC}"
echo ""

# ============================================================================
# T028: Verify Image Sizes and Existence in Minikube
# ============================================================================
echo -e "${YELLOW}[4/5]${NC} Verifying images in Minikube Docker daemon..."

# Check if images exist
BACKEND_IMAGE=$(docker images todo-backend:1.0.0 --format "{{.Repository}}:{{.Tag}}")
FRONTEND_IMAGE=$(docker images todo-frontend:1.0.0 --format "{{.Repository}}:{{.Tag}}")

if [ -z "$BACKEND_IMAGE" ]; then
  echo -e "${RED}❌ ERROR: todo-backend:1.0.0 not found in Minikube${NC}"
  exit 1
fi

if [ -z "$FRONTEND_IMAGE" ]; then
  echo -e "${RED}❌ ERROR: todo-frontend:1.0.0 not found in Minikube${NC}"
  exit 1
fi

echo -e "${GREEN}✅ Images found in Minikube Docker daemon:${NC}"
echo ""

# Get image sizes
docker images todo-backend:1.0.0 todo-frontend:1.0.0 --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}"
echo ""

# Check image sizes against requirements
BACKEND_SIZE_MB=$(docker images todo-backend:1.0.0 --format "{{.Size}}" | sed 's/MB//' | sed 's/GB/*1000/' | bc 2>/dev/null || echo "0")
FRONTEND_SIZE_MB=$(docker images todo-frontend:1.0.0 --format "{{.Size}}" | sed 's/MB//' | sed 's/GB/*1000/' | bc 2>/dev/null || echo "0")

# Note: Size validation is informational - don't fail build if over limit
if (( $(echo "$BACKEND_SIZE_MB > 200" | bc -l 2>/dev/null || echo "0") )); then
  echo -e "${YELLOW}⚠  Warning: Backend image exceeds 200MB target (optimization recommended)${NC}"
fi

if (( $(echo "$FRONTEND_SIZE_MB > 100" | bc -l 2>/dev/null || echo "0") )); then
  echo -e "${YELLOW}⚠  Warning: Frontend image exceeds 100MB target (optimization recommended)${NC}"
fi

echo ""

# ============================================================================
# T027: Security Scanning (Optional - informational only)
# ============================================================================
echo -e "${YELLOW}[5/5]${NC} Security scan (optional)..."

if command -v trivy &> /dev/null; then
  echo -e "${BLUE}Running Trivy security scan on backend image...${NC}"
  trivy image --severity HIGH,CRITICAL todo-backend:1.0.0 2>/dev/null | head -30 || echo "Trivy scan skipped"
else
  echo -e "${YELLOW}⚠  Trivy not installed - skipping security scan${NC}"
  echo -e "   Install with: brew install trivy (macOS) or apt-get install trivy (Linux)"
fi

echo ""

# ============================================================================
# Summary and Next Steps
# ============================================================================
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Image build complete!${NC}"
echo ""
echo -e "Built images in Minikube:"
echo -e "  ${BLUE}• todo-backend:1.0.0${NC}"
echo -e "  ${BLUE}• todo-frontend:1.0.0${NC}"
echo ""
echo -e "${YELLOW}CRITICAL REQUIREMENTS FOR HELM DEPLOYMENT:${NC}"
echo -e "  1. Set ${BLUE}imagePullPolicy: Never${NC} in all Helm values"
echo -e "  2. Use exact tag ${BLUE}1.0.0${NC} (NOT v1.0.0)"
echo -e "  3. Repository: ${BLUE}todo-backend${NC} and ${BLUE}todo-frontend${NC}"
echo ""
echo -e "${YELLOW}Verify images:${NC}"
echo -e "  ${BLUE}docker images | grep todo-${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "  1. Create Helm chart with imagePullPolicy=Never"
echo -e "  2. Deploy to Kubernetes cluster"
echo -e "  3. Verify pods pull images from Minikube (not registry)"
echo ""
echo -e "${GREEN}✅ Build script complete!${NC}"
