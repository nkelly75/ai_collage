"""Single-record, payload-free operational events using standard Python logging."""

from contextlib import contextmanager
from contextvars import Context, ContextVar
from dataclasses import dataclass, field
from datetime import datetime, timezone
import json
import logging
from pathlib import Path
from time import perf_counter
import traceback
from uuid import uuid4


_logger = logging.getLogger("ai_collage.events")
_current: ContextVar["RequestLog | None"] = ContextVar("api_request_log", default=None)
_worker_id = str(uuid4())


def configure_api_logging() -> None:
    _logger.setLevel(logging.INFO)
    for name in ("azure", "httpx", "httpcore", "openai"):
        logging.getLogger(name).setLevel(logging.WARNING)


def log_event(event: str, *, level: int = logging.INFO, **fields) -> None:
    record = {
        "log_version": 1,
        "timestamp": datetime.now(timezone.utc).isoformat(),
        "level": logging.getLevelName(level),
        "event": event,
        "worker_id": _worker_id,
    }
    request = _current.get()
    if request is not None:
        record.update(request_id=request.identifier, method=request.method, route=request.route)
    record.update(fields)
    # Keep the host's handlers/correlation. Do not attach exc_info: its formatter
    # would append a second, potentially sensitive multiline exception payload.
    _logger.log(level, json.dumps(record, separators=(",", ":"), ensure_ascii=True))


def _exception_fields(exc: BaseException, *, include_frames: bool = True) -> dict:
    frames = [
        {"file": Path(frame.filename).name, "function": frame.name, "line": frame.lineno}
        for frame in traceback.extract_tb(exc.__traceback__)[-8:]
    ] if include_frames else []
    causes = []
    cause = exc.__cause__
    while cause is not None and len(causes) < 3:
        detail = {"error_type": type(cause).__name__}
        upstream_status = getattr(cause, "status_code", None)
        if type(upstream_status) is int:
            detail["upstream_status"] = upstream_status
        causes.append(detail)
        cause = cause.__cause__
    fields = {"error_type": type(exc).__name__, "frames": frames, "causes": causes}
    if type(getattr(exc, "status_code", None)) is int:
        fields["upstream_status"] = exc.status_code
    return fields


def log_exception(event: str, exc: BaseException) -> None:
    log_event(event, level=logging.ERROR, **_exception_fields(exc))


def log_failure(code: str, exc: BaseException, status: int) -> None:
    level = logging.ERROR if status >= 500 else logging.WARNING if status >= 400 else logging.INFO
    log_event(
        "request_failed", level=level, code=code, status=status,
        **_exception_fields(exc, include_frames=status >= 500),
    )


def request_log_context() -> Context:
    # Background lease work needs correlation, not the caller's storage contexts.
    context = Context()
    context.run(_current.set, _current.get())
    return context


@contextmanager
def log_stage(stage: str):
    if _current.get() is None:
        yield
        return
    started = perf_counter()
    completed = False
    log_event("stage_started", stage=stage)
    try:
        yield
        completed = True
    finally:
        log_event(
            "stage_completed", stage=stage, outcome="ok" if completed else "error",
            elapsed_ms=round((perf_counter() - started) * 1000, 3),
        )


@dataclass
class RequestLog:
    method: str
    route: str
    identifier: str = field(default_factory=lambda: str(uuid4()))
    started: float = field(default_factory=perf_counter)
    status: int = 500
    response_bytes: int = 0

    def complete(self, status: int, response_bytes: int) -> None:
        self.status = status
        self.response_bytes = response_bytes


@contextmanager
def log_request(method: str, route: str):
    request = RequestLog(method if method in {"GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS", "HEAD"} else "OTHER", route)
    token = _current.set(request)
    try:
        log_event("request_started")
        yield request
    finally:
        try:
            log_event(
                "request_completed", level=logging.ERROR if request.status >= 500 else logging.INFO,
                status=request.status, response_bytes=request.response_bytes,
                handler_ms=round((perf_counter() - request.started) * 1000, 3),
            )
        finally:
            _current.reset(token)
