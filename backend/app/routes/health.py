"""
Health check endpoints for Kubernetes probes.

Provides liveness and readiness probes for container orchestration.
"""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlmodel import Session, select
from typing import Dict, Any
import os
import logging

from app.database import get_session

logger = logging.getLogger(__name__)
router = APIRouter()


@router.get("/health", status_code=status.HTTP_200_OK)
async def liveness_check() -> Dict[str, str]:
    """
    Simple liveness check - verifies process is alive.

    Used by Kubernetes liveness probe to detect and restart crashed containers.
    This should be a lightweight check that doesn't validate dependencies.

    Returns:
        dict: Status indicating service is alive
    """
    return {
        "status": "healthy",
        "service": "backend"
    }


@router.get("/health/ready", status_code=status.HTTP_200_OK)
async def readiness_check(session: Session = Depends(get_session)) -> Dict[str, Any]:
    """
    Comprehensive readiness check - verifies all dependencies are available.

    Used by Kubernetes readiness probe to control traffic routing.
    Validates:
    - Database connectivity
    - Gemini API configuration (optional)

    Args:
        session: Database session dependency

    Returns:
        dict: Status with detailed dependency checks

    Raises:
        HTTPException: 503 if any critical dependency is unavailable
    """
    checks: Dict[str, str] = {
        "database": "unknown",
        "gemini_api": "unknown"
    }

    # Check database connection
    try:
        # Simple query to verify database connectivity
        result = session.exec(select(1)).first()
        if result == 1:
            checks["database"] = "healthy"
        else:
            checks["database"] = "unhealthy: unexpected query result"
    except Exception as e:
        logger.error(f"Database health check failed: {str(e)}")
        checks["database"] = f"unhealthy: {str(e)}"

    # Check Gemini API configuration (non-blocking)
    try:
        gemini_api_key = os.getenv("GEMINI_API_KEY")
        if gemini_api_key and len(gemini_api_key) > 0:
            checks["gemini_api"] = "configured"
        else:
            checks["gemini_api"] = "not_configured"
            logger.warning("Gemini API key not configured")
    except Exception as e:
        logger.error(f"Gemini API check failed: {str(e)}")
        checks["gemini_api"] = f"error: {str(e)}"

    # Determine overall health
    # Database is critical, Gemini API is optional
    database_healthy = checks["database"] == "healthy"

    if not database_healthy:
        logger.error(f"Readiness check failed: {checks}")
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail={
                "status": "not_ready",
                "checks": checks
            }
        )

    return {
        "status": "ready",
        "checks": checks
    }


@router.get("/health/startup", status_code=status.HTTP_200_OK)
async def startup_check() -> Dict[str, str]:
    """
    Startup check - verifies initialization is complete.

    Used by Kubernetes startup probe to detect slow-starting containers.
    Can be used to check for completion of migrations, model loading, etc.

    Returns:
        dict: Status indicating service has started
    """
    return {
        "status": "started",
        "service": "backend"
    }
