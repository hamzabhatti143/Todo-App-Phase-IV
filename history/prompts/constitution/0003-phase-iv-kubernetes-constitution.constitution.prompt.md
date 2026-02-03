---
id: 0003
title: Phase IV Kubernetes Constitution
stage: constitution
date: 2026-02-03
surface: claude-code
model: claude-sonnet-4-5
feature: none
branch: main
user: system
command: /sp.constitution
labels: [phase-iv, kubernetes, secret-management, ai-devops]
links:
  spec: none
  ticket: none
  adr: none
  pr: none
files:
  - path: .specify/memory/constitution.md
    status: updated
    lines_changed: 807
tests:
  - none
---

## Prompt

Create project constitution for Phase IV: Local Kubernetes Deployment of Todo Chatbot with following principles:

CORE PRINCIPLES:
1. Cloud-Native First: All solutions must follow cloud-native best practices
2. Infrastructure as Code: Everything must be declarative and version-controlled
3. AI-Assisted DevOps: Leverage Gordon, kubectl-ai, and Kagent for intelligent operations
4. Spec-Driven Infrastructure: Use blueprints and specifications for all deployments
5. Zero Manual Coding: All implementation through Claude Code and AI agents
6. Secret Management: All secrets MUST be read from backend/.env file - NO hardcoded credentials

TECHNOLOGY CONSTRAINTS:
- Containerization: Docker Desktop + Gordon (Docker AI Agent) if available
- Orchestration: Kubernetes (Minikube)
- Package Management: Helm Charts
- AI DevOps Tools: kubectl-ai, Kagent (if available)
- Base Application: Phase III Todo Chatbot (FastAPI backend + React frontend + PostgreSQL)
- Secret Source: backend/.env file (single source of truth)

DEVELOPMENT GOVERNANCE:
- All Docker operations through Gordon AI when possible, otherwise standard Docker
- All Kubernetes operations through kubectl-ai and Kagent when available
- Helm charts must be generated via AI tools
- Local-first development on Minikube
- Progressive deployment: develop → test → deploy
- Comprehensive verification at each stage
- Secrets MUST be extracted from backend/.env file programmatically
- NO manual secret entry - automated extraction only

QUALITY STANDARDS:
- Container images must be optimized and secure
- Helm charts must follow best practices
- Kubernetes resources must have proper resource limits
- All deployments must be reproducible
- Health checks and readiness probes required
- Logging and monitoring capabilities
- Secrets properly encrypted in Kubernetes
- Environment variables sourced from .env file

DOCUMENTATION REQUIREMENTS:
- Document all AI agent interactions
- Record all prompts and iterations
- Maintain deployment playbooks
- Keep troubleshooting guides updated
- Document .env file structure and required variables
- Create secret rotation procedures

SECRET MANAGEMENT RULES:
1. Read DATABASE_URL from backend/.env
2. Parse database credentials (user, password, host, port, database) from DATABASE_URL
3. Read OPENAI_API_KEY or GEMINI_API_KEY from backend/.env
4. Create Kubernetes secrets programmatically from parsed .env values
5. NEVER hardcode secrets in any file
6. NEVER commit secrets to version control
7. Use .env.example as template (without actual values)

## Response snapshot

Constitution version 2.0.0 created successfully with the following changes:

**Version Bump Rationale**: MAJOR bump (1.1.0 → 2.0.0)
- Breaking changes introduced: Secret management workflow fundamentally changes
- Manual secret entry now prohibited (breaking change)
- All deployments must use automated extraction from backend/.env
- New mandatory documentation requirements

**Key Additions**:

1. **Principle XVI: Secret Management (NEW - NON-NEGOTIABLE)**
   - Single source of truth: backend/.env file
   - Automated extraction rules (7 rules)
   - Secret rotation procedures
   - Verification requirements
   - Programmatic Kubernetes secret creation

2. **Enhanced Existing Principles**:
   - XIII. AI-Assisted DevOps: Added secret management automation requirement
   - XIV. Kubernetes Deployment Standards: Added ConfigMap/Secret management details
   - XV. Container Security & Optimization: Added secret scanning requirements

3. **New Workflow Sections**:
   - Secret Source of Truth (backend/.env structure)
   - Secret Extraction Automation (scripts/extract-secrets.sh)
   - Kubernetes Deployment Workflow with secret extraction step

4. **New Documentation Requirements**:
   - AI_INTERACTIONS.md (record all AI agent prompts)
   - SECRET_EXTRACTION.md (secret management guide)
   - .env.example template (no actual values)

5. **Phase 4 Implementation Details**:
   - Secret extraction script creation
   - DATABASE_URL parsing for credentials
   - Automated Kubernetes secret generation
   - Secret scanning in Docker images
   - .dockerignore with .env excluded

**Security Enhancements**:
- NO hardcoded secrets in any file
- NO manual secret entry allowed
- NO .env file in Docker images
- Secrets extracted programmatically only
- Single source of truth prevents drift

**Files Updated**:
- `.specify/memory/constitution.md` (807 lines, complete rewrite)

**Template Alignment**:
- ✅ plan-template.md: Constitution Check now includes secret management validation
- ✅ spec-template.md: Requirements structure supports infrastructure security
- ✅ tasks-template.md: Task categorization includes secret extraction tasks

## Outcome

- ✅ Impact: Major constitutional update establishing Phase IV Kubernetes deployment principles with strict secret management rules
- 🧪 Tests: No tests required (documentation only)
- 📁 Files: 1 file updated (.specify/memory/constitution.md - 807 lines)
- 🔁 Next prompts: Begin Phase IV implementation with /sp.specify for "Local Kubernetes Deployment with Secret Management"
- 🧠 Reflection: Constitution now enforces automated secret extraction, preventing credential leakage and ensuring reproducible deployments

## Evaluation notes (flywheel)

- Failure modes observed: None - constitution creation successful
- Graders run and results (PASS/FAIL): N/A (constitution establishment)
- Prompt variant (if applicable): Standard constitution creation workflow
- Next experiment (smallest change to try): Test secret extraction workflow with real backend/.env file
