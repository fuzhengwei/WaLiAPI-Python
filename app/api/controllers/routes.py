"""API routes for WaLiAPI-Python (2-1: gateway+channel+apikey+dashboard+security)."""
import json
import time
import uuid
from fastapi import APIRouter, Request, HTTPException
from fastapi.responses import JSONResponse, StreamingResponse

from app.types.response import Response
from app.types.models import (ChannelDTO, ApiKeyDTO, TestChannelResultDTO, DashboardStatsDTO, RequestLogDTO,
                              SecurityBuiltinRuleDTO, SecurityCustomRuleDTO, SecurityFindingDTO)
from app.container import get_container

router = APIRouter()
gateway_router = APIRouter()
channel_router = APIRouter(prefix="/api/v1/channels", tags=["channels"])
apikey_router = APIRouter(prefix="/api/v1/api-keys", tags=["api-keys"])
dashboard_router = APIRouter(prefix="/api/v1", tags=["dashboard"])
security_router = APIRouter(prefix="/api/v1/security", tags=["security"])


@gateway_router.post("/v1/chat/completions")
async def chat_completions(request: Request):
    body = await request.body()
    body_str = body.decode("utf-8")
    headers = dict(request.headers)
    try:
        body_json = json.loads(body_str)
        is_stream = body_json.get("stream", False)
    except Exception:
        raise HTTPException(status_code=400, detail="Invalid JSON body")
    container = get_container()
    client_ip = request.client.host if request.client else None
    if is_stream:
        return StreamingResponse(
            container.proxy_service.forward_stream(body_str, headers, client_ip),
            media_type="text/event-stream",
        )
    else:
        status, result = container.proxy_service.forward(body_str, headers, client_ip)
        return JSONResponse(status_code=status, content=result)

@gateway_router.post("/v1/completions")
async def completions(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/responses")
async def responses(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/messages")
async def messages(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/embeddings")
async def embeddings(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/images/generations")
async def images_generations(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/audio/transcriptions")
async def audio_transcriptions(request: Request):
    return await chat_completions(request)
@gateway_router.post("/v1/audio/speech")
async def audio_speech(request: Request):
    return await chat_completions(request)

@gateway_router.get("/v1/models")
async def list_models():
    container = get_container()
    channels = container.channel_repo.get_all_channels()
    models = []
    for ch in channels:
        for m in (ch.models or []):
            if m not in models:
                models.append(m)
    return {"object": "list", "data": [{"id": m, "object": "model"} for m in models]}

@gateway_router.get("/health")
async def health():
    return {"code": "0000", "info": "成功", "data": "ok"}
@gateway_router.get("/api/v1/health")
async def api_health():
    return {"code": "0000", "info": "成功", "data": "ok"}

# Channel CRUD
@channel_router.get("")
async def list_channels():
    container = get_container()
    return Response.success([c.dict() for c in container.channel_service.list_channels()])
@channel_router.get("/{channel_id}")
async def get_channel(channel_id: str):
    container = get_container()
    dto = container.channel_service.get_channel(channel_id)
    if not dto: return Response.fail(info="渠道不存在")
    return Response.success(dto.dict())
@channel_router.post("")
async def create_channel(dto: ChannelDTO):
    container = get_container()
    return Response.success(container.channel_service.create_channel(dto).dict())
@channel_router.put("")
async def update_channel(dto: ChannelDTO):
    container = get_container()
    return Response.success(container.channel_service.update_channel(dto))
@channel_router.delete("/{channel_id}")
async def delete_channel(channel_id: str):
    container = get_container()
    return Response.success(container.channel_service.delete_channel(channel_id))
@channel_router.post("/{channel_id}/test")
async def test_channel(channel_id: str):
    container = get_container()
    return Response.success(container.channel_service.test_channel(channel_id).dict())

# API Key CRUD
@apikey_router.get("")
async def list_api_keys():
    container = get_container()
    return Response.success([k.dict() for k in container.channel_service.list_api_keys()])
@apikey_router.get("/{key_id}")
async def get_api_key(key_id: str):
    container = get_container()
    dto = container.channel_service.get_api_key(key_id)
    if not dto: return Response.fail(info="密钥不存在")
    return Response.success(dto.dict())
@apikey_router.post("")
async def create_api_key(dto: ApiKeyDTO):
    container = get_container()
    return Response.success(container.channel_service.create_api_key(dto).dict())
@apikey_router.put("")
async def update_api_key(dto: ApiKeyDTO):
    container = get_container()
    return Response.success(container.channel_service.update_api_key(dto))
@apikey_router.delete("/{key_id}")
async def delete_api_key(key_id: str):
    container = get_container()
    return Response.success(container.channel_service.delete_api_key(key_id))

# Dashboard
@dashboard_router.get("/dashboard")
async def dashboard():
    container = get_container()
    return Response.success(container.dashboard_service.dashboard().dict())
@dashboard_router.get("/logs")
async def logs(request: Request):
    container = get_container()
    params = request.query_params
    logs = container.dashboard_service.logs(
        api_key_id=params.get("api_key_id"), channel_id=params.get("channel_id"),
        model=params.get("model"), risk_level=params.get("risk_level"),
        start_time=params.get("start_time"), end_time=params.get("end_time"),
        keyword=params.get("keyword"), page=int(params.get("page", 1)),
        size=int(params.get("size", 20)),
        limit=int(params.get("limit")) if params.get("limit") else None,
    )
    return Response.success([l.dict() for l in logs])
@dashboard_router.get("/logs/{log_id}")
async def get_log(log_id: str):
    container = get_container()
    dto = container.dashboard_service.get_log(log_id)
    if not dto: return Response.fail(info="日志不存在")
    return Response.success(dto.dict())
@dashboard_router.delete("/logs/{log_id}")
async def delete_log(log_id: str):
    container = get_container()
    return Response.success(container.dashboard_service.delete_log(log_id))

# Security
@security_router.get("/builtin-rules")
async def list_builtin_rules():
    container = get_container()
    return Response.success([r.dict() for r in container.security_service.list_builtin_rules()])
@security_router.put("/builtin-rules/{rule_id}")
async def update_builtin_rule(rule_id: str, enabled: int = None, severity: str = None):
    container = get_container()
    return Response.success(container.security_service.update_builtin_rule(rule_id, enabled, severity))
@security_router.get("/custom-rules")
async def list_custom_rules():
    container = get_container()
    return Response.success([r.dict() for r in container.security_service.list_custom_rules()])
@security_router.post("/custom-rules")
async def create_custom_rule(dto: SecurityCustomRuleDTO):
    container = get_container()
    return Response.success(container.security_service.create_custom_rule(dto).dict())
@security_router.put("/custom-rules/{rule_id}")
async def update_custom_rule(rule_id: str, dto: SecurityCustomRuleDTO):
    container = get_container()
    return Response.success(container.security_service.update_custom_rule(rule_id, dto))
@security_router.delete("/custom-rules/{rule_id}")
async def delete_custom_rule(rule_id: str):
    container = get_container()
    return Response.success(container.security_service.delete_custom_rule(rule_id))
@security_router.get("/findings")
async def list_findings(request: Request):
    container = get_container()
    params = request.query_params
    page = int(params.get("page", 1))
    size = int(params.get("size", 20))
    return Response.success([f.dict() for f in container.security_service.list_findings(page, size)])
@security_router.get("/findings/{log_id}")
async def get_findings_by_log(log_id: str):
    container = get_container()
    return Response.success([f.dict() for f in container.security_service.get_findings_by_log_id(log_id)])
