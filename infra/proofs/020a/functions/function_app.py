import asyncio
import os

import azure.functions as func

from fixtures import handle, response

app = func.FunctionApp(http_auth_level=func.AuthLevel.ANONYMOUS)


@app.route(route="proof/{fixture}", methods=["GET", "POST"])
async def proof(req: func.HttpRequest) -> func.HttpResponse:
    # No principal creation, token parsing, raw-header logging or real app imports.
    try:
        result = await asyncio.wait_for(handle(
            req.method, req.route_params["fixture"], req.headers, req.get_body(),
            req.params, os.environ.get("PROOF_TENANT_ID", ""),
            os.environ.get("PROOF_APPROVED_IDS", "").split(","),
            os.environ.get("PROOF_ORIGIN", ""),
        ), timeout=90)
    except TimeoutError:
        result = response(504, {"error": "deadline_exceeded"})
    return func.HttpResponse(result.body, status_code=result.status, headers=result.headers)
