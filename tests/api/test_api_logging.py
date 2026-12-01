import asyncio
from contextlib import contextmanager
from contextvars import ContextVar
import io
import json
import logging
import threading
from unittest.mock import Mock

import azure.functions as func
from ai_collage import diagnostics as api_logging
import function_app
from ai_collage.storage.contracts import StorageUnavailable
from .test_project_routes import isolate, request
from ..agent.test_agent import asyncio_wakeup_pair


def events(caplog):
    return [json.loads(record.getMessage()) for record in caplog.records if record.name == "ai_collage.events"]


def test_error_and_completion_are_single_json_records_without_private_data(monkeypatch, caplog):
    @contextmanager
    def selected(access):
        flow = Mock()
        def fail():
            try:
                raise ValueError("private-token\nprivate-prompt")
            except ValueError as exc:
                raise StorageUnavailable("private-photo\nprivate-account") from exc
        flow.list.side_effect = fail
        yield flow
    monkeypatch.setattr(function_app, "project_flow", selected)
    response = function_app.projects(request())
    assert response.status_code == 503
    rows = events(caplog)
    started = next(row for row in rows if row["event"] == "request_started")
    failed = next(row for row in rows if row["event"] == "request_failed")
    completed = next(row for row in rows if row["event"] == "request_completed")
    assert rows[0] == started and rows[-1] == completed
    assert any(row["event"] == "stage_completed" and row["stage"] == "list_projects"
               and row["outcome"] == "error" for row in rows)
    assert failed["event"] == "request_failed"
    assert failed["error_type"] == "StorageUnavailable"
    assert failed["frames"] and failed["causes"] == [{"error_type": "ValueError"}]
    assert completed["event"] == "request_completed"
    assert completed["status"] == 503 and completed["handler_ms"] >= 0
    assert started["request_id"] == failed["request_id"] == completed["request_id"] == response.headers["X-Collage-Request-Id"]
    assert len({row["worker_id"] for row in rows}) == 1
    stream = io.StringIO()
    handler = logging.StreamHandler(stream)
    for record in caplog.records:
        if record.name != "ai_collage.events":
            continue
        assert record.exc_info is None
        handler.handle(record)
    assert [json.loads(line) for line in stream.getvalue().splitlines()] == rows
    assert "private" not in stream.getvalue()
    assert api_logging._current.get() is None


def test_concurrent_async_worker_logs_keep_separate_request_correlation(monkeypatch, caplog):
    def dispatch(req, operation):
        function_app.request_error(ValueError("do not log this payload"))
        return func.HttpResponse(b"ok")
    monkeypatch.setattr(function_app, "_dispatch_conversation", dispatch)
    async def concurrent():
        return await asyncio.gather(
            function_app.dispatch_conversation(request(), "conversation"),
            function_app.dispatch_conversation(request(), "preview"),
        )
    responses = asyncio.run(concurrent())
    identifiers = {response.headers["X-Collage-Request-Id"] for response in responses}
    assert len(identifiers) == 2
    for identifier in identifiers:
        rows = [row for row in events(caplog) if row["request_id"] == identifier]
        assert {row["event"] for row in rows} == {
            "request_started", "stage_started", "stage_completed", "request_failed", "request_completed",
        }
        assert len({row["route"] for row in rows}) == 1
    assert api_logging._current.get() is None


def test_logging_does_not_replace_host_handlers_and_session_denials_are_recorded(monkeypatch, caplog):
    root = logging.getLogger()
    before = tuple(root.handlers)
    monkeypatch.delenv("AI_COLLAGE_MODE")
    response = function_app.session(request())
    assert response.status_code == 500
    assert tuple(root.handlers) == before
    assert all(row["route"] == "session" for row in events(caplog))
    assert {row["event"] for row in events(caplog)} == {
        "request_started", "stage_started", "stage_completed", "request_failed", "request_completed",
    }
    assert api_logging._current.get() is None


def test_background_logging_copies_correlation_without_storage_context_or_payload(caplog):
    snapshot = ContextVar("private_storage_snapshot", default=None)
    token = snapshot.set("must stay in the caller")
    observations = []
    def renew():
        observations.append(snapshot.get())
        try:
            raise OSError("private-blob-key\nprivate-token")
        except OSError as exc:
            exc.status_code = 403
            api_logging.log_exception("lease_release_failed", exc)
    try:
        with api_logging.log_request("GET", "detail") as request_log:
            thread = threading.Thread(target=api_logging.request_log_context().run, args=(renew,))
            thread.start()
            thread.join(timeout=2)
            assert not thread.is_alive()
            request_log.complete(200, 0)
        failed = next(row for row in events(caplog) if row["event"] == "lease_release_failed")
        completed = next(row for row in events(caplog) if row["event"] == "request_completed")
        assert failed["request_id"] == completed["request_id"] == request_log.identifier
        assert failed["upstream_status"] == 403
        assert observations == [None] and snapshot.get() == "must stay in the caller"
        assert "private" not in json.dumps([failed, completed])
    finally:
        snapshot.reset(token)


def test_photo_entry_and_stage_are_visible_before_a_blocked_read_returns(monkeypatch, caplog):
    entered, release = threading.Event(), threading.Event()
    responses = []

    @contextmanager
    def selected(access):
        flow = Mock()
        def read(*args):
            entered.set()
            assert release.wait(timeout=3)
            return b"photo", "image/jpeg"
        flow.photo.side_effect = read
        yield flow

    monkeypatch.setattr(function_app, "project_flow", selected)
    worker = threading.Thread(target=lambda: responses.append(function_app.photo(
        request(route={"project_id": "private-project", "photo_id": "1"}),
    )))
    worker.start()
    try:
        assert entered.wait(timeout=2)
        pending = events(caplog)
        assert pending[0]["event"] == "request_started"
        assert any(row["event"] == "stage_started" and row["stage"] == "read_photo" for row in pending)
        assert not any(row["event"] == "request_completed" for row in pending)
    finally:
        release.set()
        worker.join(timeout=3)
    assert not worker.is_alive() and responses[0].status_code == 200
    assert len({row["request_id"] for row in events(caplog)}) == 1
    assert "private-project" not in json.dumps(events(caplog))
