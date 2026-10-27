import asyncio
import logging
from datetime import datetime, timezone
from pathlib import Path

from fastapi import FastAPI, Request, WebSocket, WebSocketDisconnect
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, JSONResponse, RedirectResponse
from fastapi.staticfiles import StaticFiles
from starlette.exceptions import HTTPException as StarletteHTTPException

from app.core.config import get_settings
from app.core.exceptions import AppError
from app.core.security import decode_token
from app.core.exceptions import UnauthenticatedError
from app.websocket import manager

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("pulseops")

settings = get_settings()
DIST_DIR = Path(__file__).resolve().parent.parent.parent / "dist"

app = FastAPI(
    title="PulseOps API",
    version=settings.version,
    description="Intelligent hospital operations platform",
    docs_url="/docs",
    openapi_url="/openapi.json",
)

# ---- CORS & Compression ----
from starlette.middleware.gzip import GZipMiddleware

app.add_middleware(GZipMiddleware, minimum_size=500)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_origins or ["*"],
    allow_origin_regex=r".*",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)



# ---- Error handling: every response uses the unified envelope ----

def _error_response(status_code: int, code: str, message: str, details=None) -> JSONResponse:
    return JSONResponse(status_code=status_code, content={
        "success": False,
        "error": {"code": code, "message": message, "details": details or {}},
    })


@app.exception_handler(AppError)
async def app_error_handler(request: Request, exc: AppError):
    if settings.env != "production" and exc.status_code >= 500:
        logger.exception("AppError", exc_info=exc)
    return _error_response(exc.status_code, exc.code, exc.message, exc.details)


@app.exception_handler(RequestValidationError)
async def validation_error_handler(request: Request, exc: RequestValidationError):
    return _error_response(422, "VALIDATION_ERROR", "Invalid request.", details={
        "errors": [
            {"field": ".".join(str(x) for x in e.get("loc", [])), "message": e.get("msg")}
            for e in exc.errors()[:10]
        ]
    })


@app.exception_handler(StarletteHTTPException)
async def http_error_handler(request: Request, exc: StarletteHTTPException):
    code = {401: "UNAUTHENTICATED", 403: "FORBIDDEN", 404: "NOT_FOUND"}.get(exc.status_code, "HTTP_ERROR")
    return _error_response(exc.status_code, code, str(exc.detail))


@app.exception_handler(Exception)
async def unhandled_error_handler(request: Request, exc: Exception):
    logger.exception("Unhandled error", exc_info=exc)
    message = "An internal error occurred." if settings.env == "production" else f"Internal error: {type(exc).__name__}"
    return _error_response(500, "INTERNAL_ERROR", message)


# ---- Routers ----

from app.api.routers import (  # noqa: E402
    ai, analytics, appointments, audit, automation, catalog, doctors, engagement, hospitals,
    patients, ml, queue, rag, recommendations, users,
)
from app.api.routers import auth as auth_router  # noqa: E402

API = "/api/v1"
app.include_router(auth_router.router, prefix=API)
app.include_router(hospitals.router, prefix=API)
app.include_router(users.router, prefix=API)
app.include_router(catalog.router, prefix=API)
app.include_router(doctors.router, prefix=API)
app.include_router(appointments.router, prefix=API)
app.include_router(patients.router, prefix=API)
app.include_router(queue.router, prefix=API)
app.include_router(rag.router, prefix=API)
app.include_router(ai.router, prefix=API)
app.include_router(analytics.router, prefix=API)
app.include_router(ml.router, prefix=API)
app.include_router(recommendations.router, prefix=API)
app.include_router(audit.router, prefix=API)
app.include_router(automation.router, prefix=API)
app.include_router(engagement.router, prefix=API)


@app.get("/api/v1/health", tags=["meta"])
def health():
    return {"success": True, "data": {"status": "ok", "time": datetime.now(timezone.utc).isoformat()}}


@app.get("/api/v1/health", tags=["meta"])
def health():
    return {"success": True, "data": {"status": "ok", "time": datetime.now(timezone.utc).isoformat()}}


@app.get("/api/v1/version", tags=["meta"])
def get_version_info():
    """Single source of truth for app updates. The build script writes
    `version.json` beside the web build; defaults keep clean checkouts working."""
    build_info = {
        "app_name": "PulseOps",
        "package_name": "pulseops_flutter",
        "version": settings.version,
        "build_number": "29",
        "release_name": "PulseOps 2.3.2 - Reference UI, Noto Arabic Typography, System Admin Tools & 50% Staff Check-up",
        "release_date": datetime.now(timezone.utc).strftime("%Y-%m-%d"),
        "downloads": {
            "apk": "/PulseOps.apk",
            "exe": "/PulseOps.exe",
            "windows_zip": "/PulseOps-Windows.zip",
            "web": "/app/",
        },
        "platforms": {
            "web": {"url": "/app/", "updatable": True},
            "android": {"url": "/PulseOps.apk", "updatable": True, "file_name": "PulseOps.apk"},
            "windows": {
                "url": "/PulseOps.exe",
                "updatable": True,
                "file_name": "PulseOps.exe",
                "portable_zip": "/PulseOps-Windows.zip",
            },
        },
    }
    for version_file in (DIST_DIR / "version.json", DIST_DIR / "app" / "version.json"):
        if not version_file.exists():
            continue
        try:
            import json
            data = json.loads(version_file.read_text(encoding="utf-8-sig"))
            build_info.update(data)
            build_info.setdefault("downloads", build_info.get("downloads", {}))
            break
        except Exception:
            logger.warning("Could not read version manifest at %s", version_file)
    return {"success": True, "data": build_info}


# ---- WebSocket ----

@app.websocket("/api/v1/ws")
async def websocket_endpoint(websocket: WebSocket, token: str = ""):
    """Live operational updates. Scope: the hospital in the access token,
    plus a per-user channel for personal events (notification.created)."""
    try:
        payload = decode_token(token, expected_type="access")
    except UnauthenticatedError:
        await websocket.close(code=4401)
        return
    hospital_id = payload.get("hospital_id") or payload.get("sub") or "global"
    user_id = payload.get("sub")
    await manager.connect(hospital_id, websocket)
    if user_id:
        await manager.connect_user(str(user_id), websocket)
    try:
        while True:
            await websocket.receive_text()  # keepalive pings from clients
    except WebSocketDisconnect:
        await manager.disconnect(hospital_id, websocket)
        if user_id:
            await manager.disconnect_user(str(user_id), websocket)


# ---- Event loop capture for thread-safe broadcasts ----

@app.on_event("startup")
async def on_startup():
    from app.services.events import set_event_loop
    from app.services.reminder_scheduler import start_reminder_scheduler

    set_event_loop(asyncio.get_running_loop())
    start_reminder_scheduler()
    logger.info("PulseOps %s started in %s mode", settings.version, settings.env)


# ---- Static Files & Frontend SPA Fallback ----

if DIST_DIR.exists():
    assets_dir = DIST_DIR / "assets"
    if assets_dir.exists():
        app.mount("/assets", StaticFiles(directory=str(assets_dir)), name="assets")

    images_dir = DIST_DIR / "images"
    if images_dir.exists():
        app.mount("/images", StaticFiles(directory=str(images_dir)), name="images")

    @app.get("/favicon.svg", include_in_schema=False)
    async def favicon():
        fav_path = DIST_DIR / "favicon.svg"
        if fav_path.exists():
            return FileResponse(str(fav_path))
        raise StarletteHTTPException(status_code=404, detail="Favicon not found")

    @app.get("/PulseOps.exe", include_in_schema=False)
    @app.head("/PulseOps.exe", include_in_schema=False)
    @app.get("/app/PulseOps.exe", include_in_schema=False)
    @app.head("/app/PulseOps.exe", include_in_schema=False)
    async def download_exe():
        for p in [DIST_DIR / "PulseOps.exe", DIST_DIR.parent / "PulseOps.exe", Path(__file__).resolve().parent.parent.parent / "PulseOps.exe"]:
            if p.exists() and p.is_file():
                return FileResponse(
                    str(p),
                    media_type="application/octet-stream",
                    filename="PulseOps.exe",
                    headers={
                        "Content-Disposition": 'attachment; filename="PulseOps.exe"',
                        "X-Content-Type-Options": "nosniff",
                        "Cache-Control": "no-cache",
                    }
                )
        raise StarletteHTTPException(status_code=404, detail="PulseOps.exe not found")

    @app.get("/PulseOps.apk", include_in_schema=False)
    @app.head("/PulseOps.apk", include_in_schema=False)
    @app.get("/app/PulseOps.apk", include_in_schema=False)
    @app.head("/app/PulseOps.apk", include_in_schema=False)
    async def download_apk():
        for p in [DIST_DIR / "PulseOps.apk", DIST_DIR.parent / "PulseOps.apk", Path(__file__).resolve().parent.parent.parent / "PulseOps.apk"]:
            if p.exists() and p.is_file():
                return FileResponse(
                    str(p),
                    media_type="application/vnd.android.package-archive",
                    filename="PulseOps.apk",
                    headers={
                        "Content-Disposition": 'attachment; filename="PulseOps.apk"',
                        "X-Content-Type-Options": "nosniff",
                        "Cache-Control": "no-cache",
                    }
                )
        raise StarletteHTTPException(status_code=404, detail="PulseOps.apk not found")

    @app.get("/", include_in_schema=False)
    async def serve_root():
        flutter_index = DIST_DIR / "app" / "index.html"
        if flutter_index.exists():
            return RedirectResponse(url="/app/", status_code=307)
        index_path = DIST_DIR / "index.html"
        if index_path.exists():
            return FileResponse(str(index_path), headers={"Cache-Control": "no-cache, no-store, must-revalidate"})
        raise StarletteHTTPException(status_code=404, detail="Index not found")

    @app.get("/{full_path:path}", include_in_schema=False)
    async def serve_spa(full_path: str):
        # Don't intercept API or docs routes
        if full_path.startswith("api/") or full_path.startswith("docs") or full_path.startswith("openapi.json"):
            raise StarletteHTTPException(status_code=404, detail="Not Found")

        # Static website explicit route
        if full_path == "website" or full_path.startswith("website/"):
            index_path = DIST_DIR / "index.html"
            if index_path.exists():
                return FileResponse(str(index_path), headers={"Cache-Control": "no-cache, no-store, must-revalidate"})

        file_path = DIST_DIR / full_path
        if full_path and file_path.is_file():
            media_type = None
            suffix = file_path.suffix.lower()
            if suffix == ".wasm":
                media_type = "application/wasm"
            elif suffix == ".js":
                media_type = "application/javascript"
            elif suffix == ".json":
                media_type = "application/json"
            elif suffix == ".svg":
                media_type = "image/svg+xml"
            headers = {}
            if suffix in (".html", ".json", ".js", ".wasm", ".svg"):
                headers["Cache-Control"] = "no-cache, no-store, must-revalidate"
            elif suffix in (".ttf", ".otf", ".png", ".jpg", ".jpeg"):
                headers["Cache-Control"] = "public, max-age=604800, immutable"
            elif suffix in (".apk", ".exe"):
                headers["Content-Disposition"] = f'attachment; filename="{file_path.name}"'
                headers["Cache-Control"] = "no-cache, must-revalidate"
            return FileResponse(str(file_path), media_type=media_type, headers=headers)

        # Flutter Web App fallback
        if full_path == "app":
            return RedirectResponse(url="/app/", status_code=307)

        if full_path.startswith("app/"):
            flutter_index = DIST_DIR / "app" / "index.html"
            if flutter_index.exists():
                return FileResponse(str(flutter_index), headers={"Cache-Control": "no-cache, no-store, must-revalidate"})

        # Default fallback to Flutter Web App if available
        flutter_index = DIST_DIR / "app" / "index.html"
        if flutter_index.exists():
            return RedirectResponse(url="/app/", status_code=307)

        index_path = DIST_DIR / "index.html"
        if index_path.exists():
            return FileResponse(str(index_path), headers={"Cache-Control": "no-cache, no-store, must-revalidate"})
        raise StarletteHTTPException(status_code=404, detail="Index not found")
