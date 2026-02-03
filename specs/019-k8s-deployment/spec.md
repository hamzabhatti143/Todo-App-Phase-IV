# Feature Specification: Local Kubernetes Deployment for Todo Chatbot

**Feature Branch**: `019-k8s-deployment`
**Created**: 2026-01-31
**Updated**: 2026-02-03
**Status**: Draft
**Input**: User description: "Build Phase IV: Local Kubernetes Deployment for Todo Chatbot application with automated secret management from backend/.env file"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Secrets Extracted and Configured Automatically (Priority: P1)

As a DevOps engineer, I need all secrets automatically extracted from the backend/.env file and configured as Kubernetes Secrets so that the deployment is secure, reproducible, and never requires manual secret entry.

**Why this priority**: Secret management is the foundation of secure deployments. This MUST be automated first to prevent credential leakage, ensure reproducibility, and comply with the constitution's non-negotiable secret management rules. Without this, all subsequent deployments would be insecure.

**Independent Test**: Can be fully tested by running the secret extraction script against backend/.env, verifying all secrets are parsed correctly (DATABASE_URL components, AI API key, auth secrets), confirming Kubernetes Secrets are created programmatically, and validating no secrets appear in any manifests or Docker images.

**Acceptance Scenarios**:

1. **Given** the backend/.env file with DATABASE_URL, **When** running the automated extraction script, **Then** database user, password, host, port, and database name are correctly parsed from the connection string
2. **Given** the backend/.env file with OPENAI_API_KEY or GEMINI_API_KEY, **When** running the extraction script, **Then** the correct AI provider is identified and the API key is extracted
3. **Given** extracted secrets, **When** the script creates Kubernetes Secrets, **Then** postgres-secret contains all database credentials and ai-secret contains the API key without any manual input required
4. **Given** the secret extraction process, **When** scanning Docker images and Kubernetes manifests, **Then** no secrets or .env files are found embedded in any artifacts
5. **Given** the deployed application using extracted secrets, **When** verifying database connectivity and AI API calls, **Then** all services authenticate successfully using the programmatically configured secrets

---

### User Story 2 - Container Images Built in Minikube (Priority: P2)

As a DevOps engineer, I need all application components containerized and built directly in Minikube's Docker daemon so that images are immediately available for deployment without registry pushing and memory constraints are respected.

**Why this priority**: Building in Minikube eliminates the need for a registry, reduces memory usage, and ensures images are tagged correctly (1.0.0 not v1.0). This is critical for low-memory systems and local development workflow.

**Independent Test**: Can be fully tested by setting Minikube Docker environment with `eval $(minikube docker-env)`, building all images with correct tags (todo-backend:1.0.0, todo-frontend:1.0.0), verifying imagePullPolicy=Never in manifests, and confirming images exist only in Minikube's daemon.

**Acceptance Scenarios**:

1. **Given** Minikube running, **When** executing `eval $(minikube docker-env)`, **Then** Docker CLI points to Minikube's Docker daemon
2. **Given** FastAPI backend source code, **When** building with multi-stage Dockerfile in Minikube, **Then** todo-backend:1.0.0 image is created under 200MB with no .env file included
3. **Given** React frontend source code, **When** building with multi-stage Dockerfile in Minikube, **Then** todo-frontend:1.0.0 image is created under 100MB serving optimized static files
4. **Given** images built in Minikube, **When** checking Helm values, **Then** imagePullPolicy is set to Never for all deployments
5. **Given** built container images, **When** running security vulnerability scans, **Then** no critical or high-severity vulnerabilities are detected and no secrets are found

---

### User Story 3 - Kubernetes Cluster Configured for Low Memory (Priority: P3)

As a DevOps engineer, I need a local Kubernetes cluster configured with minimal resource requirements so that the deployment works on development machines with limited RAM (2GB-4GB).

**Why this priority**: Many development machines have memory constraints. The cluster must be configured to run with minimal resources (--cpus=2 --memory=2048) while still providing necessary functionality.

**Independent Test**: Can be fully tested by starting Minikube with --cpus=2 --memory=2048 --force flags, enabling ingress addon, verifying cluster health, and confirming persistent storage is available without exceeding resource limits.

**Acceptance Scenarios**:

1. **Given** Minikube installed, **When** starting with `minikube start --cpus=2 --memory=2048 --force`, **Then** the cluster starts successfully even on low-memory systems
2. **Given** a running Minikube cluster, **When** enabling ingress addon, **Then** the addon runs successfully within memory constraints
3. **Given** the cluster is running, **When** checking resource availability, **Then** sufficient resources exist for 1 backend replica, 1 frontend replica, and external database connection
4. **Given** the cluster configuration, **When** deploying the application, **Then** all pods start successfully without OOMKilled errors

---

### User Story 4 - Helm Chart Generated with External Database (Priority: P4)

As a DevOps engineer, I need a validated Helm chart that uses the external Neon PostgreSQL database so that I can deploy the application without running a database pod in the resource-constrained Minikube cluster.

**Why this priority**: Using the external database reduces memory usage and leverages the existing production database. The Helm chart must be configured with postgres.enabled=false and use the DATABASE_URL from secrets.

**Independent Test**: Can be fully tested by running `helm lint` and `helm template` to validate the chart structure, verifying postgres StatefulSet is not generated when postgres.enabled=false, and ensuring ConfigMaps reference the external database URL from secrets.

**Acceptance Scenarios**:

1. **Given** application requirements, **When** generating Helm chart templates for backend and frontend, **Then** all templates are created with proper structure and postgres.enabled=false by default
2. **Given** the generated Helm chart, **When** running helm lint, **Then** no errors or warnings are reported
3. **Given** the Helm chart with postgres.enabled=false, **When** running helm template, **Then** no database StatefulSet or PVC is generated
4. **Given** backend deployment manifest, **When** checking environment variables, **Then** DATABASE_URL is sourced from the postgres-secret created from .env extraction

---

### User Story 5 - Application Deployed on Kubernetes (Priority: P5)

As a DevOps engineer, I need the todo-chatbot application successfully deployed to Kubernetes with all components running so that users can access the application through the Kubernetes cluster.

**Why this priority**: This is the integration of all previous stories - deploying the actual application using the charts on the cluster with extracted secrets and external database. This validates the entire deployment pipeline end-to-end.

**Independent Test**: Can be fully tested by installing the Helm chart to Minikube, verifying all pods reach Running status, checking service endpoints respond, and confirming the application is accessible with full CRUD and chatbot functionality.

**Acceptance Scenarios**:

1. **Given** a running Minikube cluster and validated Helm chart, **When** installing the chart with `helm install todo-chatbot ./helm/todo-chatbot`, **Then** all pods (1 frontend, 1 backend) reach Running status within 2 minutes
2. **Given** the deployed application, **When** accessing the frontend through Minikube service URL, **Then** the login page loads successfully
3. **Given** a logged-in user, **When** creating, reading, updating, and deleting todos, **Then** all CRUD operations complete successfully with data persisting in the external Neon database
4. **Given** the deployed application, **When** testing the chatbot feature, **Then** the AI assistant responds to queries using the API key from extracted secrets
5. **Given** all services running, **When** checking pod logs, **Then** no error messages appear and all health checks pass

---

### User Story 6 - Automated Deployment Script Created (Priority: P6)

As a DevOps engineer, I need a single automated deployment script that orchestrates the entire deployment process so that I can deploy with one command and avoid manual steps.

**Why this priority**: Automation ensures reproducibility and reduces human error. The script should handle secret extraction, image building in Minikube, Helm installation, and verification.

**Independent Test**: Can be fully tested by running the deployment script on a fresh Minikube installation and verifying it completes successfully with the application accessible and all health checks passing.

**Acceptance Scenarios**:

1. **Given** a fresh Minikube cluster, **When** running the automated deployment script, **Then** the script extracts secrets, builds images, deploys via Helm, and provides access URLs without manual intervention
2. **Given** the deployment script running, **When** it reaches the verification phase, **Then** health checks confirm all services are healthy and the application is accessible
3. **Given** the completed deployment, **When** reviewing script output, **Then** all steps (secret extraction, image build, Helm install, verification) are clearly logged with success/failure status
4. **Given** deployment documentation, **When** another team member runs the script, **Then** they can deploy from scratch in under 15 minutes

---

### User Story 7 - Deployment Verified and Documented (Priority: P7)

As a DevOps engineer or team member, I need comprehensive verification that the deployment is healthy and complete documentation so that anyone can reproduce the deployment or troubleshoot issues.

**Why this priority**: Verification ensures the deployment meets quality standards. Documentation enables knowledge transfer and reproducibility. This is essential for long-term maintainability.

**Independent Test**: Can be fully tested by running health check scripts, verifying resource usage stays within limits, testing database connectivity to external Neon DB, and validating that documentation allows deployment from scratch.

**Acceptance Scenarios**:

1. **Given** the deployed application, **When** running end-to-end health checks on all services, **Then** all liveness and readiness probes report healthy
2. **Given** the application under load, **When** simulating 20 concurrent users performing CRUD operations, **Then** response times remain under 1000ms and no errors occur
3. **Given** the external database connection, **When** creating and deleting todos, **Then** data persists correctly in the Neon PostgreSQL database
4. **Given** the deployment documentation, **When** a new team member follows the setup instructions, **Then** they can deploy the application to Minikube from scratch in under 30 minutes
5. **Given** the troubleshooting guide, **When** encountering a failed pod, **Then** the guide provides clear steps to diagnose and resolve the issue

---

### Edge Cases

- What happens when backend/.env file is missing or malformed during secret extraction?
- How does the system handle DATABASE_URL with unexpected format or missing components?
- What happens if OPENAI_API_KEY and GEMINI_API_KEY are both missing from .env?
- How does the deployment recover when Minikube is started without --force flag and runs as root?
- What happens when Docker daemon is not set to Minikube and images are built in local Docker instead?
- How does the system handle image pull errors when imagePullPolicy=Never but image doesn't exist in Minikube?
- What happens if the external Neon database is unreachable during deployment?
- How does the deployment handle version tag mismatches (v1.0.0 vs 1.0.0)?
- What happens when Minikube runs out of disk space during image building?
- How does the system recover if secret extraction succeeds but Kubernetes secret creation fails?

## Requirements *(mandatory)*

### Functional Requirements

**Secret Management (NON-NEGOTIABLE)**:

- **FR-001**: System MUST programmatically read and parse the backend/.env file without manual intervention
- **FR-002**: System MUST extract database user, password, host, port, and database name from DATABASE_URL connection string
- **FR-003**: System MUST identify which AI provider is configured (OpenAI or Gemini) and extract the corresponding API key
- **FR-004**: System MUST validate that all required secrets are present in backend/.env before proceeding with deployment
- **FR-005**: System MUST create Kubernetes Secret "postgres-secret" with parsed database credentials (postgres-user, postgres-password, postgres-host, postgres-port, postgres-db, connection-string)
- **FR-006**: System MUST create Kubernetes Secret "ai-secret" with the AI provider API key (api-key field)
- **FR-007**: System MUST create Kubernetes Secret "auth-secret" with BETTER_AUTH_SECRET and JWT_SECRET_KEY from .env
- **FR-008**: All Kubernetes Secrets MUST be created programmatically - manual secret entry is PROHIBITED
- **FR-009**: System MUST add .env to .dockerignore to prevent inclusion in Docker images
- **FR-010**: System MUST scan built Docker images to verify no secrets or .env files are embedded
- **FR-011**: System MUST scan Kubernetes manifests to verify no hardcoded secrets exist

**Containerization**:

- **FR-012**: System MUST configure Docker CLI to use Minikube's Docker daemon via `eval $(minikube docker-env)`
- **FR-013**: System MUST containerize the FastAPI backend application using multi-stage Docker builds to minimize image size
- **FR-014**: System MUST containerize the React frontend application using multi-stage builds with nginx serving optimized static assets
- **FR-015**: All container images MUST be tagged as <service>:1.0.0 (NOT v1.0.0) for consistency
- **FR-016**: System MUST build todo-backend:1.0.0 image under 200MB in Minikube's Docker daemon
- **FR-017**: System MUST build todo-frontend:1.0.0 image under 100MB in Minikube's Docker daemon
- **FR-018**: All container images MUST pass security vulnerability scanning with zero critical and high-severity vulnerabilities
- **FR-019**: Backend Dockerfile MUST NOT include .env file or any secrets
- **FR-020**: Frontend Dockerfile MUST NOT include .env file or any secrets

**Kubernetes Configuration**:

- **FR-021**: System MUST start Minikube with --cpus=2 --memory=2048 --force to support low-memory systems and root execution
- **FR-022**: System MUST enable ingress addon for HTTP routing
- **FR-023**: System MUST create a dedicated Kubernetes namespace "todo-chatbot"
- **FR-024**: System MUST configure resource requests and limits appropriate for low-memory systems (backend: 256Mi-512Mi, frontend: 128Mi-256Mi)
- **FR-025**: System MUST deploy frontend with 1 replica for low-memory systems
- **FR-026**: System MUST deploy backend with 1 replica for low-memory systems
- **FR-027**: All deployment manifests MUST set imagePullPolicy=Never (images in Minikube only)

**Helm Chart**:

- **FR-028**: System MUST generate a complete Helm chart with templates for all Kubernetes resources (Deployments, Services, ConfigMaps, Secrets)
- **FR-029**: Helm chart MUST support postgres.enabled=false to disable internal database deployment
- **FR-030**: Helm chart MUST use external Neon PostgreSQL database via DATABASE_URL from secrets
- **FR-031**: Helm chart MUST configure ClusterIP service for backend internal communication
- **FR-032**: Helm chart MUST configure LoadBalancer or NodePort service for frontend external access
- **FR-033**: Helm values MUST set imagePullPolicy: Never for all deployments
- **FR-034**: Helm chart MUST pass validation (`helm lint`) with zero errors or warnings

**Health and Monitoring**:

- **FR-035**: System MUST configure liveness and readiness probes for all application pods (frontend and backend)
- **FR-036**: Backend liveness probe MUST check /health endpoint
- **FR-037**: Backend readiness probe MUST check /ready endpoint
- **FR-038**: Frontend liveness probe MUST check nginx status
- **FR-039**: Frontend readiness probe MUST verify static files are served

**Deployment Automation**:

- **FR-040**: System MUST provide an automated deployment script that orchestrates the entire process
- **FR-041**: Deployment script MUST automatically read backend/.env and extract secrets
- **FR-042**: Deployment script MUST create all Kubernetes secrets before Helm installation
- **FR-043**: Deployment script MUST build Docker images in Minikube's Docker daemon
- **FR-044**: Deployment script MUST install Helm chart with correct values
- **FR-045**: Deployment script MUST verify deployment health and provide access URLs
- **FR-046**: Deployment script MUST handle errors gracefully and provide clear error messages

**Verification and Testing**:

- **FR-047**: System MUST verify all pods reach Running status within 2 minutes of deployment
- **FR-048**: System MUST verify external database connectivity from backend pods
- **FR-049**: System MUST verify AI API connectivity using extracted credentials
- **FR-050**: System MUST verify end-to-end application functionality including authentication, CRUD operations, and chatbot features
- **FR-051**: System MUST document all deployment steps, secret extraction process, and troubleshooting procedures
- **FR-052**: System MUST provide runbook documentation for common deployment tasks (install, upgrade, rollback)

### Key Entities

- **Secret Extraction Script**: Bash/Python script that parses backend/.env file, extracts all secret values, validates format, and creates Kubernetes Secret YAML manifests programmatically. No manual secret entry allowed.
- **Container Image**: Immutable package containing application code, dependencies, and runtime environment. Built in Minikube's Docker daemon with tag format <service>:1.0.0. Must NOT contain .env files or any secrets.
- **Kubernetes Secret**: Encrypted key-value store for sensitive data extracted from backend/.env. Types include postgres-secret (database credentials), ai-secret (API keys), and auth-secret (JWT keys). Created programmatically only.
- **Helm Chart**: Package of Kubernetes resource templates and values. Configured with postgres.enabled=false to use external database. Contains Chart.yaml metadata, templates directory, and values.yaml defaults.
- **Kubernetes Deployment**: Declarative specification for managing pod replicas. Configured for low memory with 1 replica per service, imagePullPolicy=Never, and resource limits (backend: 512Mi, frontend: 256Mi).
- **Kubernetes Service**: Network abstraction providing stable endpoint for pod groups. Types include ClusterIP (backend internal) and LoadBalancer (frontend external access).
- **ConfigMap**: Key-value store for non-sensitive configuration data (API URLs, feature flags). Mounted as environment variables in pods.
- **Minikube Cluster**: Local Kubernetes cluster started with --cpus=2 --memory=2048 --force flags. Docker daemon used for building images. Ingress addon enabled for HTTP routing.
- **External Database**: Neon Serverless PostgreSQL database accessed via DATABASE_URL from postgres-secret. No internal database pod deployed (postgres.enabled=false).

## Success Criteria *(mandatory)*

### Measurable Outcomes

**Secret Management**:

- **SC-001**: backend/.env file is successfully parsed with 100% accuracy for all required secrets (DATABASE_URL, AI API key, auth secrets)
- **SC-002**: All Kubernetes Secrets are created programmatically without any manual intervention
- **SC-003**: Secret extraction script completes in under 10 seconds
- **SC-004**: Docker image scans confirm zero secrets or .env files embedded in any images
- **SC-005**: Kubernetes manifest scans confirm zero hardcoded secrets

**Containerization**:

- **SC-006**: Docker images are built in Minikube's Docker daemon (verified by `minikube ssh docker images`)
- **SC-007**: All images are tagged correctly as <service>:1.0.0 (NOT v1.0.0)
- **SC-008**: Backend image size is under 200MB
- **SC-009**: Frontend image size is under 100MB
- **SC-010**: Container images pass security scanning with zero critical or high-severity vulnerabilities

**Deployment**:

- **SC-011**: Minikube cluster starts successfully with --cpus=2 --memory=2048 --force on low-memory systems
- **SC-012**: Helm chart passes validation (`helm lint`) with zero errors or warnings
- **SC-013**: Application deployment completes in under 5 minutes from script execution to all pods Running
- **SC-014**: All pods (1 frontend, 1 backend) reach Running status within 2 minutes of Helm install
- **SC-015**: All liveness and readiness probes report healthy status within 2 minutes of deployment

**Functionality**:

- **SC-016**: Frontend is accessible through Minikube service URL and login page loads in under 3 seconds
- **SC-017**: All CRUD operations (create, read, update, delete todos) complete successfully with response times under 1000ms
- **SC-018**: Chatbot functionality responds to user queries within 5 seconds per message using AI API key from extracted secrets
- **SC-019**: Database operations persist data correctly to external Neon PostgreSQL database
- **SC-020**: Application handles 20 concurrent users performing CRUD operations without errors

**Resource Efficiency**:

- **SC-021**: Resource utilization remains within limits - backend CPU < 500m, memory < 512Mi
- **SC-022**: Resource utilization remains within limits - frontend CPU < 250m, memory < 256Mi
- **SC-023**: Total cluster memory usage stays under 2GB during normal operation

**Automation and Documentation**:

- **SC-024**: Automated deployment script completes end-to-end deployment in under 15 minutes
- **SC-025**: Deployment script provides clear success/failure status for each step (secret extraction, image build, Helm install, verification)
- **SC-026**: Documentation allows a new team member to complete the entire deployment process from scratch in under 30 minutes

## Assumptions

1. **Docker Desktop**: Assumed to be installed and running with Gordon AI agent enabled (Docker Desktop 4.53+)
2. **Minikube**: Assumed to be installed locally (supports --force flag for root execution)
3. **kubectl**: Assumed to be installed and configured to work with Minikube
4. **Helm**: Assumed to be installed (Helm 3+)
5. **Network Access**: Assumed to have internet connectivity for pulling base images and accessing external Neon database and AI APIs
6. **backend/.env File**: Assumed to exist with all required secrets (DATABASE_URL, OPENAI_API_KEY or GEMINI_API_KEY, BETTER_AUTH_SECRET, JWT_SECRET_KEY)
7. **DATABASE_URL Format**: Assumed to follow standard PostgreSQL connection string format: `postgresql://user:password@host:port/database?params`
8. **External Database**: Assumed Neon PostgreSQL database is accessible from Minikube cluster with valid credentials
9. **Base Application**: Assumed Phase III Todo Chatbot is fully functional with all features working
10. **Local Storage**: Assumed to have at least 10GB free disk space for images and cluster data
11. **Image Registry**: Assumed using Minikube's local Docker registry only (no remote registry push required)
12. **Port Availability**: Assumed standard ports are available on the local machine
13. **TLS/SSL**: Assumed using HTTP for local development (HTTPS configuration deferred)
14. **Memory Constraints**: Assumed development machines may have limited RAM (2GB-4GB available for Minikube)
15. **Root Execution**: Assumed Minikube may run as root on some systems (requires --force flag)

## Out of Scope

- Manual secret entry or hardcoded secrets in any files
- Building images in local Docker instead of Minikube
- Internal PostgreSQL database deployment (using external Neon DB only)
- Deploying multiple replicas (using 1 replica per service for low memory)
- Production cloud deployment (AWS, GCP, Azure) - Phase IV focuses on local Minikube deployment only
- CI/CD pipeline automation - manual deployment process for initial implementation
- Advanced monitoring and observability (Prometheus, Grafana) - basic health checks only
- Log aggregation and centralized logging - pod logs accessed via kubectl only
- Service mesh implementation (Istio, Linkerd) - basic Kubernetes networking only
- Multi-region or multi-cluster deployment
- Automated scaling policies (Horizontal Pod Autoscaler) - manual scaling only
- Disaster recovery and backup automation
- Advanced security policies (Pod Security Policies, Network Policies)
- Custom domain and DNS configuration - using Minikube IP
- Production-grade SSL/TLS certificate management
- Database replication and high availability
- Performance tuning beyond basic resource limits
- GitOps workflows (ArgoCD, Flux) - manual Helm deployments only
- Container image optimization beyond multi-stage builds
