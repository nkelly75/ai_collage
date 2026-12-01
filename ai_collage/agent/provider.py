"""Optional Agent Framework adapter with a gate at the actual HTTP boundary."""

import asyncio
import json
import time
from pathlib import Path

from .requests import RequestLog, StageTimeout
from .models import INTENT
from ..engine.models import CollageError, InputLayout
from ..engine.projects import parse_json

ENDPOINT = "https://nkfoundry26.openai.azure.com/openai/v1/"
DEPLOYMENT = "gpt-5.4-mini"
AUDIENCE = "https://ai.azure.com/.default"


def instructions(stage: str = "generation") -> str:
    package = Path(__file__).resolve().parent
    if stage == "interpretation":
        return (package / "prompts" / "request-intent.md").read_text(encoding="utf-8")
    if stage != "generation":
        raise CollageError("Unknown model stage.")
    prompt = package / "prompts" / "layout-agent.md"
    guide = package.parents[1] / "docs" / "layout-format.md"
    return (
        prompt.read_text(encoding="utf-8")
        + "\n\n# Current recipe field guide\n\n"
        + guide.read_text(encoding="utf-8")
    )


def instruction_bundle() -> str:
    return (
        "# Interpretation instructions\n\n" + instructions("interpretation")
        + "\n\n# Generation instructions\n\n" + instructions("generation")
    )


def response_format(stage: str = "generation") -> dict[str, object]:
    if stage == "interpretation":
        # Provider requires an object root. The local discriminated union
        # enforces the stricter action-dependent fields.
        intent_schema = INTENT.json_schema()
        definitions = intent_schema["$defs"]

        def branch(base: dict, tag: str, kind: str, fields: dict, required: tuple = ()) -> dict:
            return {
                **base,
                "properties": {
                    **base["properties"], tag: {"type": "string", "const": kind}, **fields,
                },
                "required": [*base["required"], *required],
            }

        positive = {"type": "integer", "exclusiveMinimum": 0}
        null = {"type": "null"}
        navigation = definitions["NavigationEvidence"]
        definitions["NavigationEvidence"] = {"anyOf": [
            branch(navigation, "kind", kind, {"task_id": null, "field": null, "steps": null})
            for kind in ("id", "ordinal")
        ] + [
            branch(navigation, "kind", "undo", {"task_id": null, "field": null, "steps": positive},
                   ("steps",)),
        ] + [
            branch(navigation, "kind", kind, {
                "task_id": positive, "field": {"type": "string", "minLength": 1}, "steps": null,
            }, ("task_id", "field"))
            for kind in ("before", "after")
        ]}
        properties = {}
        for branch in intent_schema["oneOf"]:
            definition = definitions[branch["$ref"].rsplit("/", 1)[-1]]
            properties.update(definition["properties"])
        properties["action"] = {
            "type": "string", "enum": [
                "edit", "fresh", "retry", "select", "question", "remember", "forget",
                "list_names", "resume", "names",
            ],
        }
        schema = {
            "$defs": definitions, "type": "object", "properties": properties,
            "required": ["action", "references", "name_updates"], "additionalProperties": False,
        }
    elif stage == "generation":
        schema = InputLayout.model_json_schema()
    else:
        raise CollageError("Unknown model stage.")

    def adapt(value: object) -> object:
        if isinstance(value, dict):
            # The nested whole/cover branches are mutually exclusive by mode,
            # so anyOf preserves their semantics without unsupported oneOf.
            return {
                ("anyOf" if key == "oneOf" else key): adapt(item)
                for key, item in value.items() if key != "discriminator"
            }
        if isinstance(value, list):
            return [adapt(item) for item in value]
        return value

    return {
        "type": "json_schema",
        "json_schema": {"name": f"collage_{stage}", "schema": adapt(schema), "strict": False},
    }


class FoundryModel:
    def __init__(self, *, managed_identity_client_id: str | None = None):
        self.managed_identity_client_id = managed_identity_client_id

    async def complete(self, context: dict[str, object], requests: RequestLog, purpose: str) -> str:
        # Optional imports stay out of engine-only commands and local chat controls.
        from azure.core.exceptions import ClientAuthenticationError
        from azure.identity.aio import DefaultAzureCredential, ManagedIdentityCredential, get_bearer_token_provider
        from agent_framework.exceptions import AgentFrameworkException
        from openai import APIError, APITimeoutError, AsyncOpenAI
        import httpx

        if requests.stage is None:
            requests.begin_stage(context["stage"])
        gate = guarded_transport(requests, purpose, httpx.AsyncHTTPTransport(retries=0), context=context)
        try:
            credential = (
                ManagedIdentityCredential(client_id=self.managed_identity_client_id, retry_total=0,
                                          connection_timeout=10, read_timeout=30)
                if self.managed_identity_client_id else
                DefaultAzureCredential(exclude_interactive_browser_credential=True)
            )
            async with credential:
                token = get_bearer_token_provider(credential, AUDIENCE)
                async with AsyncOpenAI(
                    base_url=ENDPOINT, api_key=token, max_retries=0,
                    timeout=requests.remaining_seconds(),
                    http_client=httpx.AsyncClient(transport=gate, follow_redirects=False),
                ) as sdk:
                    async with asyncio.timeout(requests.remaining_seconds()):
                        return await run_agent(context, sdk, requests)
        except (APIError, ClientAuthenticationError, AgentFrameworkException, TimeoutError) as exc:
            if gate.local_error is not None:
                raise gate.local_error from exc
            if gate.timed_out or isinstance(exc, (TimeoutError, APITimeoutError, httpx.TimeoutException)):
                raise StageTimeout("Model stage timed out; no automatic retry.") from exc
            status = getattr(exc, "status_code", None)
            raise CollageError(
                f"Foundry request stopped ({type(exc).__name__}"
                f"{f', HTTP {status}' if status else ''}); no automatic retry."
            ) from exc


async def run_agent(context: dict[str, object], sdk: object, requests: RequestLog) -> str:
    from agent_framework import Agent
    from agent_framework.openai import OpenAIChatClient

    stage = context.get("stage")
    if not isinstance(stage, str) or stage not in {"interpretation", "generation"}:
        raise CollageError("A model request requires an explicit stage.")
    agent = Agent(
        client=OpenAIChatClient(model=DEPLOYMENT, async_client=sdk),
        name="CollageDesigner", instructions=instructions(stage),
        default_options={
            "store": False, "max_tokens": requests.limits.output_tokens,
            "reasoning": {"effort": requests.reasoning(stage)},
            "response_format": response_format(stage),
        },
    )
    response = await agent.run(json.dumps(context, ensure_ascii=False))
    if response.finish_reason != "stop" or not response.text.strip():
        raise CollageError("Model did not produce a completed response; no automatic retry.")
    return response.text


def guarded_transport(
    requests: RequestLog, purpose: str, transport: object, *,
    context: dict[str, object] | None = None,
):
    import httpx
    import tiktoken

    if tiktoken.model.encoding_name_for_model(DEPLOYMENT) != "o200k_base":
        raise CollageError("Verified byte-level tokenizer mapping changed; review input accounting.")

    class Guard(httpx.AsyncBaseTransport):
        used = False
        local_error: CollageError | None = None
        timed_out = False

        async def handle_async_request(self, request: httpx.Request) -> httpx.Response:
            try:
                return await self.dispatch(request)
            except CollageError as exc:
                self.local_error = exc
                raise

        async def dispatch(self, request: httpx.Request) -> httpx.Response:
            if self.used:
                raise CollageError("Unexpected extra inference within one agent request.")
            if (
                request.method != "POST" or request.url.path != "/openai/v1/responses"
                or request.url.host != "nkfoundry26.openai.azure.com"
            ):
                raise CollageError("Unexpected provider endpoint; no request dispatched.")
            body = parse_json(request.content)
            if not isinstance(body, dict):
                raise CollageError("Provider request must be a JSON object.")
            if requests.stage is None and context is not None:
                requests.begin_stage(context["stage"])
            limits = requests.limits
            if (
                body.get("model") != DEPLOYMENT or body.get("store") is not False
                or body.get("max_output_tokens") != limits.output_tokens
                or body.get("reasoning") != {
                    "effort": requests.reasoning(context.get("stage") if context else None)
                }
                or body.get("stream", False) is not False
                or body.get("tools") or body.get("previous_response_id")
                or body.get("conversation") or body.get("background", False)
            ):
                raise CollageError("Unsafe provider options; no request dispatched.")
            # o200k is byte-level BPE: one token per serialized UTF-8 byte is an
            # upper bound on text. Include schema/JSON syntax too, plus ample
            # framing reserve for at most four input messages and instructions.
            if not isinstance(body.get("input"), list) or len(body["input"]) > 4:
                raise CollageError("Unexpected provider message framing.")
            input_bound = len(request.content) + 4096
            history = context.get("history") if context is not None else None
            optional = ("compact_tasks", "history", "proposals")
            if (
                input_bound > limits.input_tokens and context is not None
                and any(context.get(key) for key in optional)
            ):
                omitted = context.get("history_omitted")
                if type(omitted) is not int or omitted < 0:
                    raise CollageError("Invalid compact-history accounting; no request dispatched.")
                text = json.dumps(context, ensure_ascii=False)
                parts = [
                    part for message in body["input"] if isinstance(message, dict)
                    for part in message.get("content", []) if isinstance(part, dict)
                    and part.get("type") == "input_text" and part.get("text") == text
                ]
                if len(parts) != 1:
                    raise CollageError("Cannot identify context for input-size trimming; no request dispatched.")
                while input_bound > limits.input_tokens and any(context.get(key) for key in optional):
                    if context.get("compact_tasks"):
                        context["compact_tasks"].pop()
                        context["compact_tasks_omitted"] += 1
                    elif isinstance(history, list) and history:
                        removed = history.pop(0)
                        omitted += 1
                        context["history_omitted"] = omitted
                        if "recent_tasks" in context:
                            context["recent_tasks"] = [
                                item for item in context["recent_tasks"]
                                if item["task_id"] != removed["task_id"]
                            ]
                    else:
                        context["proposals"].pop()
                        context["proposals_omitted"] = context.get("proposals_omitted", 0) + 1
                    parts[0]["text"] = json.dumps(context, ensure_ascii=False)
                    content = json.dumps(body, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
                    request = httpx.Request(
                        request.method, request.url,
                        headers={key: value for key, value in request.headers.items() if key != "content-length"},
                        content=content, extensions=request.extensions,
                    )
                    input_bound = len(content) + 4096
            attempt = requests.reserve(purpose, input_bound)
            self.used = True
            started = time.monotonic()
            try:
                response = await transport.handle_async_request(request)
                await response.aread()
            except (httpx.HTTPError, TimeoutError, asyncio.CancelledError) as exc:
                self.timed_out = isinstance(exc, (httpx.TimeoutException, TimeoutError))
                requests.finish(attempt.model_copy(update={
                    "status": "error", "duration": time.monotonic() - started,
                    "error": "transport interrupted or timed out",
                }))
                raise
            raw = parse_json(response.content)
            if not isinstance(raw, dict):
                raise CollageError("Invalid provider response envelope.")
            usage = raw.get("usage") or {}
            if not isinstance(usage, dict):
                raise CollageError("Invalid provider usage envelope.")
            input_details = usage.get("input_tokens_details") or {}
            output_details = usage.get("output_tokens_details") or {}
            complete = response.is_success and raw.get("status") == "completed"
            finished = attempt.model_copy(update={
                "status": "complete" if complete else ("incomplete" if response.is_success else "error"),
                "duration": time.monotonic() - started,
                "input_tokens": usage.get("input_tokens"),
                "output_tokens": usage.get("output_tokens"),
                "cached_tokens": input_details.get("cached_tokens"),
                "reasoning_tokens": output_details.get("reasoning_tokens"),
                "error": None if complete else f"HTTP {response.status_code}; status {raw.get('status')}",
            })
            requests.finish(type(attempt).model_validate(finished.model_dump()))
            return response

        async def aclose(self) -> None:
            await transport.aclose()

    return Guard()
