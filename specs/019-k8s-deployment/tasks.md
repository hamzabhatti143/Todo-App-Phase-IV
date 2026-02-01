# Tasks: Local Kubernetes Deployment for Todo Chatbot

**Input**: Design documents from `/specs/019-k8s-deployment/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md

**Tests**: Tests are NOT explicitly requested in the specification. Focus on deployment validation through health probes, integration testing, and manual acceptance testing.

**Organization**: Tasks are grouped by user story (P1-P6) to enable independent implementation and validation of each deployment milestone.

## Format: `- [ ] [ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files/components, no dependencies)
- **[Story]**: Which user story this task belongs to (US1-US6)
- Include exact file paths in descriptions

## Path Conventions

- **Backend**: `backend/` directory (FastAPI application)
- **Frontend**: `frontend/` directory (Next.js application)
- **Kubernetes**: `specs/019-k8s-deployment/contracts/` (manifests already created)
- **Documentation**: `specs/019-k8s-deployment/` and repository root

---

## Phase 1: Setup (Project Preparation)

**Purpose**: Prepare development environment and validate prerequisites

- [ ] T001 Verify Minikube installation and version compatibility (v1.28+)
- [ ] T002 Verify kubectl installation and cluster access
- [ ] T003 [P] Verify Docker installation and Docker Desktop running
- [ ] T004 [P] Verify Helm 3.x installation
- [ ] T005 Install kubectl-ai for AI-assisted Kubernetes operations
- [ ] T006 Verify sufficient system resources (4 CPUs, 8GB RAM, 20GB disk available)

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story implementation

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T007 Create .dockerignore file in backend/ to exclude tests, __pycache__, .env files
- [X] T008 Create .dockerignore file in frontend/ to exclude node_modules, .next, .env.local files
- [X] T009 Implement health check endpoint GET /health in backend/app/routes/health.py (simple liveness check)
- [X] T010 Implement readiness check endpoint GET /health/ready in backend/app/routes/health.py (database + Gemini API validation)
- [X] T011 Register health routes in backend/app/main.py FastAPI application
- [X] T012 Update backend/.env.example with all required Kubernetes environment variables
- [X] T013 Update frontend/.env.example with Kubernetes-specific environment variables (NEXT_PUBLIC_API_URL, BETTER_AUTH_URL)

**Checkpoint**: Health endpoints implemented, environment templates ready - containerization can now begin

---

## Phase 3: User Story 1 - Container Images Built and Ready (Priority: P1) 🎯 MVP

**Goal**: All application components containerized with optimized, production-ready Docker images

**Independent Test**: Build all images, run with docker-compose, verify application works identically to non-containerized version. Security scans pass with no critical vulnerabilities.

### Backend Containerization

- [X] T014 [P] [US1] Create multi-stage Dockerfile in backend/ (Python 3.11-alpine builder → slim runtime)
- [X] T015 [US1] Add non-root user configuration (uid 1000) in backend/Dockerfile
- [X] T016 [US1] Configure EXPOSE 8000 and CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"] in backend/Dockerfile
- [ ] T017 [US1] Build backend Docker image: `docker build -t todo-backend:1.0.0 ./backend`
- [ ] T018 [US1] Verify backend image size is <250MB with `docker images todo-backend:1.0.0`

### Frontend Containerization

- [X] T019 [P] [US1] Create multi-stage Dockerfile in frontend/ (Node 20-alpine builder → Nginx 1.27-alpine runtime)
- [X] T020 [US1] Create nginx.conf in frontend/ for serving Next.js static export
- [X] T021 [US1] Configure Next.js static export in frontend/next.config.js (output: 'export')
- [ ] T022 [US1] Build frontend Docker image: `docker build -t todo-frontend:1.0.0 ./frontend`
- [ ] T023 [US1] Verify frontend image size is <200MB with `docker images todo-frontend:1.0.0`

### Integration Testing with Docker Compose

- [ ] T024 [US1] Update docker-compose.yml to use newly built images (todo-backend:1.0.0, todo-frontend:1.0.0)
- [ ] T025 [US1] Test full stack with docker-compose up and verify all services start successfully
- [ ] T026 [US1] Verify frontend accessible at http://localhost:3000 with docker-compose
- [ ] T027 [US1] Verify backend API accessible at http://localhost:8000/health with docker-compose
- [ ] T028 [US1] Test CRUD operations (create, read, update, delete todos) with docker-compose
- [ ] T029 [US1] Test chatbot functionality with docker-compose
- [ ] T030 [US1] Stop docker-compose and clean up containers

### Security Scanning

- [ ] T031 [P] [US1] Run Docker Scout scan on backend image: `docker scout cves todo-backend:1.0.0`
- [ ] T032 [P] [US1] Run Docker Scout scan on frontend image: `docker scout cves todo-frontend:1.0.0`
- [ ] T033 [US1] Verify zero critical or high-severity vulnerabilities in scan results
- [ ] T034 [US1] Document any medium/low vulnerabilities and mitigation plan in specs/019-k8s-deployment/SECURITY.md

**Checkpoint**: All container images built, tested with docker-compose, security scans passed - ready for Kubernetes deployment

---

## Phase 4: User Story 2 - Kubernetes Cluster Running Locally (Priority: P2)

**Goal**: Local Kubernetes cluster configured and ready for deployment

**Independent Test**: Start Minikube, enable addons, verify cluster health, confirm persistent storage available. No application deployment needed.

### Minikube Cluster Setup

- [ ] T035 [US2] Start Minikube with required resources: `minikube start --cpus=4 --memory=8192 --disk-size=20g`
- [ ] T036 [US2] Verify Minikube cluster is ready: `kubectl get nodes` shows Ready status
- [ ] T037 [US2] Enable ingress addon: `minikube addons enable ingress`
- [ ] T038 [US2] Enable metrics-server addon: `minikube addons enable metrics-server`
- [ ] T039 [US2] Verify ingress-nginx controller is running: `kubectl get pods -n ingress-nginx`
- [ ] T040 [US2] Verify metrics-server is running: `kubectl get deployment metrics-server -n kube-system`

### Storage Validation

- [ ] T041 [US2] Verify default StorageClass exists: `kubectl get storageclass` shows 'standard' as default
- [ ] T042 [US2] Create test PVC to validate storage provisioner: `kubectl apply -f test-pvc.yaml`
- [ ] T043 [US2] Verify test PVC is bound: `kubectl get pvc` shows Bound status
- [ ] T044 [US2] Delete test PVC: `kubectl delete pvc test-pvc`

### Resource Availability Check

- [ ] T045 [US2] Check available CPU and memory with `kubectl top nodes`
- [ ] T046 [US2] Verify cluster has >2 CPUs and >4Gi memory available for todo-chatbot namespace
- [ ] T047 [US2] Document cluster configuration in specs/019-k8s-deployment/CLUSTER_SETUP.md

**Checkpoint**: Minikube cluster running, addons enabled, storage validated - ready for application deployment

---

## Phase 5: User Story 3 - Helm Chart Generated and Valid (Priority: P3)

**Goal**: Validated Helm chart that packages all Kubernetes resources

**Independent Test**: Run `helm lint` and `helm template` to validate chart structure. Verify all resources generated correctly. No actual deployment needed.

### Helm Chart Structure Creation

- [X] T048 [US3] Create helm/ directory at repository root for Helm charts
- [X] T049 [US3] Create Chart.yaml in helm/todo-chatbot/ with chart metadata (name, version, appVersion)
- [X] T050 [US3] Create values.yaml in helm/todo-chatbot/ with default configuration
- [X] T051 [US3] Create values-dev.yaml in helm/todo-chatbot/ with development overrides

### Backend Helm Templates

- [X] T052 [P] [US3] Create helm/todo-chatbot/templates/backend/configmap.yaml template from specs/019-k8s-deployment/contracts/backend/configmap.yaml
- [X] T053 [P] [US3] Create helm/todo-chatbot/templates/backend/secret.yaml template from specs/019-k8s-deployment/contracts/backend/secret.yaml
- [X] T054 [P] [US3] Create helm/todo-chatbot/templates/backend/deployment.yaml template from specs/019-k8s-deployment/contracts/backend/deployment.yaml
- [X] T055 [P] [US3] Create helm/todo-chatbot/templates/backend/service.yaml template from specs/019-k8s-deployment/contracts/backend/service.yaml

### Frontend Helm Templates

- [X] T056 [P] [US3] Create helm/todo-chatbot/templates/frontend/configmap.yaml template from specs/019-k8s-deployment/contracts/frontend/configmap.yaml
- [X] T057 [P] [US3] Create helm/todo-chatbot/templates/frontend/deployment.yaml template from specs/019-k8s-deployment/contracts/frontend/deployment.yaml
- [X] T058 [P] [US3] Create helm/todo-chatbot/templates/frontend/service.yaml template from specs/019-k8s-deployment/contracts/frontend/service.yaml

### PostgreSQL Helm Templates

- [X] T059 [P] [US3] Create helm/todo-chatbot/templates/postgresql/secret.yaml template from specs/019-k8s-deployment/contracts/postgresql/secret.yaml
- [X] T060 [P] [US3] Create helm/todo-chatbot/templates/postgresql/statefulset.yaml template from specs/019-k8s-deployment/contracts/postgresql/statefulset.yaml
- [X] T061 [P] [US3] Create helm/todo-chatbot/templates/postgresql/service.yaml template from specs/019-k8s-deployment/contracts/postgresql/service.yaml
- [X] T062 [P] [US3] Create helm/todo-chatbot/templates/postgresql/service-headless.yaml template from specs/019-k8s-deployment/contracts/postgresql/service-headless.yaml

### Namespace and Ingress Helm Templates

- [X] T063 [P] [US3] Create helm/todo-chatbot/templates/namespace.yaml template from specs/019-k8s-deployment/contracts/namespace/namespace.yaml
- [X] T064 [P] [US3] Create helm/todo-chatbot/templates/resourcequota.yaml template from specs/019-k8s-deployment/contracts/namespace/resourcequota.yaml
- [X] T065 [P] [US3] Create helm/todo-chatbot/templates/ingress.yaml template from specs/019-k8s-deployment/contracts/ingress/ingress.yaml

### Helper Templates

- [X] T066 [US3] Create helm/todo-chatbot/templates/_helpers.tpl with common template functions (name, fullname, labels, selectorLabels)
- [X] T067 [US3] Update all templates to use helper functions for consistent naming and labeling

### Helm Chart Validation

- [ ] T068 [US3] Run helm lint: `helm lint helm/todo-chatbot/` and verify zero errors or warnings
- [ ] T069 [US3] Run helm template with default values: `helm template todo-chatbot helm/todo-chatbot/` and verify all manifests generated
- [ ] T070 [US3] Run helm template with dev values: `helm template todo-chatbot helm/todo-chatbot/ -f helm/todo-chatbot/values-dev.yaml`
- [ ] T071 [US3] Verify generated manifests match expected structure (Deployments, Services, ConfigMaps, Secrets, Ingress, StatefulSet)
- [ ] T072 [US3] Test values customization: modify values.yaml replica counts and verify helm template reflects changes
- [X] T073 [US3] Document Helm chart structure and usage in helm/todo-chatbot/README.md

**Checkpoint**: Helm chart validated, templates generating correct manifests - ready for deployment

---

## Phase 6: User Story 4 - Application Deployed on Kubernetes (Priority: P4)

**Goal**: Todo-chatbot application successfully deployed to Kubernetes with all components running

**Independent Test**: Install Helm chart to Minikube, verify all pods Running, service endpoints respond, application accessible via ingress. Full CRUD operations work.

### Pre-Deployment Preparation

- [ ] T074 [US4] Load backend image into Minikube: `minikube image load todo-backend:1.0.0`
- [ ] T075 [US4] Load frontend image into Minikube: `minikube image load todo-frontend:1.0.0`
- [ ] T076 [US4] Verify images loaded: `minikube image ls | grep todo`
- [ ] T077 [US4] Update backend secret with actual values (DATABASE_URL, JWT_SECRET_KEY, GEMINI_API_KEY, BETTER_AUTH_SECRET)
- [ ] T078 [US4] Update postgresql secret with strong password (replace CHANGE_ME_STRONG_PASSWORD)
- [ ] T079 [US4] Ensure DATABASE_URL in backend secret uses same password as postgresql secret

### Helm Chart Deployment

- [ ] T080 [US4] Install Helm chart: `helm install todo-chatbot helm/todo-chatbot/ -f helm/todo-chatbot/values-dev.yaml --namespace todo-chatbot --create-namespace`
- [ ] T081 [US4] Watch pod startup: `kubectl get pods -n todo-chatbot -w` (wait for all pods Running 1/1)
- [ ] T082 [US4] Verify all 5 pods running (2 backend, 2 frontend, 1 postgresql) within 5 minutes
- [ ] T083 [US4] Check pod logs for errors: `kubectl logs -n todo-chatbot -l app=backend --tail=50`
- [ ] T084 [US4] Check postgresql logs: `kubectl logs -n todo-chatbot postgresql-0 --tail=50`

### Service and Network Verification

- [ ] T085 [US4] Verify all services created: `kubectl get svc -n todo-chatbot`
- [ ] T086 [US4] Verify service endpoints populated: `kubectl get endpoints -n todo-chatbot`
- [ ] T087 [US4] Verify ingress created: `kubectl get ingress -n todo-chatbot`
- [ ] T088 [US4] Start Minikube tunnel in background: `minikube tunnel` (keep running)
- [ ] T089 [US4] Get Minikube IP: `minikube ip`
- [ ] T090 [US4] Add entry to /etc/hosts: `<minikube-ip> todo.local`

### Health Check Validation

- [ ] T091 [US4] Test backend health via port-forward: `kubectl port-forward -n todo-chatbot svc/backend-service 8000:8000` then `curl http://localhost:8000/health`
- [ ] T092 [US4] Test backend readiness: `curl http://localhost:8000/health/ready` (verify database and Gemini API healthy)
- [ ] T093 [US4] Verify all liveness probes healthy: `kubectl get pods -n todo-chatbot` shows 1/1 READY
- [ ] T094 [US4] Verify all readiness probes healthy: `kubectl describe pod -n todo-chatbot <backend-pod>` shows readiness probe success

### External Access Testing

- [ ] T095 [US4] Test frontend via Ingress: `curl http://todo.local` (should return HTML)
- [ ] T096 [US4] Test backend API via Ingress: `curl http://todo.local/api/health` (should return {"status":"healthy"})
- [ ] T097 [US4] Open browser to http://todo.local and verify login page loads
- [ ] T098 [US4] Register new user via UI and verify successful registration
- [ ] T099 [US4] Login with test user and verify dashboard access

### CRUD Operations Testing

- [ ] T100 [US4] Create a new todo via UI and verify it appears in list
- [ ] T101 [US4] Mark todo as complete and verify status updates
- [ ] T102 [US4] Edit todo title/description and verify changes saved
- [ ] T103 [US4] Delete todo and verify removal from list
- [ ] T104 [US4] Test chatbot: send message "Create a todo to buy groceries" and verify todo created

### Data Persistence Testing

- [ ] T105 [US4] Create test todo via UI
- [ ] T106 [US4] Delete postgresql pod: `kubectl delete pod -n todo-chatbot postgresql-0`
- [ ] T107 [US4] Wait for postgresql pod to recreate: `kubectl get pods -n todo-chatbot -w`
- [ ] T108 [US4] Verify test todo still exists in UI (data persisted via PVC)
- [ ] T109 [US4] Verify PVC still bound: `kubectl get pvc -n todo-chatbot`

**Checkpoint**: Application fully deployed, accessible via ingress, all features operational, data persists - ready for verification and monitoring

---

## Phase 7: User Story 5 - Deployment Verified and Monitored (Priority: P5)

**Goal**: Comprehensive verification that deployment is healthy and performing well

**Independent Test**: Run health checks, load testing, resource monitoring, persistence validation, scaling operations.

### Comprehensive Health Checks

- [ ] T110 [US5] Verify all liveness probes passing: `kubectl get pods -n todo-chatbot` (all 1/1 READY)
- [ ] T111 [US5] Verify all readiness probes passing: check pod descriptions for probe success events
- [ ] T112 [US5] Verify startup probes completed: no CrashLoopBackOff or probe failures in events
- [ ] T113 [US5] Check for pod restarts: `kubectl get pods -n todo-chatbot` (RESTARTS column should be 0)
- [ ] T114 [US5] Review cluster events for errors: `kubectl get events -n todo-chatbot --sort-by='.lastTimestamp'`

### Load Testing Preparation

- [ ] T115 [US5] Install k6 load testing tool: `brew install k6` or download binary
- [ ] T116 [US5] Create load test script in specs/019-k8s-deployment/tests/load-test.js (50 concurrent users, CRUD operations)
- [ ] T117 [US5] Configure load test to target http://todo.local/api endpoints

### Load Testing Execution

- [ ] T118 [US5] Run load test: `k6 run specs/019-k8s-deployment/tests/load-test.js`
- [ ] T119 [US5] Verify response times <500ms p95 under load
- [ ] T120 [US5] Verify zero errors during load test
- [ ] T121 [US5] Monitor resource usage during load test: `kubectl top pods -n todo-chatbot`
- [ ] T122 [US5] Verify backend CPU stays <70% and memory <80% under load

### Resource Monitoring

- [ ] T123 [US5] Check backend resource usage: `kubectl top pod -n todo-chatbot -l app=backend`
- [ ] T124 [US5] Check frontend resource usage: `kubectl top pod -n todo-chatbot -l app=frontend`
- [ ] T125 [US5] Check postgresql resource usage: `kubectl top pod -n todo-chatbot postgresql-0`
- [ ] T126 [US5] Verify all pods within resource limits (no OOMKilled events)
- [ ] T127 [US5] Check node resource availability: `kubectl top nodes`

### Scaling Operations

- [ ] T128 [US5] Scale backend from 2 to 4 replicas: `kubectl scale deployment/backend --replicas=4 -n todo-chatbot`
- [ ] T129 [US5] Wait for new backend pods to reach Running status (within 1 minute)
- [ ] T130 [US5] Verify traffic distributed across all 4 backend replicas: check service endpoints
- [ ] T131 [US5] Test application still accessible with scaled backend
- [ ] T132 [US5] Scale backend back to 2 replicas: `kubectl scale deployment/backend --replicas=2 -n todo-chatbot`

### kubectl-ai Validation (Optional - if tool installed)

- [ ] T133 [P] [US5] Use kubectl-ai to diagnose cluster health: `kubectl ai "Check health of todo-chatbot deployment"`
- [ ] T134 [P] [US5] Use kubectl-ai for resource analysis: `kubectl ai "Show resource usage for todo-chatbot namespace"`
- [ ] T135 [P] [US5] Document kubectl-ai commands used in specs/019-k8s-deployment/AI_DEVOPS_LOG.md

### Performance Baseline Documentation

- [ ] T136 [US5] Record backend startup time from logs (should be <30s)
- [ ] T137 [US5] Record frontend startup time from logs (should be <10s)
- [ ] T138 [US5] Record postgresql startup time from logs (should be <45s)
- [ ] T139 [US5] Document performance metrics in specs/019-k8s-deployment/PERFORMANCE_BASELINE.md
- [ ] T140 [US5] Create monitoring dashboard URL or screenshot for future reference

**Checkpoint**: Deployment verified healthy, performance meets targets, scaling validated - ready for documentation

---

## Phase 8: User Story 6 - Deployment Documented and Reproducible (Priority: P6)

**Goal**: Complete documentation for reproduction and troubleshooting

**Independent Test**: New team member follows documentation to deploy from scratch without assistance in <30 minutes.

### Main Documentation Updates

- [ ] T141 [US6] Update README.md with Kubernetes deployment section (overview, prerequisites, quick start)
- [ ] T142 [US6] Add Kubernetes deployment commands to README.md (minikube start, helm install, minikube tunnel)
- [ ] T143 [US6] Document environment variable requirements in README.md
- [ ] T144 [US6] Add link to quickstart.md in README.md for detailed deployment guide

### AI DevOps Documentation

- [ ] T145 [P] [US6] Document all Gordon Docker operations in specs/019-k8s-deployment/AI_DEVOPS_LOG.md (Dockerfile generation, image optimization)
- [ ] T146 [P] [US6] Document all kubectl-ai commands in specs/019-k8s-deployment/AI_DEVOPS_LOG.md (cluster diagnostics, resource queries)
- [ ] T147 [P] [US6] Document Kagent analysis (if used) in specs/019-k8s-deployment/AI_DEVOPS_LOG.md (cluster health, optimization recommendations)
- [ ] T148 [US6] Create summary of AI tool benefits and usage patterns in AI_DEVOPS_LOG.md

### Operational Runbooks

- [ ] T149 [US6] Create runbook for deployment: helm install command with all required parameters
- [ ] T150 [US6] Create runbook for upgrade: helm upgrade with safe rollback procedure
- [ ] T151 [US6] Create runbook for rollback: helm rollback with verification steps
- [ ] T152 [US6] Create runbook for scaling: kubectl scale commands for backend and frontend
- [ ] T153 [US6] Document common operations in specs/019-k8s-deployment/RUNBOOK.md

### Troubleshooting Guide

- [ ] T154 [US6] Document pod CrashLoopBackOff diagnosis in specs/019-k8s-deployment/TROUBLESHOOTING.md
- [ ] T155 [US6] Document health probe failures diagnosis and resolution
- [ ] T156 [US6] Document Ingress not working issues (minikube tunnel, /etc/hosts)
- [ ] T157 [US6] Document database connection issues (secret configuration, service endpoints)
- [ ] T158 [US6] Document PVC stuck in Pending issues (StorageClass, provisioner logs)
- [ ] T159 [US6] Add kubectl commands for each troubleshooting scenario

### Helm Values Documentation

- [ ] T160 [US6] Document all values.yaml parameters with descriptions and defaults
- [ ] T161 [US6] Create examples for common customizations (replica counts, resource limits, image tags)
- [ ] T162 [US6] Document environment-specific value files (values-dev.yaml, values-staging.yaml)
- [ ] T163 [US6] Add inline comments to helm/todo-chatbot/values.yaml explaining each section

### Validation Testing

- [ ] T164 [US6] Ask team member to follow quickstart.md from scratch on clean machine
- [ ] T165 [US6] Measure deployment time (should be <30 minutes from minikube start to application accessible)
- [ ] T166 [US6] Collect feedback on documentation clarity and completeness
- [ ] T167 [US6] Update documentation based on feedback
- [ ] T168 [US6] Create video walkthrough of deployment process (optional)

**Checkpoint**: Documentation complete, deployment reproducible, team can independently deploy and troubleshoot

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: Final improvements and cleanup

### Code Cleanup

- [ ] T169 [P] Remove any placeholder comments or TODOs from Dockerfiles
- [ ] T170 [P] Remove any placeholder values from Helm templates (ensure all use values.yaml)
- [ ] T171 Verify all secrets use strong passwords and no placeholders committed
- [ ] T172 Add .gitignore entries for local K8s secrets and test artifacts

### Security Hardening

- [ ] T173 [P] Verify all container images run as non-root users
- [ ] T174 [P] Verify all Secrets use stringData (not data) for clarity in templates
- [ ] T175 Enable read-only root filesystem in backend and frontend deployments (future enhancement)
- [ ] T176 Document security best practices in specs/019-k8s-deployment/SECURITY.md

### Documentation Final Review

- [ ] T177 [P] Review all documentation for accuracy and completeness
- [ ] T178 [P] Check all file paths in tasks.md are correct
- [ ] T179 Verify quickstart.md tested end-to-end
- [ ] T180 Verify TROUBLESHOOTING.md covers common issues
- [ ] T181 Verify RUNBOOK.md has clear operational procedures

### Validation Against Success Criteria

- [ ] T182 Verify SC-001: Images build in <5 min total
- [ ] T183 Verify SC-002: Zero critical/high vulnerabilities
- [ ] T184 Verify SC-003: Minikube ready in <3 min
- [ ] T185 Verify SC-004: Helm chart passes lint (zero errors)
- [ ] T186 Verify SC-005: Deployment in <5 min
- [ ] T187 Verify SC-006: Probes healthy within 2 min
- [ ] T188 Verify SC-007: Frontend loads in <2s
- [ ] T189 Verify SC-008: CRUD operations <500ms
- [ ] T190 Verify SC-009: Chatbot responds <3s
- [ ] T191 Verify SC-010: Data persists across restarts
- [ ] T192 Verify SC-011: 50 concurrent users handled
- [ ] T193 Verify SC-012: Scaling <1 min
- [ ] T194 Verify SC-013: Resource usage <70% CPU, <80% memory
- [ ] T195 Verify SC-014: Zero-downtime rolling updates
- [ ] T196 Verify SC-015: New team member deploys in <30 min

### Final Cleanup

- [ ] T197 Remove any test PVCs or resources from cluster
- [ ] T198 Clean up local Docker images if needed to free space
- [ ] T199 Create final deployment summary in specs/019-k8s-deployment/DEPLOYMENT_SUMMARY.md
- [ ] T200 Run quickstart.md end-to-end one final time to validate

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **US1 (Phase 3)**: Depends on Foundational - Container images must be built before cluster setup
- **US2 (Phase 4)**: Can start after Foundational, independent of US1 (but practical to do US1 first for testing)
- **US3 (Phase 5)**: Depends on US1 (needs images for Helm values) and US2 (needs cluster for testing)
- **US4 (Phase 6)**: Depends on US1 (images), US2 (cluster), US3 (Helm chart)
- **US5 (Phase 7)**: Depends on US4 (deployment must be complete)
- **US6 (Phase 8)**: Depends on US4 (deployment working) and US5 (verification complete)
- **Polish (Phase 9)**: Depends on all user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Independent after Foundational - Build and test container images
- **User Story 2 (P2)**: Independent after Foundational - Setup Kubernetes cluster
- **User Story 3 (P3)**: Depends on US1 (images) - Create and validate Helm chart
- **User Story 4 (P4)**: Depends on US1, US2, US3 - Deploy application to cluster
- **User Story 5 (P5)**: Depends on US4 - Verify and monitor deployment
- **User Story 6 (P6)**: Depends on US4, US5 - Document deployment process

### Within Each User Story

**User Story 1 (Containerization)**:
- Dockerfiles can be created in parallel for backend and frontend
- Images must be built before docker-compose testing
- Security scanning can run in parallel after images built

**User Story 2 (Cluster Setup)**:
- Minikube start must complete before addon installation
- Addons can be enabled in parallel
- Storage validation after cluster ready

**User Story 3 (Helm Chart)**:
- All template files can be created in parallel from contracts
- Helper templates before template updates
- Validation after all templates created

**User Story 4 (Deployment)**:
- Images must be loaded before Helm install
- Secrets must be updated before Helm install
- Services/networking validation after deployment
- CRUD testing after external access configured

**User Story 5 (Verification)**:
- Health checks before load testing
- Scaling tests after health validation
- Documentation after all tests pass

**User Story 6 (Documentation)**:
- Runbooks can be written in parallel
- Troubleshooting guide can be written in parallel
- Validation testing after documentation complete

### Parallel Opportunities

**Phase 1 (Setup)**: Tasks T003-T005 can run in parallel
**Phase 2 (Foundational)**: Tasks T007-T008 in parallel, T012-T013 in parallel
**Phase 3 US1**:
- T014-T015 in parallel (backend Dockerfile tasks)
- T019-T021 in parallel (frontend Dockerfile tasks)
- T031-T032 in parallel (security scans)
**Phase 5 US3**:
- All template creation tasks (T052-T065) can run in parallel
**Phase 7 US5**:
- kubectl-ai tasks (T133-T135) can run in parallel
**Phase 8 US6**:
- AI DevOps documentation (T145-T147) in parallel
- Runbook tasks (T149-T153) in parallel
**Phase 9 (Polish)**:
- Code cleanup tasks (T169-T170) in parallel
- Security hardening (T173-T174) in parallel
- Documentation review (T177-T178) in parallel

---

## Parallel Example: User Story 1 (Containerization)

```bash
# Create Dockerfiles in parallel:
Task T014: "Create multi-stage Dockerfile in backend/"
Task T019: "Create multi-stage Dockerfile in frontend/"

# Build images sequentially (after Dockerfiles complete):
Task T017: "Build backend Docker image"
Task T022: "Build frontend Docker image"

# Run security scans in parallel (after images built):
Task T031: "Run Docker Scout scan on backend image"
Task T032: "Run Docker Scout scan on frontend image"
```

---

## Parallel Example: User Story 3 (Helm Chart)

```bash
# Create all Helm templates in parallel:
Task T052: "Create backend/configmap.yaml template"
Task T053: "Create backend/secret.yaml template"
Task T054: "Create backend/deployment.yaml template"
Task T055: "Create backend/service.yaml template"
Task T056: "Create frontend/configmap.yaml template"
Task T057: "Create frontend/deployment.yaml template"
Task T058: "Create frontend/service.yaml template"
Task T059: "Create postgresql/secret.yaml template"
Task T060: "Create postgresql/statefulset.yaml template"
Task T061: "Create postgresql/service.yaml template"
Task T062: "Create postgresql/service-headless.yaml template"
Task T063: "Create namespace.yaml template"
Task T064: "Create resourcequota.yaml template"
Task T065: "Create ingress.yaml template"
```

---

## Implementation Strategy

### MVP First (User Stories 1-4 Only)

1. **Complete Phase 1**: Setup (T001-T006) - Verify prerequisites
2. **Complete Phase 2**: Foundational (T007-T013) - Health endpoints and env templates
3. **Complete Phase 3**: User Story 1 (T014-T034) - Build and test container images
4. **Complete Phase 4**: User Story 2 (T035-T047) - Setup Kubernetes cluster
5. **Complete Phase 5**: User Story 3 (T048-T073) - Create and validate Helm chart
6. **Complete Phase 6**: User Story 4 (T074-T109) - Deploy application to Kubernetes
7. **STOP and VALIDATE**: Application running on Kubernetes, accessible via ingress
8. **Deploy/Demo**: Show working Kubernetes deployment

This gives you a **production-ready Kubernetes deployment** as the MVP.

### Incremental Delivery

1. **Foundation** (Setup + Foundational) → Prerequisites ready
2. **MVP** (US1-US4) → Application deployed to Kubernetes → Demo! 🎯
3. **Verification** (US5) → Performance validated, scaling tested → Production-ready
4. **Documentation** (US6) → Team can reproduce deployment → Knowledge shared
5. **Polish** (Phase 9) → Security hardened, success criteria verified → Complete

### Sequential Strategy (Recommended)

With single developer or small team:

1. Complete Setup + Foundational together
2. Complete US1: Containerization → Test with docker-compose
3. Complete US2: Cluster Setup → Verify cluster ready
4. Complete US3: Helm Chart → Validate chart structure
5. Complete US4: Deployment → Application running on Kubernetes (MVP!)
6. Complete US5: Verification → Performance and scaling validated
7. Complete US6: Documentation → Reproducible deployment
8. Complete Polish: Final cleanup and validation

Each story adds value and can be demoed independently.

---

## Notes

- **[P] tasks**: Different files or components, no dependencies, safe to parallelize
- **[Story] label**: Maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Commit after each task or logical group of tasks
- Stop at any checkpoint to validate story independently
- **Tests not included**: Focus is on deployment validation through health probes, integration testing, and manual acceptance
- **Helm charts optional**: Can deploy using raw manifests from contracts/ directory if Helm not needed
- **AI DevOps tools optional**: kubectl-ai, Kagent, Gordon enhance experience but not required
- Estimated total: ~200 tasks across 9 phases for comprehensive Kubernetes deployment

---

## Success Metrics

**Total Tasks**: 200 tasks
**MVP Tasks** (US1-US4): 109 tasks (~55% of total)
**User Story Breakdown**:
- Setup: 6 tasks
- Foundational: 7 tasks
- US1 (Containerization): 21 tasks
- US2 (Cluster Setup): 13 tasks
- US3 (Helm Chart): 26 tasks
- US4 (Deployment): 36 tasks
- US5 (Verification): 31 tasks
- US6 (Documentation): 28 tasks
- Polish: 32 tasks

**Parallel Opportunities**: ~40 tasks can run in parallel within their phases
**Independent Stories**: US1 and US2 can start in parallel after Foundational
**Estimated Time**:
- MVP (US1-US4): 10-15 hours
- Full deployment (all stories): 20-30 hours
- With parallelization: 15-20 hours

**Format Validation**: ✅ All tasks follow checklist format with IDs, [P] markers, [Story] labels, and file paths
