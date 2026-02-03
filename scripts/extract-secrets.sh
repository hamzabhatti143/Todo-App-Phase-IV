#!/bin/bash

# ============================================================================
# SECRET EXTRACTION SCRIPT FOR KUBERNETES DEPLOYMENT
# ============================================================================
# This script automatically extracts secrets from backend/.env and creates
# Kubernetes Secrets programmatically. NO MANUAL SECRET ENTRY ALLOWED.
#
# Usage: ./scripts/extract-secrets.sh [--namespace todo-chatbot]
# ============================================================================

set -euo pipefail  # Exit on error, undefined variables, and pipeline failures

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default namespace
NAMESPACE="todo-chatbot"

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
    --namespace)
      NAMESPACE="$2"
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--namespace NAME]"
      echo "  --namespace NAME    Kubernetes namespace (default: todo-chatbot)"
      exit 0
      ;;
    *)
      echo -e "${RED}❌ Unknown option: $1${NC}"
      exit 1
      ;;
  esac
done

echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Kubernetes Secret Extraction (Automated)${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""

# ============================================================================
# T006: Verify backend/.env exists
# ============================================================================
ENV_FILE="backend/.env"

echo -e "${YELLOW}[1/6]${NC} Verifying backend/.env file..."
if [ ! -f "$ENV_FILE" ]; then
  echo -e "${RED}❌ ERROR: $ENV_FILE does not exist${NC}"
  echo -e "${RED}   Please create backend/.env with required secrets${NC}"
  exit 1
fi
echo -e "${GREEN}✅ Found $ENV_FILE${NC}"
echo ""

# ============================================================================
# T011: Parse DATABASE_URL using sed regex
# ============================================================================
echo -e "${YELLOW}[2/6]${NC} Parsing DATABASE_URL..."

# Read DATABASE_URL from .env
DATABASE_URL=$(grep -E "^DATABASE_URL=" "$ENV_FILE" | sed 's/DATABASE_URL=//' | tr -d '"' | tr -d "'")

if [ -z "$DATABASE_URL" ]; then
  echo -e "${RED}❌ ERROR: DATABASE_URL not found in $ENV_FILE${NC}"
  exit 1
fi

# Extract components using sed patterns (per your specification)
# Format: postgresql://user:password@host:port/database?params
# Handle both with and without port specification
POSTGRES_USER=$(echo "$DATABASE_URL" | sed -n 's|^postgresql://\([^:]*\):.*|\1|p')
POSTGRES_PASSWORD=$(echo "$DATABASE_URL" | sed -n 's|^postgresql://[^:]*:\([^@]*\)@.*|\1|p')

# Extract host (may include port or go directly to /database)
HOST_PORT_DB=$(echo "$DATABASE_URL" | sed -n 's|^postgresql://[^@]*@\(.*\)|\1|p')

# Check if port is present (format: host:port/db or host/db)
if echo "$HOST_PORT_DB" | grep -q ":"; then
  # Port is present
  POSTGRES_HOST=$(echo "$HOST_PORT_DB" | sed -n 's|\([^:]*\):.*|\1|p')
  POSTGRES_PORT=$(echo "$HOST_PORT_DB" | sed -n 's|[^:]*:\([^/]*\)/.*|\1|p')
else
  # No port, default to 5432
  POSTGRES_HOST=$(echo "$HOST_PORT_DB" | sed -n 's|\([^/]*\)/.*|\1|p')
  POSTGRES_PORT="5432"
fi

POSTGRES_DB=$(echo "$DATABASE_URL" | sed -n 's|^postgresql://[^/]*/\([^?]*\).*|\1|p')

# Validate extraction
if [ -z "$POSTGRES_USER" ] || [ -z "$POSTGRES_PASSWORD" ] || [ -z "$POSTGRES_HOST" ] || [ -z "$POSTGRES_PORT" ] || [ -z "$POSTGRES_DB" ]; then
  echo -e "${RED}❌ ERROR: Failed to parse DATABASE_URL${NC}"
  echo -e "${RED}   Expected format: postgresql://user:password@host:port/database${NC}"
  echo -e "${RED}   Got: ${DATABASE_URL:0:50}...${NC}"
  exit 1
fi

echo -e "${GREEN}✅ DATABASE_URL parsed successfully:${NC}"
echo -e "   User: ${POSTGRES_USER}"
echo -e "   Host: ${POSTGRES_HOST}"
echo -e "   Port: ${POSTGRES_PORT}"
echo -e "   Database: ${POSTGRES_DB}"
echo -e "   Password: $(echo "$POSTGRES_PASSWORD" | sed 's/./*/g')"
echo ""

# ============================================================================
# T012: AI Provider Detection
# ============================================================================
echo -e "${YELLOW}[3/6]${NC} Detecting AI provider..."

# Check for GEMINI_API_KEY first
if grep -q "^GEMINI_API_KEY=" "$ENV_FILE"; then
  AI_PROVIDER="gemini"
  AI_API_KEY=$(grep -E "^GEMINI_API_KEY=" "$ENV_FILE" | sed 's/GEMINI_API_KEY=//' | tr -d '"' | tr -d "'")
  echo -e "${GREEN}✅ Detected: Google Gemini${NC}"
# Fallback to OPENAI_API_KEY
elif grep -q "^OPENAI_API_KEY=" "$ENV_FILE"; then
  AI_PROVIDER="openai"
  AI_API_KEY=$(grep -E "^OPENAI_API_KEY=" "$ENV_FILE" | sed 's/OPENAI_API_KEY=//' | tr -d '"' | tr -d "'")
  echo -e "${GREEN}✅ Detected: OpenAI${NC}"
else
  echo -e "${RED}❌ ERROR: No AI API key found${NC}"
  echo -e "${RED}   Expected GEMINI_API_KEY or OPENAI_API_KEY in $ENV_FILE${NC}"
  exit 1
fi

if [ -z "$AI_API_KEY" ]; then
  echo -e "${RED}❌ ERROR: AI API key is empty${NC}"
  exit 1
fi

echo -e "   Provider: ${AI_PROVIDER}"
echo -e "   API Key: ${AI_API_KEY:0:10}...$(echo "$AI_API_KEY" | tail -c 5)"
echo ""

# ============================================================================
# T013: Extract Auth Secrets
# ============================================================================
echo -e "${YELLOW}[4/6]${NC} Extracting authentication secrets..."

BETTER_AUTH_SECRET=$(grep -E "^BETTER_AUTH_SECRET=" "$ENV_FILE" | sed 's/BETTER_AUTH_SECRET=//' | tr -d '"' | tr -d "'" || echo "")
JWT_SECRET_KEY=$(grep -E "^JWT_SECRET_KEY=" "$ENV_FILE" | sed 's/JWT_SECRET_KEY=//' | tr -d '"' | tr -d "'" || echo "")

if [ -z "$BETTER_AUTH_SECRET" ]; then
  echo -e "${RED}❌ ERROR: BETTER_AUTH_SECRET not found in $ENV_FILE${NC}"
  exit 1
fi

if [ -z "$JWT_SECRET_KEY" ]; then
  echo -e "${RED}❌ ERROR: JWT_SECRET_KEY not found in $ENV_FILE${NC}"
  exit 1
fi

echo -e "${GREEN}✅ Auth secrets extracted:${NC}"
echo -e "   BETTER_AUTH_SECRET: ${BETTER_AUTH_SECRET:0:10}..."
echo -e "   JWT_SECRET_KEY: ${JWT_SECRET_KEY:0:10}..."
echo ""

# ============================================================================
# T014-T016: Create Kubernetes Secrets Programmatically
# ============================================================================
echo -e "${YELLOW}[5/6]${NC} Creating Kubernetes Secrets..."

# Check if we can use kubectl (will use minikube kubectl if not available)
if command -v kubectl &> /dev/null; then
  KUBECTL="kubectl"
else
  echo -e "${YELLOW}⚠  kubectl not found, using minikube kubectl --${NC}"
  KUBECTL="minikube kubectl --"
fi

# T014: Create postgres-secret
echo -e "Creating ${BLUE}postgres-secret${NC}..."
$KUBECTL create secret generic postgres-secret \
  --from-literal=postgres-user="$POSTGRES_USER" \
  --from-literal=postgres-password="$POSTGRES_PASSWORD" \
  --from-literal=postgres-host="$POSTGRES_HOST" \
  --from-literal=postgres-port="$POSTGRES_PORT" \
  --from-literal=postgres-db="$POSTGRES_DB" \
  --from-literal=connection-string="$DATABASE_URL" \
  --namespace="$NAMESPACE" \
  --dry-run=client -o yaml > /tmp/postgres-secret.yaml

# T015: Create ai-secret
echo -e "Creating ${BLUE}ai-secret${NC}..."
$KUBECTL create secret generic ai-secret \
  --from-literal=api-key="$AI_API_KEY" \
  --from-literal=provider="$AI_PROVIDER" \
  --namespace="$NAMESPACE" \
  --dry-run=client -o yaml > /tmp/ai-secret.yaml

# T016: Create auth-secret
echo -e "Creating ${BLUE}auth-secret${NC}..."
$KUBECTL create secret generic auth-secret \
  --from-literal=better-auth-secret="$BETTER_AUTH_SECRET" \
  --from-literal=jwt-secret-key="$JWT_SECRET_KEY" \
  --namespace="$NAMESPACE" \
  --dry-run=client -o yaml > /tmp/auth-secret.yaml

echo -e "${GREEN}✅ Secret manifests generated:${NC}"
echo -e "   - /tmp/postgres-secret.yaml"
echo -e "   - /tmp/ai-secret.yaml"
echo -e "   - /tmp/auth-secret.yaml"
echo ""

# ============================================================================
# T018: Summary and Documentation
# ============================================================================
echo -e "${YELLOW}[6/6]${NC} Secret Extraction Summary"
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${GREEN}✅ All secrets extracted successfully!${NC}"
echo ""
echo -e "Secrets created from backend/.env:"
echo -e "  ${BLUE}1. postgres-secret${NC} (6 keys)"
echo -e "     ├─ postgres-user       ← DATABASE_URL (extracted)"
echo -e "     ├─ postgres-password   ← DATABASE_URL (extracted)"
echo -e "     ├─ postgres-host       ← DATABASE_URL (extracted)"
echo -e "     ├─ postgres-port       ← DATABASE_URL (extracted)"
echo -e "     ├─ postgres-db         ← DATABASE_URL (extracted)"
echo -e "     └─ connection-string   ← DATABASE_URL (full)"
echo ""
echo -e "  ${BLUE}2. ai-secret${NC} (2 keys)"
echo -e "     ├─ api-key             ← ${AI_PROVIDER^^}_API_KEY"
echo -e "     └─ provider            ← Detected: ${AI_PROVIDER}"
echo ""
echo -e "  ${BLUE}3. auth-secret${NC} (2 keys)"
echo -e "     ├─ better-auth-secret  ← BETTER_AUTH_SECRET"
echo -e "     └─ jwt-secret-key      ← JWT_SECRET_KEY"
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "  1. Apply secrets to cluster:"
echo -e "     ${BLUE}kubectl apply -f /tmp/postgres-secret.yaml${NC}"
echo -e "     ${BLUE}kubectl apply -f /tmp/ai-secret.yaml${NC}"
echo -e "     ${BLUE}kubectl apply -f /tmp/auth-secret.yaml${NC}"
echo ""
echo -e "  2. Verify secrets were created:"
echo -e "     ${BLUE}kubectl get secrets -n $NAMESPACE${NC}"
echo ""
echo -e "${GREEN}✅ Secret extraction complete!${NC}"
