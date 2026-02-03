<!--
Sync Impact Report:
- Version: 1.1.0 → 2.0.0 (MAJOR bump - Phase IV principles fundamentally change deployment workflow)
- Principles modified:
  - XIII. AI-Assisted DevOps: Enhanced with explicit secret management rules
  - XIV. Kubernetes Deployment Standards: Added ConfigMap/Secret management details
  - XV. Container Security & Optimization: Enhanced with secret scanning requirements
- Sections added:
  - XVI. Secret Management (NEW - Critical security principle)
  - Secret Source of Truth (under Development Workflow)
  - Secret Extraction Automation (under Development Workflow)
  - Deployment Documentation: Added AI_INTERACTIONS.md requirement
  - Environment Variables: Added SECRET_EXTRACTION.md documentation
- Templates requiring updates:
  ✅ plan-template.md - Constitution Check now includes secret management validation
  ✅ spec-template.md - Requirements structure supports infrastructure security
  ✅ tasks-template.md - Task categorization includes secret extraction tasks
- Follow-up TODOs: None - all placeholders filled with Phase IV requirements
- Breaking Changes:
  - All deployments MUST use automated secret extraction from backend/.env
  - Manual secret entry is now PROHIBITED
  - New documentation requirements for secret management
-->

# Todo Full-Stack Web Application Constitution

## Core Principles

### I. Monorepo Organization

The project MUST be organized as a monorepo with clear separation of concerns:
- `frontend/` - Next.js 16+ application (App Router)
- `backend/` - FastAPI application
- `specs/` - Spec-Kit Plus specifications organized by type
- `.claude/` - Agent configurations for specialized development
- `k8s/` - Kubernetes manifests and Helm charts (Phase IV)
- `docker-compose.yml` - Development environment orchestration

**Rationale**: Monorepo enables atomic cross-stack changes, shared tooling, and unified versioning while maintaining clear boundaries between frontend, backend, specifications, and infrastructure.

### II. Code Quality Standards (NON-NEGOTIABLE)

All code MUST adhere to strict quality standards:
- **TypeScript**: Strict mode enabled, zero `any` types allowed
- **Python**: Type hints mandatory on all function signatures
- **Function Size**: Maximum 30 lines per function
- **DRY Principle**: No code duplication; extract reusable utilities
- **Error Handling**: Comprehensive try-catch with meaningful messages
- **Naming**: Clear, descriptive variable and function names

**Rationale**: These constraints prevent technical debt accumulation and ensure code remains maintainable and reviewable by humans and AI agents.

### III. Frontend Architecture (Next.js 16+)

Frontend MUST follow App Router conventions:
- **Server Components**: Default for all components
- **Client Components**: Only when interactivity required (`'use client'` directive)
- **Styling**: Tailwind CSS exclusively (no inline styles, no CSS modules)
- **API Client**: Centralized client at `lib/api.ts` for all backend calls
- **Forms**: Zod validation for all user inputs
- **State Management**: Loading and error states for every async operation

**Rationale**: Server Components reduce bundle size and improve performance. Centralized API client ensures consistent error handling and JWT token management.

### IV. Backend Architecture (FastAPI)

Backend MUST implement RESTful patterns:
- **ORM**: SQLModel for all database operations
- **Validation**: Pydantic schemas for request/response contracts
- **Authentication**: JWT middleware on all protected routes
- **Status Codes**: Proper HTTP codes (200, 201, 400, 401, 404, 500)
- **CORS**: Configured for frontend origin only
- **Configuration**: Environment variables for all secrets and URLs

**Rationale**: FastAPI's type system integrates with SQLModel and Pydantic for end-to-end type safety. Proper status codes enable clear frontend error handling.

### V. Database Standards

Database layer MUST follow these rules:
- **Provider**: Neon Serverless PostgreSQL exclusively
- **ORM**: SQLModel models with `Table=True`
- **Migrations**: Alembic for all schema changes (version controlled)
- **Constraints**: Foreign keys enforced at database level
- **Indexes**: Required on `user_id` and `created_at` columns
- **Timestamps**: `created_at` and `updated_at` on all tables
- **Soft Deletes**: Implemented where data retention required

**Rationale**: Neon provides serverless scaling. Alembic migrations ensure reproducible schema evolution. Indexes on user_id enable efficient multi-tenant queries.

### VI. Authentication Architecture (NON-NEGOTIABLE)

Authentication MUST use JWT tokens with Better Auth:
- **Frontend**: Better Auth library with JWT plugin enabled
- **Token Storage**: Secure httpOnly cookies (preferred) or localStorage
- **Token Transport**: `Authorization: Bearer <token>` header on all requests
- **Backend Verification**: JWT signature verified with shared `BETTER_AUTH_SECRET`
- **User Isolation**: `user_id` extracted from token and matched with URL parameter
- **Unauthorized Access**: Return 401 status for invalid/missing tokens
- **Token Expiry**: 7 days default with automatic refresh

**Rationale**: JWT enables stateless authentication. Shared secret between frontend/backend ensures trust. User ID matching prevents privilege escalation.

### VII. API Endpoint Structure

All API endpoints MUST follow consistent patterns:
- **Base URL**: `/api/{user_id}/tasks`
- **User Isolation**: All endpoints filtered by authenticated user's ID
- **CRUD Operations**:
  - `GET /api/{user_id}/tasks` - List user's tasks
  - `POST /api/{user_id}/tasks` - Create task
  - `GET /api/{user_id}/tasks/{id}` - Get task detail
  - `PUT /api/{user_id}/tasks/{id}` - Update task
  - `DELETE /api/{user_id}/tasks/{id}` - Delete task
  - `PATCH /api/{user_id}/tasks/{id}/complete` - Toggle completion

**Rationale**: URL-based user_id makes authorization explicit and auditable. RESTful verbs ensure predictable behavior.

### VIII. Spec-Driven Development (NON-NEGOTIABLE)

All development MUST follow Spec-Kit Plus workflow:
1. **Specify**: `/sp.specify` - Create feature specification in `specs/features/`
2. **Plan**: `/sp.plan` - Generate implementation plan with architecture decisions
3. **Tasks**: `/sp.tasks` - Break down into dependency-ordered tasks
4. **Implement**: Use specialized agents (@fastapi-backend-dev, @nextjs-frontend-dev)
5. **Review**: @code-reviewer validates against constitution
6. **Document**: @documentation-writer updates all relevant docs

**Manual coding is prohibited**. All code changes MUST originate from specifications.

**Rationale**: Spec-driven development ensures requirements are captured before implementation, reducing rework and enabling AI agents to work autonomously.

### IX. Agent-Based Development

Development MUST leverage specialized agents:
- **@fastapi-backend-dev**: Backend implementation (FastAPI, SQLModel)
- **@nextjs-frontend-dev**: Frontend implementation (Next.js, TypeScript, Tailwind)
- **@database-architect**: Schema design (PostgreSQL, SQLModel, Alembic)
- **@auth-expert**: Authentication integration (Better Auth, JWT)
- **@code-reviewer**: Full-stack code review against constitution
- **@api-integration-specialist**: Frontend-backend integration testing
- **@documentation-writer**: Documentation maintenance
- **@deployment-specialist**: Environment and deployment configuration
- **@k8s-architect**: Kubernetes architecture and deployment design (Phase IV)
- **@deployment-manager**: Orchestrates deployments using AI DevOps tools (Phase IV)
- **@verification-lead**: Post-deployment verification and testing (Phase IV)

**Auto-invoke Skills**:
- **monorepo-navigation**: Auto-navigate between frontend/backend
- **spec-kit-integration**: Auto-reference specs before implementation
- **jwt-auth-workflow**: Auto-handle JWT authentication patterns
- **gordon-docker**: Docker AI operations (Phase IV)
- **kubectl-ai**: Kubernetes AI operations (Phase IV)
- **kagent-ops**: Cluster analysis and optimization (Phase IV)
- **minikube-ops**: Local Kubernetes cluster management (Phase IV)

**Rationale**: Specialized agents encode domain expertise and ensure consistent patterns across the codebase and infrastructure.

### X. Testing & Quality Gates

Before marking any feature complete:
- **Type Safety**: TypeScript and Python type checkers MUST pass
- **Linting**: ESLint (frontend) and Ruff (backend) MUST pass with zero warnings
- **Code Review**: @code-reviewer MUST approve implementation
- **Integration Test**: @api-integration-specialist MUST verify frontend-backend flow
- **Authentication Test**: JWT flow MUST work end-to-end
- **User Isolation**: MUST verify user can only access own data
- **Documentation**: MUST update README, CLAUDE.md, and specs

**Rationale**: Quality gates prevent bugs from reaching production and ensure all code meets constitution standards.

### XI. Cloud-Native First (Phase IV)

All infrastructure solutions MUST follow cloud-native principles:
- **Containerization**: All services MUST run in containers (Docker)
- **Orchestration**: Kubernetes for all production deployments
- **Declarative Configuration**: Infrastructure as YAML manifests
- **Stateless Services**: Application state externalized to databases
- **Health Checks**: Liveness and readiness probes MUST be defined
- **Resource Limits**: CPU and memory limits MUST be specified
- **12-Factor App**: Follow twelve-factor app methodology

**Rationale**: Cloud-native architecture enables portability, scalability, and resilience. Declarative configuration ensures reproducibility.

### XII. Infrastructure as Code (Phase IV - NON-NEGOTIABLE)

All infrastructure MUST be declarative and version-controlled:
- **Containerization**: Dockerfiles in `backend/` and `frontend/` directories
- **Orchestration**: Kubernetes manifests in `k8s/` directory
- **Package Management**: Helm charts for application deployment
- **Version Control**: All manifests committed to Git repository
- **No Manual Configuration**: Console/CLI manual operations prohibited
- **Reproducibility**: Any environment MUST be recreatable from Git

**Rationale**: Infrastructure as Code enables version control, peer review, rollback capability, and consistent environments.

### XIII. AI-Assisted DevOps (Phase IV - NON-NEGOTIABLE)

All DevOps operations MUST leverage AI tools when available:
- **Docker Operations**: Use Gordon AI Agent for Dockerfile generation, optimization, and troubleshooting
- **Kubernetes Deployments**: Use kubectl-ai for deployment operations and scaling
- **Cluster Analysis**: Use Kagent for health monitoring and optimization
- **Progressive Workflow**: develop → build → deploy → verify
- **Documentation**: Record all AI interactions and prompts in `AI_INTERACTIONS.md`
- **Learning**: Capture successful patterns for reuse
- **Secret Management**: Automated extraction from `backend/.env` (NEVER manual entry)

**Zero manual coding applies to infrastructure**. All Dockerfiles, manifests, and charts MUST be AI-generated.

**Rationale**: AI-assisted DevOps ensures best practices, reduces errors, and maintains consistency. Documentation of AI interactions enables learning and troubleshooting. Automated secret extraction prevents credential leakage.

### XIV. Kubernetes Deployment Standards (Phase IV)

All Kubernetes deployments MUST follow these standards:
- **Namespace Isolation**: Dedicated namespace for todo-chatbot application
- **Resource Quotas**: Namespace quotas defined for CPU and memory
- **Deployment Strategy**: Rolling updates with zero downtime
- **Service Discovery**: Kubernetes Services for internal communication
- **Ingress**: Ingress resources for external access
- **ConfigMaps**: External configuration via ConfigMaps (non-sensitive data)
- **Secrets**: Sensitive data via Kubernetes Secrets (extracted from backend/.env)
- **Persistent Storage**: StatefulSets for stateful components (database)
- **Labels**: Consistent labeling (app, component, version)

**Secret Creation**: All Kubernetes Secrets MUST be created programmatically by parsing `backend/.env` file. Manual secret creation is PROHIBITED.

**Rationale**: These standards ensure production-grade deployments with proper resource management, security, and operational characteristics. Automated secret extraction ensures single source of truth.

### XV. Container Security & Optimization (Phase IV)

All container images MUST meet security and optimization standards:
- **Base Images**: Use official, minimal base images (alpine, distroless)
- **Multi-stage Builds**: Separate build and runtime stages
- **Security Scanning**: Images MUST pass vulnerability scans
- **Secret Scanning**: Images MUST NOT contain any secrets or .env files
- **Non-root User**: Containers MUST run as non-root user
- **Image Size**: Optimize for minimal size (remove build tools, use .dockerignore)
- **Layer Caching**: Optimize layer order for build performance
- **Version Pinning**: Pin all dependency versions
- **Health Endpoints**: Expose /health and /ready endpoints

**Rationale**: Secure, optimized containers reduce attack surface, improve startup time, and minimize resource consumption. Secret scanning prevents accidental credential exposure.

### XVI. Secret Management (Phase IV - NON-NEGOTIABLE)

All secrets MUST be managed through a single source of truth with automated extraction:

**Single Source of Truth**:
- **File**: `backend/.env` is the ONLY location for secrets
- **Required Secrets**:
  - `DATABASE_URL` - PostgreSQL connection string with credentials
  - `BETTER_AUTH_SECRET` - JWT signing key
  - `JWT_SECRET_KEY` - Additional JWT key
  - `OPENAI_API_KEY` or `GEMINI_API_KEY` - AI service credentials
- **Format**: Standard .env format (KEY=value)

**Automated Extraction Rules**:
1. MUST read secrets from `backend/.env` file programmatically
2. MUST parse `DATABASE_URL` to extract individual database credentials (user, password, host, port, database)
3. MUST create Kubernetes Secrets using extracted values
4. NEVER hardcode secrets in any file (Dockerfiles, manifests, Helm charts)
5. NEVER commit secrets to version control
6. NEVER prompt user for manual secret entry
7. MUST use `.env.example` as template (without actual values)
8. MUST add `.env` to `.gitignore`

**Secret Rotation**:
- Document rotation procedures in `SECRET_ROTATION.md`
- Update `backend/.env` file with new secrets
- Redeploy using automated extraction process

**Verification**:
- Scan Docker images for secrets before push
- Verify no secrets in Git history
- Validate Kubernetes Secrets match .env file

**Rationale**: Single source of truth prevents secret drift. Automated extraction eliminates human error and credential leakage. Programmatic secret management enables reproducible deployments.

## Architecture & Stack

### Technology Stack

**Frontend**:
- Next.js 16+ with App Router
- TypeScript (strict mode)
- Tailwind CSS
- Better Auth (JWT plugin)
- Zod validation

**Backend**:
- Python 3.11+
- FastAPI framework
- SQLModel ORM
- Pydantic schemas
- JWT authentication

**Database**:
- Neon Serverless PostgreSQL
- Alembic migrations

**Development**:
- Docker Compose (local environment)
- Claude Code + Spec-Kit Plus
- Specialized agents (11 agents + 7 skills)

**AI DevOps Tools (Phase IV)**:
- Gordon (Docker AI Agent) - Dockerfile generation and optimization
- kubectl-ai - Kubernetes deployment automation
- Kagent - Cluster health analysis and optimization
- Minikube - Local Kubernetes development cluster

**Container & Orchestration (Phase IV)**:
- Docker Desktop 4.53+ (with Gordon enabled)
- Kubernetes (Minikube for local, production-ready manifests)
- Helm 3+ (package management)

### Project Structure

```
todo-fullstack-web/
├── .claude/                 # Agent configurations
│   ├── agents/             # Development agents (k8s-architect, deployment-manager, etc.)
│   ├── subagents/          # Sub-agents (docker-specialist, helm-expert, kubectl-operator, etc.)
│   ├── skills/             # Auto-invoke skills (gordon-docker, kubectl-ai, kagent-ops, etc.)
│   └── commands/           # Custom workflows
├── .specify/               # Spec-Kit Plus configuration
│   ├── memory/
│   │   └── constitution.md # This file
│   ├── templates/          # Spec, plan, tasks templates
│   └── scripts/            # Automation scripts
├── specs/                  # Feature specifications
│   ├── overview.md
│   ├── features/           # Feature specs
│   ├── api/                # API endpoint specs
│   ├── database/           # Schema specs
│   └── ui/                 # UI component specs
├── frontend/               # Next.js application
│   ├── app/                # App Router pages
│   ├── components/         # React components
│   ├── lib/                # API client, utilities
│   ├── types/              # TypeScript types
│   └── Dockerfile          # Frontend container (Phase IV)
├── backend/                # FastAPI application
│   ├── app/
│   │   ├── models.py       # SQLModel models
│   │   ├── schemas.py      # Pydantic schemas
│   │   ├── auth.py         # JWT verification
│   │   └── routes/         # API endpoints
│   ├── alembic/            # Database migrations
│   ├── .env                # SECRETS SOURCE OF TRUTH (Phase IV)
│   ├── .env.example        # Template (no actual values)
│   └── Dockerfile          # Backend container (Phase IV)
├── k8s/                    # Kubernetes manifests (Phase IV)
│   ├── namespace.yaml      # Namespace definition
│   ├── configmap.yaml      # Configuration
│   ├── secrets.yaml        # Sensitive data (GENERATED from .env)
│   ├── backend/            # Backend deployment
│   ├── frontend/           # Frontend deployment
│   ├── database/           # PostgreSQL StatefulSet
│   └── ingress.yaml        # External access
├── helm/                   # Helm charts (Phase IV)
│   └── todo-chatbot/       # Application chart
│       ├── Chart.yaml
│       ├── values.yaml
│       └── templates/
├── scripts/                # Secret extraction scripts (Phase IV)
│   └── extract-secrets.sh  # Automated .env parser
├── docker-compose.yml      # Dev environment
├── CLAUDE.md               # Development workflow
├── AI_INTERACTIONS.md      # AI agent interaction log (Phase IV)
├── SECRET_EXTRACTION.md    # Secret management guide (Phase IV)
└── README.md               # Project overview
```

## Security Standards

### Authentication Security

- **Secrets**: `BETTER_AUTH_SECRET` MUST be minimum 32 characters
- **Transport**: HTTPS only in production
- **Storage**: Tokens in httpOnly cookies preferred over localStorage
- **Expiry**: 7-day token expiry with automatic refresh
- **Rotation**: Refresh token rotation on every renewal

### API Security

- **CORS**: Whitelist frontend origin only (no wildcards)
- **Validation**: All inputs validated with Pydantic/Zod
- **SQL Injection**: Prevented by SQLModel parameterized queries
- **XSS**: Prevented by React's default escaping
- **CSRF**: Protected via Better Auth CSRF tokens
- **Rate Limiting**: Implement on authentication endpoints

### Data Security

- **User Isolation**: EVERY query MUST filter by `user_id` from JWT token
- **Authorization**: Verify token user_id matches URL user_id parameter
- **Secrets Management**: NO hardcoded secrets; use environment variables
- **Database**: SSL required for all Neon connections
- **Logging**: Never log passwords, tokens, or sensitive user data

### Container Security (Phase IV)

- **Base Images**: Official minimal images only (alpine, distroless)
- **Vulnerability Scanning**: All images MUST pass security scans
- **Secret Scanning**: All images MUST pass secret scanning (no .env files in images)
- **Non-root Execution**: Containers MUST run as non-root user
- **Secrets**: Kubernetes Secrets for sensitive data (never in images)
- **Network Policies**: Restrict pod-to-pod communication
- **Image Signing**: Verify image signatures before deployment

### Secret Security (Phase IV - Critical)

- **Source Control**: `backend/.env` MUST be in `.gitignore`
- **Git History**: Verify no secrets in Git history
- **Docker Images**: MUST NOT contain .env file or any secrets
- **Dockerignore**: `.env` MUST be in `.dockerignore`
- **Kubernetes Secrets**: Created programmatically from .env parsing
- **Environment Variables**: Never hardcode in manifests
- **Access Control**: Limit access to `backend/.env` file
- **Audit Trail**: Log all secret access and rotation events

## Development Workflow

### Feature Implementation Workflow

1. **Specify**: Create feature specification
   ```
   /sp.specify [feature description]
   ```

2. **Plan**: Generate implementation plan
   ```
   /sp.plan
   ```

3. **Tasks**: Break down into tasks
   ```
   /sp.tasks
   ```

4. **Implement Backend**: Use backend agent
   ```
   @fastapi-backend-dev implement [feature] backend
   ```

5. **Implement Frontend**: Use frontend agent
   ```
   @nextjs-frontend-dev implement [feature] frontend
   ```

6. **Verify Integration**: Test API integration
   ```
   @api-integration-specialist test [feature] integration
   ```

7. **Review Code**: Full-stack code review
   ```
   @code-reviewer review [feature]
   ```

8. **Update Documentation**: Update all docs
   ```
   @documentation-writer update docs for [feature]
   ```

### Kubernetes Deployment Workflow (Phase IV)

1. **Architecture Design**: Design deployment strategy
   ```
   @k8s-architect design deployment for [application]
   ```

2. **Secret Extraction**: Automated secret parsing
   ```
   # Script reads backend/.env and creates Kubernetes secrets
   scripts/extract-secrets.sh
   ```

3. **Containerization**: Create optimized Dockerfiles
   ```
   @docker-specialist create Dockerfiles for frontend and backend
   ```

4. **Generate Manifests**: Create Kubernetes manifests
   ```
   @helm-expert create Helm chart for todo-chatbot
   ```

5. **Deploy**: Execute deployment
   ```
   @deployment-manager deploy todo-chatbot to minikube
   ```

6. **Verify**: Validate deployment health
   ```
   @verification-lead verify todo-chatbot deployment
   ```

7. **Monitor**: Analyze cluster health
   ```
   @kagent-analyst analyze cluster health and optimize
   ```

### Secret Source of Truth (Phase IV)

**File**: `backend/.env`

**Required Variables**:
```bash
# Database Configuration
DATABASE_URL='postgresql://user:password@host:port/database?sslmode=require'

# Authentication
BETTER_AUTH_SECRET=<32+ character secret>
JWT_SECRET_KEY=<jwt secret key>
JWT_ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30

# CORS Configuration
CORS_ORIGINS=http://localhost:3000

# AI Service (one of these)
OPENAI_API_KEY=<openai api key>
GEMINI_API_KEY=<gemini api key>

# Application
DEBUG=True
```

**Template File**: `backend/.env.example`
```bash
# Database Configuration
DATABASE_URL='postgresql://user:password@host:port/database?sslmode=require'

# Authentication
BETTER_AUTH_SECRET=<generate-with: openssl rand -hex 32>
JWT_SECRET_KEY=<generate-with: openssl rand -hex 16>
JWT_ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30

# CORS Configuration
CORS_ORIGINS=http://localhost:3000

# AI Service
OPENAI_API_KEY=<your-openai-api-key>
# OR
GEMINI_API_KEY=<your-gemini-api-key>

# Application
DEBUG=True
```

### Secret Extraction Automation (Phase IV)

**Script**: `scripts/extract-secrets.sh`

**Purpose**: Parse `backend/.env` and create Kubernetes Secrets programmatically.

**Process**:
1. Read `backend/.env` file
2. Parse DATABASE_URL to extract credentials
3. Extract other secrets (AUTH keys, API keys)
4. Generate Kubernetes Secret YAML
5. Apply secrets to cluster
6. Verify secret creation

**Usage**:
```bash
# Extract secrets and create Kubernetes secrets
./scripts/extract-secrets.sh

# Verify secrets created
kubectl get secrets -n todo-chatbot
```

**Validation**:
- Verify all required secrets present in .env
- Validate DATABASE_URL format
- Confirm no secrets in Docker images
- Check .env not committed to Git

### Environment Setup

**Frontend** (`.env.local`):
```
NEXT_PUBLIC_API_URL=http://localhost:8000
BETTER_AUTH_SECRET=<32+ character secret>
BETTER_AUTH_URL=http://localhost:3000
```

**Backend** (`.env`):
```
DATABASE_URL=postgresql://user:password@host/db?sslmode=require
BETTER_AUTH_SECRET=<same as frontend>
CORS_ORIGINS=http://localhost:3000
GEMINI_API_KEY=<google gemini api key>
```

**CRITICAL**: `BETTER_AUTH_SECRET` MUST be identical in frontend and backend.

### Running the Application

**Full Stack (Docker Compose)**:
```bash
docker-compose up
```

**Frontend Only**:
```bash
cd frontend && npm run dev
```

**Backend Only**:
```bash
cd backend && uvicorn app.main:app --reload
```

**Kubernetes (Minikube - Phase IV)**:
```bash
# Start Minikube cluster
minikube start --cpus=4 --memory=8192

# Extract secrets from backend/.env
./scripts/extract-secrets.sh

# Deploy application
helm install todo-chatbot ./helm/todo-chatbot

# Access application
minikube service todo-frontend -n todo-chatbot
```

## Documentation Requirements

### Root Documentation

- **README.md**: Project overview, setup instructions, quick start
- **CLAUDE.md**: Development workflow, agent usage, code standards
- **docker-compose.yml**: Local development environment definition

### Frontend Documentation

- **frontend/README.md**: Frontend setup, structure, component patterns
- **frontend/CLAUDE.md**: Component architecture, API client usage, auth patterns
- **Component JSDoc**: All components MUST have JSDoc comments

### Backend Documentation

- **backend/README.md**: Backend setup, structure, API patterns
- **backend/CLAUDE.md**: Model design, authentication, endpoint patterns
- **Endpoint Docstrings**: All endpoints MUST have docstrings
- **OpenAPI**: Auto-generated via FastAPI at `/docs` and `/redoc`

### Spec-Kit Documentation

- **specs/overview.md**: Project summary, architecture overview
- **specs/features/\*.md**: Feature specifications (user stories, requirements)
- **specs/api/\*.md**: API endpoint specifications (contracts, examples)
- **specs/database/\*.md**: Database schema specifications (models, relationships)
- **specs/ui/\*.md**: UI component specifications (wireframes, behavior)

### Deployment Documentation (Phase IV)

- **k8s/README.md**: Kubernetes deployment guide, manifest structure
- **helm/README.md**: Helm chart usage, values customization
- **DEPLOYMENT.md**: Deployment playbooks, troubleshooting guides
- **AI_INTERACTIONS.md**: Record of AI agent prompts and iterations
- **SECRET_EXTRACTION.md**: Secret management guide, .env structure, rotation procedures
- **Dockerfile Comments**: Explain each stage and optimization

### Documentation Update Policy

After EVERY feature implementation:
1. Update relevant specs in `specs/` folder
2. Update README files if setup changes
3. Update CLAUDE.md if workflow changes
4. Add/update inline documentation (JSDoc, docstrings)
5. Verify OpenAPI docs reflect new endpoints
6. Document infrastructure changes in deployment docs (Phase IV)
7. Log AI interactions in AI_INTERACTIONS.md (Phase IV)
8. Update SECRET_EXTRACTION.md if new secrets added (Phase IV)

## Features to Implement

### Phase 1: Authentication
- User signup with email/password
- User signin with JWT token issuance
- Session management with Better Auth
- Protected route middleware
- Logout functionality

### Phase 2: Task Management
- Create task (POST)
- List tasks (GET)
- Get task detail (GET)
- Update task (PUT)
- Delete task (DELETE)
- Toggle task completion (PATCH)

### Phase 3: User Experience
- Responsive UI (mobile, tablet, desktop)
- Loading states for all async operations
- Error messages for validation failures
- Success feedback for completed actions
- Empty states for no tasks
- AI-powered task assistant with Google Gemini 2.0 Flash
- Conversational interface for task management
- Conversation history and context

### Phase 4: Local Kubernetes Deployment

**Infrastructure Setup**:
- Docker Desktop installation and Gordon enablement
- Minikube cluster setup with proper resource allocation
- kubectl and Helm installation
- AI DevOps tools installation (kubectl-ai, Kagent)

**Secret Management**:
- Create `scripts/extract-secrets.sh` for automated .env parsing
- Parse DATABASE_URL to extract individual credentials
- Generate Kubernetes Secrets programmatically
- Validate secret extraction process
- Document secret rotation procedures

**Containerization**:
- Multi-stage Dockerfile for FastAPI backend (NO .env file in image)
- Multi-stage Dockerfile for Next.js frontend
- PostgreSQL container configuration
- Image optimization and security scanning
- Secret scanning to verify no credentials in images
- .dockerignore files with .env excluded

**Kubernetes Resources**:
- Namespace and resource quotas
- ConfigMaps for application configuration
- Secrets for sensitive data (created from .env extraction)
- Backend Deployment with replicas and health checks
- Frontend Deployment with replicas and health checks
- Database StatefulSet with persistent volumes
- Services for internal communication
- Ingress for external access

**Helm Chart**:
- Chart.yaml with metadata and versioning
- values.yaml with configurable parameters
- Deployment templates for backend, frontend, database
- Service templates
- ConfigMap and Secret templates (secret values from extraction)
- Ingress template
- Helper functions (_helpers.tpl)
- NOTES.txt for post-installation guidance

**Deployment Operations**:
- Progressive deployment workflow (develop → test → deploy)
- Health check verification
- Rolling update strategy
- Rollback procedures
- Resource monitoring and optimization
- Log aggregation and troubleshooting

**Verification & Testing**:
- Pod health verification
- Service connectivity testing
- Database persistence validation
- End-to-end application testing
- Performance baseline establishment
- Resource utilization analysis
- Secret verification (no leakage)

All features MUST follow this constitution strictly.

## Governance

### Constitution Authority

This constitution supersedes all other development practices, guidelines, or conventions. When conflicts arise, constitution principles MUST take precedence.

### Amendment Process

1. **Proposal**: Document proposed change with rationale
2. **Impact Analysis**: Identify affected code, specs, and workflows
3. **Migration Plan**: Define steps to bring existing code into compliance
4. **Approval**: Requires explicit user confirmation
5. **Update**: Increment version, update `LAST_AMENDED_DATE`
6. **Propagation**: Update all dependent templates and documentation

### Versioning Policy

Constitution versions follow semantic versioning:
- **MAJOR**: Breaking changes (principle removal/redefinition requiring code changes)
- **MINOR**: New principles or sections added
- **PATCH**: Clarifications, wording improvements, non-breaking refinements

### Compliance Review

**Pre-Implementation**: Every `/sp.plan` MUST include "Constitution Check" section validating compliance.

**Post-Implementation**: Every feature MUST pass @code-reviewer validation against constitution before merge.

**Complexity Justification**: Any violation of constitution principles MUST be documented in plan.md "Complexity Tracking" section with justification and alternatives considered.

### Runtime Guidance

Agents and developers MUST reference `CLAUDE.md` for runtime development guidance. All agent configurations in `.claude/` MUST align with constitution principles.

**Version**: 2.0.0 | **Ratified**: 2025-12-30 | **Last Amended**: 2026-02-03
